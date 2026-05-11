package com.sober.synq

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.content.pm.ServiceInfo
import android.os.SystemClock
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * Foreground-only Android passive voice monitoring.
 *
 * This runs as an Android Foreground Service so it can continue while the app is backgrounded.
 * It does NOT store audio; it only checks speech-to-text results for trigger phrases.
 *
 * NOTE: This should be enabled only after explicit user opt-in (handled in Flutter UI).
 */
class PassiveVoiceMonitoringForegroundService : Service(), RecognitionListener {
  companion object {
    const val ACTION_START = "com.sober.synq.action.PASSIVE_MONITORING_START"
    const val ACTION_STOP = "com.sober.synq.action.PASSIVE_MONITORING_STOP"

    // Bumped so existing installs replace IMPORTANCE_MIN channel (invalid for FGS on API 34+).
    private const val SERVICE_CHANNEL_ID = "celion_passive_monitoring_v2"
    private const val ALERT_CHANNEL_ID = "celion_passive_monitoring_alerts"

    private const val SERVICE_NOTIFICATION_ID = 4201
    private const val ALERT_NOTIFICATION_ID = 4202

    private const val EXTRA_TRIGGER_PHRASES = "trigger_phrases"
  }

  private var recognizer: SpeechRecognizer? = null
  private var recognizerIntent: Intent? = null

  private var triggerPhrases: List<String> = listOf(
    "fuck it",
    "i'm going to use",
    "im going to use",
    "i'm going to drink",
    "im going to drink",
    "i give up",
    "what's the point",
    "whats the point",
    "i can't do this",
    "i cant do this",
    "just one drink",
    "one more time",
  )

  private var lastTriggerAtElapsedMs: Long = 0L
  private val mainHandler = Handler(Looper.getMainLooper())

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onCreate() {
    super.onCreate()
    ensureChannels()
    buildRecognizer()
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    when (intent?.action) {
      ACTION_STOP -> {
        stopSelf()
        return START_NOT_STICKY
      }
      ACTION_START -> {
        // Update triggers if provided.
        val list = intent.getStringArrayListExtra(EXTRA_TRIGGER_PHRASES)
        if (list != null && list.isNotEmpty()) {
          triggerPhrases = list.map { it.lowercase() }
        }

        startForegroundWithMicType(buildServiceNotification())
        startListening()
        return START_STICKY
      }
      else -> {
        // If restarted by system, keep monitoring.
        startForegroundWithMicType(buildServiceNotification())
        startListening()
        return START_STICKY
      }
    }
  }

  override fun onDestroy() {
    super.onDestroy()
    stopListening()
  }

