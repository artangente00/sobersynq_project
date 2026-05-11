package com.sober.synq.safeguard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.content.pm.ServiceInfo
import android.util.Log

class SafeGuardGuardianForegroundService : Service() {
  private val tag = "SafeGuardGuardianFg"

  companion object {
    const val ACTION_START = "com.sober.synq.safeguard.ACTION_START"
    const val ACTION_STOP = "com.sober.synq.safeguard.ACTION_STOP"

    private const val CHANNEL_ID = "safeguard_guardian"
    private const val CHANNEL_NAME = "SafeGuard"
    private const val NOTIF_ID = 88421

    fun start(context: Context) {
      val intent = Intent(context, SafeGuardGuardianForegroundService::class.java).apply {
        action = ACTION_START
      }
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        context.startForegroundService(intent)
      } else {
        context.startService(intent)
      }
    }

    fun stop(context: Context) {
      val intent = Intent(context, SafeGuardGuardianForegroundService::class.java).apply {
        action = ACTION_STOP
      }
      try {
        context.startService(intent)
      } catch (_: Throwable) {
      }
      try {
        context.stopService(Intent(context, SafeGuardGuardianForegroundService::class.java))
      } catch (_: Throwable) {
      }
    }
  }

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    when (intent?.action) {
      ACTION_STOP -> {
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
        return START_NOT_STICKY
      }
      else -> {
        createChannelIfNeeded()
        val notification = buildNotification()
        startForegroundCompat(notification)
        return START_STICKY
      }
    }
  }

  private fun startForegroundCompat(notification: Notification) {
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        startForeground(
          NOTIF_ID,
          notification,
          ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
        )
      } else {
        startForeground(NOTIF_ID, notification)
      }
      return
    } catch (t: Throwable) {
      Log.e(tag, "startForeground(type=dataSync) failed, retrying default", t)
    }

    // Fallback path for OEM/permission edge cases (e.g., type-specific FGS restrictions).
    try {
      startForeground(NOTIF_ID, notification)
    } catch (t: Throwable) {
      Log.e(tag, "startForeground fallback failed; stopping service", t)
      stopSelf()
    }
  }

  private fun createChannelIfNeeded() {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
    val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    val existing = mgr.getNotificationChannel(CHANNEL_ID)
    if (existing != null) return
    val ch = NotificationChannel(CHANNEL_ID, CHANNEL_NAME, NotificationManager.IMPORTANCE_LOW).apply {
      description = "Keeps SafeGuard app blocking active."
      setShowBadge(false)
    }
    mgr.createNotificationChannel(ch)
  }

  private fun buildNotification(): Notification {
    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      Notification.Builder(this, CHANNEL_ID)
    } else {
      @Suppress("DEPRECATION")
      Notification.Builder(this)
    }

    return builder
      .setContentTitle("SafeGuard is active")
      .setContentText("App blocking is running in the background.")
      .setSmallIcon(android.R.drawable.ic_lock_lock)
      .setOngoing(true)
      .build()
  }
}
