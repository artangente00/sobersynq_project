import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sober_synq/core/models/wearable_models.dart';
import 'package:sober_synq/core/services/health_kit_service.dart';
import 'package:sober_synq/core/services/fitbit_service.dart';
import 'package:sober_synq/core/services/intelligence_service.dart';
import 'package:sober_synq/core/services/oura_service.dart';
import 'package:sober_synq/core/services/signal_vault_service.dart';
import 'package:sober_synq/core/services/wearables_background_sync.dart';
import 'package:sober_synq/features/countdown/presentation/controllers/countdown_controller.dart';
import 'package:sober_synq/routes/app_routes.dart';

class WearablesController extends GetxController {
  SignalVaultService get _vault => Get.find<SignalVaultService>();
  HealthKitService get _healthKit => Get.find<HealthKitService>();
  FitbitService get _fitbit => Get.find<FitbitService>();
  OuraService get _oura => Get.find<OuraService>();

  final RxBool isSyncing = false.obs;
  final RxDouble currentRiskScore = 0.0.obs;
  final RxList<SignalEvent> recentSignals = <SignalEvent>[].obs;
  final RxList<DailySignalSummary> dailySummaries = <DailySignalSummary>[].obs;

  final RxBool healthKitConnected = false.obs;
  final RxBool fitbitConnected = false.obs;
  final RxBool ouraConnected = false.obs;
  final RxBool isConnectionsChecked = false.obs;

  final RxString syncStatus = ''.obs;

  // ─── Onboarding state ─────────────────────────────────────────────────────
  static const _keyOnboardingDone = 'wearables_onboarding_done';
  // iOS HealthKit's hasPermissions() is unreliable — Apple's privacy design
  // deliberately hides read-permission status, so the native call often returns
  // null/false even after the user granted access. We persist the connected
  // state ourselves and use it as the source of truth for the UI.
  static const _keyHealthKitConnected = 'wearables_healthkit_connected';
  final RxBool isOnboardingStatusLoaded = false.obs;
  final RxBool hasCompletedOnboarding = false.obs;
  final RxSet<WearableDevice> selectedDevicesForOnboarding =
      <WearableDevice>{}.obs;

  // ─── Per-device last sync timestamps ──────────────────────────────────────
  final Rx<DateTime?> healthKitLastSync = Rx<DateTime?>(null);
  final Rx<DateTime?> fitbitLastSync = Rx<DateTime?>(null);
  final Rx<DateTime?> ouraLastSync = Rx<DateTime?>(null);

  // True once the dialog has fired for the current relapse peak.
  // Resets when the score drops back below CELION_NOTIFY_RISK_HIGH (8.0).
  bool _peakDialogShown = false;

  // Static so it survives controller dispose/recreate cycles (GetX disposes the
  // controller when Get.offNamed replaces WearablesScreen). Resets on app restart.
  static bool _onboardingSkippedThisSession = false;

  StreamSubscription<List<SignalEvent>>? _signalsSub;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    _loadOnboardingStatus();
    _checkConnections();
    _loadData();
    _subscribeToRealtimeSignals();

    ever(currentRiskScore, _onRiskScoreChanged);