  private fun startForegroundWithMicType(notification: Notification) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
      ServiceCompat.startForeground(
        this,
        SERVICE_NOTIFICATION_ID,
        notification,
        ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE,
      )
    } else {
      @Suppress("DEPRECATION")
      startForeground(SERVICE_NOTIFICATION_ID, notification)
    }
  }

  private fun ensureChannels() {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    // API 34+ rejects FGS notifications on IMPORTANCE_MIN / effectively suppressed channels.
    val serviceChannel = NotificationChannel(
      SERVICE_CHANNEL_ID,
      "Celion Passive Monitoring",
      NotificationManager.IMPORTANCE_LOW,
    ).apply {
      description = "Shows when Celion passive voice monitoring is running"
      setSound(null, null)
      enableVibration(false)
    }

    val alertChannel = NotificationChannel(
      ALERT_CHANNEL_ID,
      "Celion Passive Monitoring Alerts",
      NotificationManager.IMPORTANCE_HIGH
    ).apply {
      description = "Alerts when Celion detects a distress phrase"
      enableVibration(true)
    }

    nm.createNotificationChannel(serviceChannel)
    nm.createNotificationChannel(alertChannel)
  }

  private fun buildRecognizer() {
    if (!SpeechRecognizer.isRecognitionAvailable(this)) {
      return
    }
    recognizer?.destroy()
    recognizer = SpeechRecognizer.createSpeechRecognizer(this).also {
      it.setRecognitionListener(this)
    }

    recognizerIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
      putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
      putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
      putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
      // We keep short-ish windows; SpeechRecognizer will end periodically.
      putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 700L)
      putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 700L)
      putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS, 800L)
    }
  }

  private fun buildServiceNotification(): Notification {
    val openIntent = Intent(this, MainActivity::class.java).apply {
      addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
    }
    val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    } else {
      PendingIntent.FLAG_UPDATE_CURRENT
    }
    val pi = PendingIntent.getActivity(this, 0, openIntent, pendingFlags)

    return NotificationCompat.Builder(this, SERVICE_CHANNEL_ID)
      .setContentTitle("Celion passive monitoring is ON")
      .setContentText("Listening for distress phrases (tap to open).")
      .setSmallIcon(R.mipmap.ic_launcher)
      .setOngoing(true)
      // Keep the persistent notification silent (no sound/vibration/heads-up).
      .setSilent(true)
      .setOnlyAlertOnce(true)
      .setPriority(NotificationCompat.PRIORITY_LOW)
      .setContentIntent(pi)
      .build()
  }

  private fun sendAlertNotification(phrase: String, transcript: String) {
    val openIntent = Intent(this, MainActivity::class.java).apply {
      addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
    }
    val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    } else {
      PendingIntent.FLAG_UPDATE_CURRENT
    }
    val pi = PendingIntent.getActivity(this, 1, openIntent, pendingFlags)

    val msg = "I heard \"$phrase\". Tap to talk to me now."
    val notif = NotificationCompat.Builder(this, ALERT_CHANNEL_ID)
      .setContentTitle("Celion")
      .setContentText(msg)
      .setStyle(NotificationCompat.BigTextStyle().bigText("$msg\n\nHeard: $transcript"))
      .setSmallIcon(R.mipmap.ic_launcher)
      .setAutoCancel(true)
      .setPriority(NotificationCompat.PRIORITY_HIGH)
      .setContentIntent(pi)
      .build()

    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    nm.notify(ALERT_NOTIFICATION_ID, notif)
  }

  private fun startListening() {
    val r = recognizer ?: return
    val i = recognizerIntent ?: return
    try {
      r.startListening(i)
    } catch (_: Throwable) {
      // If the engine is temporarily unavailable, retry shortly.
    }
  }

  private fun restartListeningDelayed(delayMs: Long) {
    mainHandler.removeCallbacksAndMessages(null)
    mainHandler.postDelayed({ startListening() }, delayMs)
  }

  private fun stopListening() {
    mainHandler.removeCallbacksAndMessages(null)
    try {
      recognizer?.stopListening()
    } catch (_: Throwable) {
    }
    try {
      recognizer?.cancel()
    } catch (_: Throwable) {
    }
    recognizer?.destroy()
    recognizer = null
  }

  private fun maybeTrigger(transcript: String) {
    val now = SystemClock.elapsedRealtime()
    if (now - lastTriggerAtElapsedMs < 20_000L) return

    val lower = transcript.lowercase()
    for (phrase in triggerPhrases) {
      if (lower.contains(phrase)) {
        lastTriggerAtElapsedMs = now
        sendAlertNotification(phrase, transcript)
        break
      }
    }
  }

  // RecognitionListener
  override fun onReadyForSpeech(params: android.os.Bundle?) {}
  override fun onBeginningOfSpeech() {}
  override fun onRmsChanged(rmsdB: Float) {}
  override fun onBufferReceived(buffer: ByteArray?) {}
  override fun onEndOfSpeech() {}
  override fun onEvent(eventType: Int, params: android.os.Bundle?) {}

  override fun onError(error: Int) {
    // Restart listening; common errors happen when there's no speech.
    // Delay a bit to avoid tight loops (some devices play audible cues on startListening).
    restartListeningDelayed(1200L)
  }

  override fun onResults(results: android.os.Bundle?) {
    val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
    if (matches != null) {
      for (m in matches) {
        if (!m.isNullOrBlank()) {
          maybeTrigger(m)
          break
        }
      }
    }
    // Delay avoids fast restart loops and reduces audible start cues on some devices.
    restartListeningDelayed(800L)
  }

  override fun onPartialResults(partialResults: android.os.Bundle?) {
    val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
    if (matches != null) {
      for (m in matches) {
        if (!m.isNullOrBlank()) {
          maybeTrigger(m)
          break
        }
      }
    }
  }
}
