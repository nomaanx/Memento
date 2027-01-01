package com.memento.memento

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent

class InstagramBlockerService : AccessibilityService() {
    private val handler = Handler(Looper.getMainLooper())
    private var lastBlockedPkg: String? = null
    private var lastBlockTimeMs: Long = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName) return

        val limits = AppBlockerStore.getAppLimits(this)
        val limitMinutes = limits[pkg] ?: return

        if (AppBlockerStore.isTemporarilyUnlocked(this, pkg)) {
            return
        }

        val usage = ScreenTimeMethodChannel.getTodayUsageMinutes(this, listOf(pkg))
        val usedMinutes = usage[pkg] ?: 0
        val remaining = limitMinutes - usedMinutes

        if (remaining in 1..5) {
            val tag = if (remaining == 1) "1m" else "5m"
            if (AppBlockerStore.markWarningSentIfNew(this, pkg, tag)) {
                AppBlockerStore.recordBlockerEvent(
                    this,
                    "Warning ($remaining min left) for $pkg"
                )
            }
        }

        if (usedMinutes >= limitMinutes) {
            val now = System.currentTimeMillis()
            if (pkg == lastBlockedPkg && now - lastBlockTimeMs < 1500L) {
                return
            }
            lastBlockedPkg = pkg
            lastBlockTimeMs = now
            AppBlockerStore.recordBlockerEvent(
                this,
                "Blocked $pkg ($usedMinutes/${limitMinutes}m)"
            )

            performGlobalAction(GLOBAL_ACTION_HOME)
            handler.postDelayed({
                val intent = Intent(this, LockOverlayActivity::class.java).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP
                    )
                    putExtra("packageName", pkg)
                    putExtra("usedMinutes", usedMinutes)
                    putExtra("limitMinutes", limitMinutes)
                }
                startActivity(intent)
            }, 150L)
        }
    }

    override fun onInterrupt() {}
}
