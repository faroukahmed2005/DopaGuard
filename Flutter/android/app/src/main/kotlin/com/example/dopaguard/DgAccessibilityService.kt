package com.example.dopaguard

import android.accessibilityservice.AccessibilityService
import android.os.Handler
import android.os.HandlerThread
import android.view.accessibility.AccessibilityEvent

/**
 * Counts TYPE_VIEW_SCROLLED / TYPE_VIEW_CLICKED per app per minute (spike S4 ✅), logs notifications (S6 ✅)
 * and checks every app that comes to the foreground against the locks.
 * Never reads what is on the screen (canRetrieveWindowContent = false).
 */
class DgAccessibilityService : AccessibilityService() {
    private val scroll = HashMap<String, Int>()
    private val clicks = HashMap<String, Int>()
    private var minute = System.currentTimeMillis() / 60_000
    private var lastForeground = ""
    private lateinit var thread: HandlerThread
    private lateinit var worker: Handler

    private val flushTick = object : Runnable {
        override fun run() {
            flush(force = false)
            worker.postDelayed(this, 15_000)
        }
    }

    override fun onServiceConnected() {
        thread = HandlerThread("dg-acc").apply { start() }
        worker = Handler(thread.looper)
        worker.post(flushTick)
    }

    override fun onAccessibilityEvent(e: AccessibilityEvent?) {
        e ?: return
        val pkg = e.packageName?.toString() ?: return
        when (e.eventType) {
            AccessibilityEvent.TYPE_VIEW_SCROLLED -> synchronized(scroll) {
                flush(force = false)
                scroll[pkg] = (scroll[pkg] ?: 0) + 1
            }
            AccessibilityEvent.TYPE_VIEW_CLICKED -> synchronized(scroll) {
                flush(force = false)
                clicks[pkg] = (clicks[pkg] ?: 0) + 1
            }
            AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED ->
                if (pkg != packageName) worker.post { Store.get(this).addNotif(System.currentTimeMillis(), pkg) }
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                if (pkg == lastForeground || pkg == "com.android.systemui" || pkg == packageName) {
                    if (pkg == packageName) lastForeground = pkg
                    return
                }
                lastForeground = pkg
                worker.post { runCatching { Limits.onForeground(this, pkg) } }
            }
        }
    }

    private fun flush(force: Boolean) = synchronized(scroll) {
        val now = System.currentTimeMillis() / 60_000
        if (!force && now == minute) return@synchronized
        val store = Store.get(this)
        for ((p, n) in scroll) store.addScroll(p, minute * 60_000, n)
        for ((p, n) in clicks) store.addClicks(p, minute * 60_000, n)
        scroll.clear()
        clicks.clear()
        minute = now
    }

    override fun onInterrupt() {}

    override fun onDestroy() {
        flush(force = true)
        worker.removeCallbacks(flushTick)
        thread.quitSafely()
        super.onDestroy()
    }
}