    // Redirect to onboarding once both status and connection checks complete.
    // Fires whenever no device is connected — regardless of whether the user
    // previously skipped — so the wizard keeps appearing until a device is added.
    ever(isOnboardingStatusLoaded, (_) => _checkOnboardingRedirect());
  }

  @override
  void onClose() {
    _signalsSub?.cancel();
    super.onClose();
  }

  // ─── Risk score trigger ────────────────────────────────────────────────────

  Future<void> _onRiskScoreChanged(double score) async {
    // Reset the peak guard when score drops back below CELION_NOTIFY_RISK_HIGH.
    if (score < 8.0) {
      _peakDialogShown = false;
      return;
    }

    // Only show dialog at maximum risk (10.0) and once per peak.
    if (score < 10.0 || _peakDialogShown) return;
    _peakDialogShown = true;

    final confirmed =
        await Get.dialog<bool>(
          AlertDialog(
            backgroundColor: const Color(0xFF16213E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'High Risk Detected',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              'Your wearable data is showing maximum risk signals.\n\n'
              "Did you relapse? If so, we're here for you — your clock will be reset and Celion will be ready to help.",
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text(
                  "No, I'm okay",
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text(
                  'Yes, I relapsed',
                  style: TextStyle(
                    color: Color(0xFF8B5CF6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          barrierDismissible: false,
        ) ??
        false;

    if (!confirmed) return;

    // 1. Report the relapse to Firestore.
    final uid = _userId;
    if (uid != null && Get.isRegistered<IntelligenceService>()) {
      try {
        await Get.find<IntelligenceService>().reportRelapse(
          userId: uid,
          timestamp: DateTime.now(),
        );
      } catch (_) {}
    }

    // 2. Reset the sobriety clock.
    if (Get.isRegistered<CountdownController>()) {
      await Get.find<CountdownController>().resetToNow();
    }

    Get.snackbar(
      'Clock Reset',
      "Your sobriety clock has been reset. Celion is here whenever you're ready to talk.",
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
      duration: const Duration(seconds: 5),
    );
  }

  // ─── Onboarding ───────────────────────────────────────────────────────────

  Future<void> _loadOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    hasCompletedOnboarding.value = prefs.getBool(_keyOnboardingDone) ?? false;
    isOnboardingStatusLoaded.value = true;
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, true);
    hasCompletedOnboarding.value = true;
    selectedDevicesForOnboarding.clear();
    Get.offNamed(AppRoutes.wearables);
  }

  void toggleOnboardingDevice(WearableDevice device) {
    if (selectedDevicesForOnboarding.contains(device)) {
      selectedDevicesForOnboarding.remove(device);
    } else {
      selectedDevicesForOnboarding.add(device);
    }
  }

  Future<void> replaceDevice(
    WearableDevice oldDevice,
    WearableDevice newDevice,
  ) async {
    switch (oldDevice) {
      case WearableDevice.fitbit:
        await disconnectFitbit();
        break;
      case WearableDevice.ouraRing:
        await disconnectOura();
        break;
      default:
        break;
    }
    switch (newDevice) {
      case WearableDevice.appleWatch:
        await connectHealthKit();
        break;
      case WearableDevice.fitbit:
        await connectFitbit();
        break;
      case WearableDevice.ouraRing:
        await connectOura();
        break;
      default:
        break;
    }
  }

  // ─── Connection checks ─────────────────────────────────────────────────
  Future<void> _checkConnections() async {
    final prefs = await SharedPreferences.getInstance();
    // Native hasPermissions() is unreliable on iOS — use our persisted flag
    // as the primary source of truth. If the native call returns true we also
    // update the persisted flag so it stays in sync.
    final nativeHk = await _healthKit.hasPermissions();
    final savedHk = prefs.getBool(_keyHealthKitConnected) ?? false;
    if (nativeHk && !savedHk) {
      await prefs.setBool(_keyHealthKitConnected, true);
    }
    healthKitConnected.value = nativeHk || savedHk;
    fitbitConnected.value = await _fitbit.isConnected();
    ouraConnected.value = await _oura.isConnected();
    isConnectionsChecked.value = true;
    _checkOnboardingRedirect();
  }

  /// Redirects to the onboarding wizard if no device is connected.
  /// Waits for both [isOnboardingStatusLoaded] and [isConnectionsChecked]
  /// before acting, so the native permission check is not raced.
  ///
  /// IMPORTANT: only redirects when the user is already on [AppRoutes.wearables].
  /// Redirecting from the signals page or other routes creates an infinite loop
  /// (completeOnboarding → signals → new controller → redirect → wizard → …).
  void _checkOnboardingRedirect() {
    if (!isOnboardingStatusLoaded.value || !isConnectionsChecked.value) return;
    // Show wizard if user has never successfully completed onboarding.
    // Skipping does NOT set hasCompletedOnboarding, so the wizard re-appears
    // on the next visit. Once a device is connected and the wizard is finished,
    // hasCompletedOnboarding = true and the wizard is never shown again.
    // _onboardingSkippedThisSession blocks re-entry within the same controller
    // lifetime to break the popUntil skip → recheckConnections → redirect loop.
    if (!hasCompletedOnboarding.value && !_onboardingSkippedThisSession &&
        Get.currentRoute == AppRoutes.wearables) {
      Get.offNamed(AppRoutes.wearablesOnboarding);
    }
  }

  void skipOnboarding() {
    _onboardingSkippedThisSession = true;
    selectedDevicesForOnboarding.clear();
  }

  /// Re-checks device connections and fires [_checkOnboardingRedirect] when done.
  /// Call this every time [WearablesScreen] becomes visible so that the wizard
  /// re-appears on subsequent visits if no device has been connected yet.
  Future<void> recheckConnections() async {
    isConnectionsChecked.value = false;
    await _checkConnections();
  }

  // ─── Connect / disconnect ──────────────────────────────────────────────
  Future<void> connectHealthKit() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final available = await _healthKit.isHealthConnectAvailable();
      if (!available) {
        _showInstallHealthConnectDialog();
        return;
      }
    }
    final granted = await _healthKit.requestPermissions();
    healthKitConnected.value = granted;
    if (granted) {
      // Persist so the unreliable iOS hasPermissions() doesn't cause the
      // "Connect" button to re-appear on subsequent visits.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHealthKitConnected, true);
      await sync();
      unawaited(_maybeStartBackgroundSync());
    }
  }

  void _showInstallHealthConnectDialog() {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF1A1F2E),
        title: const Text(
          'Health Connect Required',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          'Google Health Connect is not installed. Install it from the Play Store to sync your health data.',
          style: TextStyle(color: Color(0xFF8899AA), fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF8899AA)),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              launchUrl(
                Uri.parse(
                  'market://details?id=com.google.android.apps.healthdata',
                ),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text(
              'Install',
              style: TextStyle(color: Color(0xFF00C896)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> connectFitbit() async => _fitbit.connect();

  Future<void> connectOura() async => _oura.connect();

  Future<void> disconnectFitbit() async {
    await _fitbit.disconnect();
    fitbitConnected.value = false;
  }

  Future<void> disconnectOura() async {
    await _oura.disconnect();
    ouraConnected.value = false;
  }

  // ─── Handle OAuth callbacks ────────────────────────────────────────────
  Future<void> handleFitbitCallback(String url) async {
    final ok = await _fitbit.handleCallback(url);
    fitbitConnected.value = ok;
    if (ok) {
      await sync();
      unawaited(_maybeStartBackgroundSync());
    }
  }

  Future<void> handleOuraCallback(String url) async {
    final ok = await _oura.handleCallback(url);
    ouraConnected.value = ok;
    if (ok) {
      await sync();
      unawaited(_maybeStartBackgroundSync());
    }
  }

  Future<void> _maybeStartBackgroundSync() async {
    if (anyDeviceConnected) {
      await WearablesBackgroundSync.start();
    }
  }

  // ─── Manual sync ──────────────────────────────────────────────────────
  Future<void> sync() async {
    final uid = _userId;
    if (uid == null || isSyncing.value) return;

    isSyncing.value = true;
    syncStatus.value = 'Syncing…';

    try {
      final result = await _vault.performSync(uid);
      currentRiskScore.value = result.riskScore;
      syncStatus.value = result.eventsStored > 0
          ? 'Synced ${result.eventsStored} signal(s)'
          : 'Up to date';
      await _loadData();
      _updateLastSyncTimestamps();
    } catch (e) {
      syncStatus.value = 'Sync failed';
      debugPrint('[Wearables] Sync error: $e');
    } finally {
      isSyncing.value = false;
    }
  }

  void _updateLastSyncTimestamps() {
    final now = DateTime.now();
    if (healthKitConnected.value) healthKitLastSync.value = now;
    if (fitbitConnected.value) fitbitLastSync.value = now;
    if (ouraConnected.value) ouraLastSync.value = now;
  }

  // ─── Load historical data ─────────────────────────────────────────────
  Future<void> _loadData() async {
    final uid = _userId;
    if (uid == null) return;
    if (!Get.isRegistered<SignalVaultService>()) {
      debugPrint('[Wearables] SignalVaultService not ready — retrying in 1s');
      await Future.delayed(const Duration(seconds: 1));
      return _loadData();
    }

    try {
      debugPrint('[Wearables] Loading data for uid=$uid');
      currentRiskScore.value = await _vault.getCurrentRiskScore(uid);
      final summaries = await _vault.getDailySummaries(uid, 7);
      debugPrint(
        '[Wearables] risk=${currentRiskScore.value} summaries=${summaries.length}',
      );
      dailySummaries.assignAll(summaries);
    } catch (e) {
      debugPrint('[Wearables] Load data error: $e');
    }
  }

  // ─── Real-time Firestore stream ───────────────────────────────────────
  void _subscribeToRealtimeSignals() {
    final uid = _userId;
    if (uid == null) return;
    if (!Get.isRegistered<SignalVaultService>()) {
      debugPrint(
        '[Wearables] SignalVaultService not ready — retrying stream in 1s',
      );
      Future.delayed(const Duration(seconds: 1), _subscribeToRealtimeSignals);
      return;
    }

    _signalsSub?.cancel();
    _signalsSub = _vault.watchRecentSignals(uid).listen((events) {
      debugPrint('[Wearables] Stream received ${events.length} signal(s)');
      recentSignals.assignAll(events);
    }, onError: (e) => debugPrint('[Wearables] Signal stream error: $e'));
  }

  bool get fitbitIsConfigured => _fitbit.isConfigured;
  bool get ouraIsConfigured => _oura.isConfigured;

  bool get anyDeviceConnected =>
      healthKitConnected.value || fitbitConnected.value || ouraConnected.value;
}
