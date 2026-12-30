package com.techkadak.kadakstore

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Phone-control hissa — sirf tab chalta hai jab user khud Settings
 * mein jaa ke ON kare. Back/Home/Recents/Scroll aur screen par dikh
 * raha text padhna. Payment/UPI par kabhi tap nahi karta.
 */
class AssistantAccessibilityService : AccessibilityService() {
    override fun onServiceConnected() { instance = this }
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {}
    override fun onInterrupt() {}
    override fun onDestroy() { if (instance === this) instance = null; super.onDestroy() }

    fun goBack() = performGlobalAction(GLOBAL_ACTION_BACK)
    fun goHome() = performGlobalAction(GLOBAL_ACTION_HOME)
    fun openRecents() = performGlobalAction(GLOBAL_ACTION_RECENTS)
    fun scrollDown(): Boolean {
        val root = rootInActiveWindow ?: return false
        return scrollNode(root)
    }

    private fun scrollNode(node: AccessibilityNodeInfo): Boolean {
        if (node.isScrollable) {
            return node.performAction(AccessibilityNodeInfo.ACTION_SCROLL_FORWARD)
        }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            if (scrollNode(child)) return true
        }
        return false
    }

    fun readScreenText(maxChars: Int = 600): String {
        val root = rootInActiveWindow ?: return ""
        val out = StringBuilder()
        collect(root, out, maxChars)
        return out.toString().trim()
    }

    private fun collect(node: AccessibilityNodeInfo, out: StringBuilder, max: Int) {
        if (out.length >= max) return
        val text = node.text?.toString()?.trim().orEmpty()
        if (text.isNotEmpty() && !out.contains(text)) out.append(text).append(". ")
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collect(child, out, max)
            if (out.length >= max) return
        }
    }

    companion object {
        @Volatile var instance: AssistantAccessibilityService? = null
    }
}
