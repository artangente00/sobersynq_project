package com.sober.synq.safeguard

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class SafeGuardBootReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent?) {
    val action = intent?.action ?: return
    if (action != Intent.ACTION_BOOT_COMPLETED && action != "android.intent.action.QUICKBOOT_POWERON") return
    if (SafeGuardPrefs.isEnabled(context)) {
      SafeGuardGuardianForegroundService.start(context)
    }
  }
}

