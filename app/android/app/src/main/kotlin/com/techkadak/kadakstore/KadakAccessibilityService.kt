package com.techkadak.kadakstore

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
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

    override fun onInterrupt() {
        // Nothing persistent to tear down
    }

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

    fun performScroll(direction: String): Boolean {
        val metrics = resources.displayMetrics
        val w = metrics.widthPixels.toFloat()
        val h = metrics.heightPixels.toFloat()
        val cx = w * 0.5f
        val cy = h * 0.5f

        val path = Path()
        when (direction.lowercase()) {
            // Scroll down moves finger upward so page content scrolls down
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

        val dispatched = dispatchBlockingGesture(path, 340L)
        if (dispatched) return true

        // Fallback to scrollable node action if gesture dispatch is unavailable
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

        // Prefer exact match first
        matches.sortByDescending { n ->
            val t = n.text?.toString() ?: ""
            val d = n.contentDescription?.toString() ?: ""
            when {
                t.equals(clean, ignoreCase = true) || d.equals(clean, ignoreCase = true) -> 2
                n.isClickable -> 1
                else -> 0
            }
        }

        for (target in matches) {
            var current: AccessibilityNodeInfo? = target
            while (current != null) {
                if (current.isClickable && current.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
                    return true
                }
                current = current.parent
            }
            val bounds = Rect()
            target.getBoundsInScreen(bounds)
            if (!bounds.isEmpty) {
                val p = Path().apply {
                    moveTo(bounds.exactCenterX(), bounds.exactCenterY())
                }
                if (dispatchBlockingGesture(p, 80L)) return true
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
            // If it's a search icon/button rather than an open EditText, click it first so EditText expands
            val nonEditableSearch = candidates.firstOrNull { !it.isEditable }
            if (candidates.none { it.isEditable } && nonEditableSearch != null) {
                tapNodeOrBounds(nonEditableSearch)
                Thread.sleep(550)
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
        inputNode.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        inputNode.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        Thread.sleep(150)

        val args = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        val setOk = inputNode.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)

        if (submit && setOk) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val imeOk = inputNode.performAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_IME_ENTER.id)
                if (imeOk) return true
            }
            Thread.sleep(200)
            // Fallback: tap a visible Search / Submit button if present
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
        var cur: AccessibilityNodeInfo? = node
        while (cur != null) {
            if (cur.isClickable && cur.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
                return true
            }
            cur = cur.parent
        }
        val r = Rect()
        node.getBoundsInScreen(r)
        if (r.isEmpty) return false
        val p = Path().apply { moveTo(r.exactCenterX(), r.exactCenterY()) }
        return dispatchBlockingGesture(p, 80L)
    }

    private fun collectNodes(
        root: AccessibilityNodeInfo,
        out: MutableList<AccessibilityNodeInfo>,
        predicate: (AccessibilityNodeInfo) -> Boolean
    ) {
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        var visited = 0
        while (queue.isNotEmpty() && visited < 400) {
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
