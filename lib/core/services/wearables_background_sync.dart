import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:get/get.dart';
import 'signal_vault_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// WearablesBackgroundSync
// Registers a periodic background task that calls
// SignalVaultService.performSync() under the task ID registered in
// Info.plist: com.sobersynq.healthsync
//
// Sync interval is controlled via Firebase Remote Config:
//   SYNC_INTERVAL_HOURS  (default 6, min 1)
//
// Risk-based push notifications are sent server-side by the
// onSignalEventCreated Cloud Function via FCM — no local notifications needed.
// ─────────────────────────────────────────────────────────────────────────────

class WearablesBackgroundSync {
  static const _taskId = 'com.sobersynq.healthsync';

  static Future<void> initialize() async {
    final service = FlutterBackgroundService();

    await service.configure(
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onStart,
        onBackground: _onIosBackground,
      ),
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        isForegroundMode: true,
        foregroundServiceTypes: [AndroidForegroundType.dataSync],
        initialNotificationTitle: 'SoberSynq Health Sync',
        initialNotificationContent: 'Syncing your health data…',
        // Do not set a custom channel id unless the app creates that channel
        // first. flutter_background_service only auto-creates the default
        // channel; a missing channel causes CannotPostForegroundServiceNotificationException on API 34+.
        foregroundServiceNotificationId: 888,
      ),
    );
  }

  /// Call this once the user has connected at least one device.
  static Future<void> start() async {
    final service = FlutterBackgroundService();
    final running = await service.isRunning();
    if (!running) {
      await service.startService();
    }
  }
}

// ─── Background entry points (top-level required by flutter_background_service)

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  return true;
}

@pragma('vm:entry-point')
void _onStart(ServiceInstance service) {
  // Interval from RC — read once at service start. Min 1 h, default 6 h.
  int intervalHours = 6;
  try {
    final v = FirebaseRemoteConfig.instance.getInt('SYNC_INTERVAL_HOURS');
    if (v >= 1 && v <= 24) intervalHours = v;
  } catch (_) {}

  debugPrint('[WearablesSync] Starting with interval: ${intervalHours}h');

  _runSync();
  Timer.periodic(Duration(hours: intervalHours), (_) => _runSync());

  service.on('stopService').listen((_) => service.stopSelf());
}

Future<void> _runSync() async {
  try {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final vault = Get.find<SignalVaultService>();
    final result = await vault.performSync(uid);
    debugPrint('[WearablesSync] Background sync completed (risk: ${result.riskScore})');
  } catch (e) {
    debugPrint('[WearablesSync] Background sync error: $e');
  }
}
