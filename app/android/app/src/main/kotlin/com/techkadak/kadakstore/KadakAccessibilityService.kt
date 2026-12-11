package com.techkadak.kadakstore

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.util.ArrayDeque
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class KadakAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var instance: KadakAccessibilityService? = null
            private set

        @Volatile
        var currentPackageName: String = ""
            private set

        @Volatile
        private var lastCapturedBounds: List<Rect> = emptyList()

        fun isConnected(): Boolean = instance != null
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val pkg = event?.packageName?.toString()
        if (!pkg.isNullOrBlank()) {
            currentPackageName = pkg
        }
    }

    override fun onInterrupt() {}

    override fun onDestroy() {
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    fun performSystemAction(action: String): Boolean {
        val id = when (action.lowercase()) {
            "back" -> GLOBAL_ACTION_BACK
            "home" -> GLOBAL_ACTION_HOME
            "recents" -> GLOBAL_ACTION_RECENTS
            "notifications" -> GLOBAL_ACTION_NOTIFICATIONS
            "quick_settings" -> GLOBAL_ACTION_QUICK_SETTINGS
            else -> return false
        }
        return performGlobalAction(id)
    }

    fun dumpInteractiveUiTree(maxElements: Int = 90): Map<String, Any?> {
        val root = rootInActiveWindow
            ?: return mapOf(
                "ok" to false,
                "packageName" to currentPackageName,
                "elements" to emptyList<Map<String, Any?>>(),
                "error" to "Active window UI tree is unavailable."
            )
        val metrics = resources.displayMetrics
        val pkg = root.packageName?.toString() ?: currentPackageName
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)

        val elements = mutableListOf<Map<String, Any?>>()
        val boundsCache = mutableListOf<Rect>()
        var visited = 0

        while (queue.isNotEmpty() && elements.size < maxElements && visited < 650) {
            val node = queue.removeFirst()
            visited++
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.add(it) }
            }
            if (!node.isVisibleToUser) continue

            val rect = Rect()
            node.getBoundsInScreen(rect)
            if (rect.isEmpty || rect.width() < 6 || rect.height() < 6) continue

            val rawText = if (node.isPassword) "[PASSWORD]" else (node.text?.toString()?.trim() ?: "")
            val rawDesc = if (node.isPassword) "" else (node.contentDescription?.toString()?.trim() ?: "")
            val shortId = node.viewIdResourceName?.substringAfterLast('/')?.trim() ?: ""
            val cls = node.className?.toString()?.substringAfterLast('.') ?: "View"

            val hasMeaningfulLabel = rawText.isNotEmpty() || rawDesc.isNotEmpty() || shortId.isNotEmpty()
            val isInteractive = node.isClickable || node.isEditable || node.isScrollable || node.isCheckable

            if (!isInteractive && !hasMeaningfulLabel) continue

            val idx = elements.size
            boundsCache.add(Rect(rect))
            elements.add(
                mapOf(
                    "index" to idx,
                    "class" to cls,
                    "text" to rawText.take(180),
                    "desc" to rawDesc.take(180),
                    "viewId" to shortId,
                    "clickable" to node.isClickable,
                    "editable" to node.isEditable,
                    "scrollable" to node.isScrollable,
                    "checked" to node.isChecked,
                    "cx" to rect.centerX(),
                    "cy" to rect.centerY(),
                    "bounds" to listOf(rect.left, rect.top, rect.right, rect.bottom)
                )
            )
        }

        lastCapturedBounds = boundsCache
        return mapOf(
            "ok" to true,
            "packageName" to pkg,
            "screenWidth" to metrics.widthPixels,
            "screenHeight" to metrics.heightPixels,
            "elements" to elements
        )
    }

    fun tapCoordinates(x: Float, y: Float): Boolean {
        val metrics = resources.displayMetrics
        val safeX = x.coerceIn(2f, (metrics.widthPixels - 2).toFloat())
        val safeY = y.coerceIn(2f, (metrics.heightPixels - 2).toFloat())
        val p = Path().apply { moveTo(safeX, safeY) }
        return dispatchBlockingGesture(p, 90L)
    }

    fun tapElementByIndex(index: Int): Boolean {
        val bounds = lastCapturedBounds.getOrNull(index) ?: return false
        return tapCoordinates(bounds.exactCenterX(), bounds.exactCenterY())
    }

    fun inputTextAtIndex(index: Int, text: String, submit: Boolean): Boolean {
        val bounds = lastCapturedBounds.getOrNull(index)
        if (bounds != null) {
            tapCoordinates(bounds.exactCenterX(), bounds.exactCenterY())
            Thread.sleep(360)
        }
        return inputTextAndOptionallySubmit(text, submit)
    }

    fun performScroll(direction: String): Boolean {
        val metrics = resources.displayMetrics
        val w = metrics.widthPixels.toFloat()
        val h = metrics.heightPixels.toFloat()
        val cx = w * 0.5f
        val cy = h * 0.5f

        val path = Path()
        when (direction.lowercase()) {
            "down" -> {
                path.moveTo(cx, h * 0.74f)
                path.lineTo(cx, h * 0.28f)
            }
            "up" -> {
                path.moveTo(cx, h * 0.28f)
                path.lineTo(cx, h * 0.74f)
            }
            "left" -> {
                path.moveTo(w * 0.20f, cy)
                path.lineTo(w * 0.80f, cy)
            }
            "right" -> {
                path.moveTo(w * 0.80f, cy)
                path.lineTo(w * 0.20f, cy)
            }
            else -> return false
        }

        if (dispatchBlockingGesture(path, 340L)) return true

        val root = rootInActiveWindow ?: return false
        val scrollAction = if (direction == "up" || direction == "left") {
            AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
        } else {
            AccessibilityNodeInfo.ACTION_SCROLL_FORWARD
        }
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        while (queue.isNotEmpty()) {
            val node = queue.removeFirst()
            if (node.isScrollable && node.performAction(scrollAction)) {
                return true
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.add(it) }
            }
        }
        return false
    }

    fun tapElementByText(query: String): Boolean {
        val clean = query.trim()
        if (clean.isEmpty()) return false
        val root = rootInActiveWindow ?: return false
        val matches = mutableListOf<AccessibilityNodeInfo>()
        collectNodes(root, matches) { node ->
            val t = node.text?.toString() ?: ""
            val d = node.contentDescription?.toString() ?: ""
            t.contains(clean, ignoreCase = true) || d.contains(clean, ignoreCase = true)
        }
        if (matches.isEmpty()) return false

        matches.sortByDescending { n ->
            val t = n.text?.toString() ?: ""
            val d = n.contentDescription?.toString() ?: ""
            when {
                t.equals(clean, ignoreCase = true) || d.equals(clean, ignoreCase = true) -> 3
                n.isClickable && (t.contains(clean, true) || d.contains(clean, true)) -> 2
                n.isClickable -> 1
                else -> 0
            }
        }

        for (target in matches) {
            val bounds = Rect()
            target.getBoundsInScreen(bounds)
            if (!bounds.isEmpty && tapCoordinates(bounds.exactCenterX(), bounds.exactCenterY())) {
                return true
            }
            var current: AccessibilityNodeInfo? = target
            while (current != null) {
                if (current.isClickable && current.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
                    return true
                }
                current = current.parent
            }
        }
        return false
    }

    fun inputTextAndOptionallySubmit(text: String, submit: Boolean): Boolean {
        val root = rootInActiveWindow ?: return false
        var target: AccessibilityNodeInfo? = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)

        if (target == null || !target.isEditable) {
            val candidates = mutableListOf<AccessibilityNodeInfo>()
            collectNodes(root, candidates) { node ->
                node.isEditable ||
                    (node.className?.toString()?.contains("EditText", ignoreCase = true) == true) ||
                    (node.viewIdResourceName?.contains("search", ignoreCase = true) == true) ||
                    (node.contentDescription?.toString()?.contains("search", ignoreCase = true) == true) ||
                    (node.text?.toString()?.contains("search", ignoreCase = true) == true)
            }
            val nonEditableSearch = candidates.firstOrNull { !it.isEditable }
            if (candidates.none { it.isEditable } && nonEditableSearch != null) {
                tapNodeOrBounds(nonEditableSearch)
                Thread.sleep(600)
                val updatedRoot = rootInActiveWindow ?: root
                val editables = mutableListOf<AccessibilityNodeInfo>()
                collectNodes(updatedRoot, editables) { n ->
                    n.isEditable || (n.className?.toString()?.contains("EditText", ignoreCase = true) == true)
                }
                target = editables.firstOrNull() ?: updatedRoot.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
            } else {
                target = candidates.firstOrNull { it.isEditable } ?: candidates.firstOrNull()
            }
        }

        val inputNode = target ?: return false
        tapNodeOrBounds(inputNode)
        inputNode.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        Thread.sleep(160)

        val args = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        var setOk = inputNode.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)

        if (!setOk) {
            // Clipboard paste fallback for apps blocking ACTION_SET_TEXT
            try {
                val latch = CountDownLatch(1)
                mainHandler.post {
                    val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    cm.setPrimaryClip(ClipData.newPlainText("kadak_ai", text))
                    latch.countDown()
                }
                latch.await(500, TimeUnit.MILLISECONDS)
                setOk = inputNode.performAction(AccessibilityNodeInfo.ACTION_PASTE)
            } catch (_: Throwable) {
            }
        }

        if (submit && setOk) {
            Thread.sleep(180)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val imeOk = inputNode.performAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_IME_ENTER.id)
                if (imeOk) return true
            }
            // Fallback: tap bottom-right keyboard Search/Go key OR in-app Search button
            val updated = rootInActiveWindow ?: root
            val submitBtn = mutableListOf<AccessibilityNodeInfo>()
            collectNodes(updated, submitBtn) { n ->
                val id = n.viewIdResourceName ?: ""
                val desc = n.contentDescription?.toString() ?: ""
                !n.isEditable && n.isClickable && (
                    id.contains("search", ignoreCase = true) ||
                        id.contains("submit", ignoreCase = true) ||
                        desc.equals("Search", ignoreCase = true)
                    )
            }
            if (submitBtn.isNotEmpty()) {
                tapNodeOrBounds(submitBtn.first())
            } else {
                // Tap standard keyboard IME enter/search key location (bottom-right corner)
                val metrics = resources.displayMetrics
                tapCoordinates(metrics.widthPixels * 0.91f, metrics.heightPixels * 0.93f)
            }
        }
        return setOk
    }

    fun readVisibleScreenSummary(maxLines: Int = 45): Map<String, Any?> {
        val root = rootInActiveWindow
            ?: return mapOf(
                "ok" to false,
                "packageName" to currentPackageName,
                "lines" to emptyList<String>()
            )
        val lines = LinkedHashSet<String>()
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        while (queue.isNotEmpty() && lines.size < maxLines) {
            val node = queue.removeFirst()
            if (!node.isPassword) {
                val t = node.text?.toString()?.trim()
                val d = node.contentDescription?.toString()?.trim()
                if (!t.isNullOrEmpty() && t.length <= 240) lines.add(t)
                else if (!d.isNullOrEmpty() && d.length <= 240) lines.add(d)
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.add(it) }
            }
        }
        return mapOf(
            "ok" to true,
            "packageName" to (root.packageName?.toString() ?: currentPackageName),
            "lines" to lines.toList()
        )
    }

    private fun tapNodeOrBounds(node: AccessibilityNodeInfo): Boolean {
        val r = Rect()
        node.getBoundsInScreen(r)
        if (!r.isEmpty && tapCoordinates(r.exactCenterX(), r.exactCenterY())) {
            return true
        }
        var cur: AccessibilityNodeInfo? = node
        while (cur != null) {
            if (cur.isClickable && cur.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
                return true
            }
            cur = cur.parent
        }
        return false
    }

    private fun collectNodes(
        root: AccessibilityNodeInfo,
        out: MutableList<AccessibilityNodeInfo>,
        predicate: (AccessibilityNodeInfo) -> Boolean
    ) {
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        var visited = 0
        while (queue.isNotEmpty() && visited < 500) {
            val node = queue.removeFirst()
            visited++
            if (node.isVisibleToUser && predicate(node)) {
                out.add(node)
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.add(it) }
            }
        }
    }

    private fun dispatchBlockingGesture(path: Path, durationMs: Long): Boolean {
        val latch = CountDownLatch(1)
        var completed = false
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0L, durationMs))
            .build()
        mainHandler.post {
            val started = dispatchGesture(
                gesture,
                object : GestureResultCallback() {
                    override fun onCompleted(gestureDescription: GestureDescription?) {
                        completed = true
                        latch.countDown()
                    }

                    override fun onCancelled(gestureDescription: GestureDescription?) {
                        completed = false
                        latch.countDown()
                    }
                },
                null
            )
            if (!started) {
                latch.countDown()
            }
        }
        latch.await(1800, TimeUnit.MILLISECONDS)
        return completed
    }
}
