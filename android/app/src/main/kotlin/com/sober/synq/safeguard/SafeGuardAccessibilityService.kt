package com.sober.synq.safeguard

import android.accessibilityservice.AccessibilityService
import android.os.SystemClock
import android.view.accessibility.AccessibilityEvent

class SafeGuardAccessibilityService : AccessibilityService() {
  private var lastBlockedAtMs: Long = 0
  private var lastBlockedPackage: String? = null

  override fun onAccessibilityEvent(event: AccessibilityEvent?) {
    if (event == null) return
    val t = event.eventType
    if (t != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
      t != AccessibilityEvent.TYPE_WINDOWS_CHANGED &&
      t != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
    ) return

    val pkg = event.packageName?.toString() ?: return
    if (pkg == applicationContext.packageName) return

    if (!SafeGuardPrefs.isEnabled(applicationContext)) return
    val blocked = SafeGuardPrefs.getBlockedPackages(applicationContext)
    if (!blocked.contains(pkg)) return

    val now = SystemClock.elapsedRealtime()
    if (lastBlockedPackage == pkg && (now - lastBlockedAtMs) < 900) return
    lastBlockedAtMs = now
    lastBlockedPackage = pkg

    try {
      performGlobalAction(GLOBAL_ACTION_HOME)
    } catch (_: Throwable) {
    }
  }

  override fun onInterrupt() {
    // no-op
  }
}
