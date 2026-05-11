import 'dart:math';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sober_synq/routes/app_routes.dart';

// ─────────────────────────────────────────────────────────────────────────────
// LocalNotificationService
//
// Wraps flutter_local_notifications for risk-score health alerts.
// Call initialize() once at app start (main isolate).
// Call sendRiskAlert() from the background sync isolate.
// ─────────────────────────────────────────────────────────────────────────────

const _channelId   = 'com.sobersynq.healthalerts';
const _channelName = 'Health Alerts';
const _notifId     = 997;
const _payload     = 'celion_chat';

// SharedPreferences keys for high-risk notification state
const _keyHighRiskActive = 'celion_high_risk_active';
const _keyMsgIndex       = 'celion_high_risk_msg_index';

// ─── High-risk: personal Celion check-in messages (5, rotating) ─────────────
// Tone: warm, conversational — feels like a message from a friend, not a system alert.

const _highMessages = [
  "Hey — I've been thinking about you. How are you doing right now?",
  "This is your check-in. I'm here whenever you're ready to talk.",
  "Hey, no pressure. Just wanted you to know I'm around if you need me.",
  "I noticed you've been having a tough few days. Talk to me?",
  "You don't have to carry this alone. I'm right here.",
];

// ─── Moderate-risk messages ───────────────────────────────────────────────────

const _moderateMessages = [
  "Hey — it's been a couple of heavy days. I'm here if you need me.",
  "Just checking in. How are you holding up today?",
  "Celion here. A quick check-in can make a difference.",
];

final _random = Random();

class LocalNotificationService {
  // ─── Main-isolate init — registers tap handler ────────────────────────────
  static Future<void> initialize() async {
    final plugin = FlutterLocalNotificationsPlugin();

    // Android 8+: create notification channel
    await plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Pre-relapse risk alerts from Celion',
          importance: Importance.high,
        ));

    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: _onTap,
    );

    // Handle tap when app was fully terminated
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true &&
        launch?.notificationResponse?.payload == _payload) {
      _navigateToCelion();
    }
  }

  static void _onTap(NotificationResponse details) {
    if (details.payload == _payload) _navigateToCelion();
  }

  static void _navigateToCelion() {
    Get.toNamed(AppRoutes.celionChat);
  }

  // ─── Background-isolate send — minimal init, no tap handler ──────────────
  //
  // High-risk path: fires at most once per peak event (deduplication via
  // SharedPreferences). The peak resets when the score drops back below
  // [highThreshold] — callers should invoke [resetHighRiskPeak] then.
  //
  // [moderateThreshold] and [highThreshold] come from Firebase Remote Config
  // (keys: CELION_NOTIFY_RISK_MODERATE, CELION_NOTIFY_RISK_HIGH).
  static Future<void> sendRiskAlert(
    double riskScore, {
    double moderateThreshold = 6.0,
    double highThreshold = 8.0,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();

    await plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));

    if (riskScore >= highThreshold) {
      // ── One notification per relapse peak ───────────────────────────────
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_keyHighRiskActive) ?? false) return;

      // Rotating index: 0 → 1 → 2 → 3 → 4 → 0 …
      final idx  = (prefs.getInt(_keyMsgIndex) ?? 0) % _highMessages.length;
      final body = _highMessages[idx];
      await prefs.setInt(_keyMsgIndex, (idx + 1) % _highMessages.length);
      await prefs.setBool(_keyHighRiskActive, true);

      await plugin.show(
        _notifId,
        'Celion',
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        payload: _payload,
      );
      return;
    }

    // ── Moderate-risk notification ─────────────────────────────────────────
    final body = _moderateMessages[_random.nextInt(_moderateMessages.length)];

    await plugin.show(
      _notifId,
      'Check in with Celion',
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      payload: _payload,
    );
  }

  // ─── Call this when risk drops back below [highThreshold] ─────────────────
  // Clears the peak guard so the next high-risk crossing fires a new notification.
  static Future<void> resetHighRiskPeak() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHighRiskActive, false);
  }
}
