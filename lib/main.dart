import 'dart:io';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'core/theme/app_theme.dart';
import 'core/services/firestore_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/grok_service.dart';
import 'core/services/config_service.dart';
import 'core/services/speech_service.dart';
import 'core/services/passive_voice_monitoring_service.dart';
import 'core/services/subscription_service.dart';
import 'core/services/text_to_speech_service.dart';
import 'core/services/oracle_context_service.dart';
import 'core/services/vad_service.dart';
import 'core/services/google_tts_service.dart';
import 'core/services/xai_tts_service.dart';
import 'core/services/voice_orchestrator.dart';
import 'core/services/intelligence_service.dart';
import 'core/services/growth_summary_service.dart';
import 'features/oracle/presentation/services/realtime_token_service.dart';
import 'features/oracle/presentation/services/realtime_oracle_service.dart';
import 'features/oracle/presentation/services/realtime_voice_session.dart';
import 'features/safeguard/services/safeguard_service.dart';
import 'features/safeguard/services/safeguard_ios_enforcement_service.dart';
import 'features/safeguard/services/safeguard_android_enforcement_service.dart';
import 'core/utils/ui_scale.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'firebase_options.dart';

import 'features/sober_signal/presentation/controllers/sober_signal_controller.dart';
import 'features/sober_signal/presentation/controllers/sos_notification_controller.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/wearables_background_sync.dart';
import 'core/services/health_kit_service.dart';
import 'core/services/session_timeout_service.dart';
import 'core/services/signal_vault_service.dart';
import 'core/services/fitbit_service.dart';
import 'core/services/oura_service.dart';
import 'features/wearables/presentation/controllers/wearables_controller.dart';
import 'package:app_links/app_links.dart';

// *** IAP & Subscription services ***
import 'features/subscription/services/iap_service.dart';
import 'features/subscription/services/subscription_manager.dart';

// *** NEW: 12 Step Subscription Service ***
import 'features/twelve_step_alchemy/services/twelve_step_subscription_service.dart';

Future<void>? _appCheckActivationInFlight;

Future<void> _activateAppCheck() =>
    _appCheckActivationInFlight ??= _activateAppCheckImpl();

Future<void> _activateAppCheckImpl() async {
  if (kIsWeb) return;

  const debugOverride = bool.fromEnvironment(
    'APP_CHECK_DEBUG',
    defaultValue: false,
  );

  final wantDebugProvider = debugOverride || kDebugMode || kProfileMode;

  // Always emit one line so we can confirm what mode/flag is actually running.
  // ignore: avoid_print
  print(
    '[AppCheck] init (wantDebugProvider=$wantDebugProvider, kDebugMode=$kDebugMode, kProfileMode=$kProfileMode, APP_CHECK_DEBUG=$debugOverride)',
  );

  Future<void> activate({
    required AndroidProvider androidProvider,
    required AppleProvider appleProvider,
    required String label,
  }) async {
    // ignore: avoid_print
    print('[AppCheck] activate($label) start');
    await FirebaseAppCheck.instance.activate(
      androidProvider: androidProvider,
      appleProvider: appleProvider,
    );
    // ignore: avoid_print
    print('[AppCheck] activate($label) ok');

    // Force fetch once so we can see whether App Check is actually active.
    try {
      final token = await FirebaseAppCheck.instance.getToken(true);
      // ignore: avoid_print
      print('[AppCheck] token($label): $token');
    } catch (e) {
      // ignore: avoid_print
      print('[AppCheck] getToken($label) failed: $e');
    }
  }

  if (wantDebugProvider) {
    await activate(
      androidProvider: AndroidProvider.debug,
      appleProvider: AppleProvider.debug,
      label: 'debug',
    );
    return;
  }

  try {
    await activate(
      androidProvider: AndroidProvider.playIntegrity,
      appleProvider: AppleProvider.appAttestWithDeviceCheckFallback,
      label: 'integrity',
    );
  } catch (e) {
    // Dev unblocker: if Integrity fails on a device/emulator, fallback to debug
    // provider in non-release modes.
    if (kDebugMode || kProfileMode) {
      // ignore: avoid_print
      print('[AppCheck] integrity failed, trying debug fallback: $e');
      await activate(
        androidProvider: AndroidProvider.debug,
        appleProvider: AppleProvider.debug,
        label: 'debug-fallback',
      );
      return;
    }
    rethrow;
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (!kIsWeb) {
    try {
      await _activateAppCheck();
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('[AppCheck] background activate failed: $e');
      }
    }
  }
}

Future<void> _saveFcmToken(String? token) async {
  if (token == null) return;
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final sanitizedKey = token.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
    'fcmToken': token,
    'fcmTokens': {sanitizedKey: token},
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

Future<void>? _pushSetupInFlight;

Future<void> setupPushNotifications() =>
    _pushSetupInFlight ??= _setupPushNotifications();

Future<void> _setupPushNotifications() async {
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  final messaging = FirebaseMessaging.instance;

  if (!kIsWeb && Platform.isIOS) {
    NotificationSettings settings;
    try {
      settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('[Push] requestPermission failed: $e');
      }
      return;
    }
    if (settings.authorizationStatus != AuthorizationStatus.authorized) return;
  } else {
    try {
      await messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (e) {
      // Guard: requestPermission can throw if another request is already in
      // progress. We intentionally don't crash the app over this.
      if (kDebugMode) {
        // ignore: avoid_print
        print('[Push] requestPermission failed: $e');
      }
    }
  }

  final token = await messaging.getToken();
  await _saveFcmToken(token);
  FirebaseMessaging.instance.onTokenRefresh.listen(_saveFcmToken);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Keep startup minimal so iOS can render the first Flutter frame quickly.
  await Get.putAsync(() async => FirestoreService());
  Get.put(StorageService());
  Get.put(FirebaseAuthService());
  await Get.putAsync(() async => GrokService());
  await Get.putAsync(() async => ConfigService());
  await Get.putAsync(() async => SpeechService());
  Get.put(TextToSpeechService());
  Get.put(GrowthSummaryService());
  Get.put(OracleContextService());
  await Get.putAsync(() async => SubscriptionService());

  // IAP + subscriptions before first frame so routes like 12-step / paywall never
  // call Get.find before _initializePostLaunchServices finishes.
  final iapService = IAPService();
  Get.put(iapService, permanent: true);
  final subscriptionManager = SubscriptionManager(
    authService: Get.find<FirebaseAuthService>(),
    firestoreService: Get.find<FirestoreService>(),
    iapService: iapService,
  );
  Get.put(subscriptionManager, permanent: true);
  Get.put(
    TwelveStepSubscriptionService(subscriptionManager),
    permanent: true,
  );

  // ───── Wearables services — must be registered before runApp so that
  // WearablesController.onInit() never races against _initializePostLaunchServices.
  final healthKit = Get.put(HealthKitService(), permanent: true);
  final fitbit    = Get.put(FitbitService(),    permanent: true);
  final oura      = Get.put(OuraService(),      permanent: true);
  Get.put(SignalVaultService(
    healthKit: healthKit,
    fitbit: fitbit,
    oura: oura,
  ), permanent: true);

  Get.put(SessionTimeoutService(), permanent: true);

  // ───── Global controllers (must exist BEFORE we set up handlers) ─────
  Get.put(SoberSignalController(), permanent: true);
  Get.put(SosNotificationController(), permanent: true);

  // Start FCM & notification routing (non-blocking)
  setupPushNotifications();

  runApp(const SoberSynqApp());
  unawaited(_initializePostLaunchServices());
}

Future<void> _initializePostLaunchServices() async {
  try {
    // Run App Check after first frame to avoid delaying splash rendering.
    if (!kIsWeb) {
      unawaited(
        _activateAppCheck().catchError((e) {
          if (kDebugMode) {
            // ignore: avoid_print
            print('[AppCheck] activate failed: $e');
          }
        }),
      );
    }

    await Get.putAsync(() async => SafeGuardService().init());
    await Get.putAsync(() async => SafeGuardIosEnforcementService().init());
    await Get.putAsync(() async => SafeGuardAndroidEnforcementService().init());
    if (!Get.isRegistered<ConfigService>()) {
      await Get.putAsync(() async => ConfigService());
    }
    await Get.putAsync(() async => SpeechService());
    Get.put(TextToSpeechService());
    Get.put(VadService());
    Get.put(GoogleTTSService());
    Get.put(XaiTTSService());
    Get.put(VoiceOrchestrator());
    Get.put(IntelligenceService());
    Get.put(PassiveVoiceMonitoringService());
    Get.put(GrowthSummaryService());
    Get.put(OracleContextService());
    Get.put(RealtimeTokenService());
    Get.put(RealtimeOracleService());
    Get.put(RealtimeVoiceSession());
    await Get.putAsync(() async => SubscriptionService());

    Get.put(SoberSignalController(), permanent: true);
    Get.put(SosNotificationController(), permanent: true);

    _initDeepLinks();

    setupPushNotifications();
    await LocalNotificationService.initialize();
    await WearablesBackgroundSync.initialize();
  } catch (e) {
    if (kDebugMode) {
      // ignore: avoid_print
      print('[Startup] post-launch init failed: $e');
    }
  }
}

void _initDeepLinks() {
  final appLinks = AppLinks();

  // Handle URI that cold-launched the app (tapped a link while app was closed).
  appLinks.getInitialLink().then((uri) {
    if (uri != null) _routeDeepLink(uri);
  }).catchError((_) {});

  // Handle URIs while the app is running / in background.
  appLinks.uriLinkStream.listen(
    _routeDeepLink,
    onError: (_) {},
  );
}

void _routeDeepLink(Uri uri) {
  if (uri.scheme != 'sobersynq') return;
  final url = uri.toString();
  final state = uri.queryParameters['state'];

  // Both Fitbit and Oura use sobersynq://callback; distinguish via state param.
  final isOura   = state == 'oura'   || uri.host == 'oura-callback';
  final isFitbit = state == 'fitbit' || (!isOura && uri.host == 'callback');

  if (isFitbit) {
    if (Get.isRegistered<WearablesController>()) {
      Get.find<WearablesController>().handleFitbitCallback(url);
    } else {
      Get.find<FitbitService>().handleCallback(url);
    }
  } else if (isOura) {
    if (Get.isRegistered<WearablesController>()) {
      Get.find<WearablesController>().handleOuraCallback(url);
    } else {
      Get.find<OuraService>().handleCallback(url);
    }
  }
}

class SoberSynqApp extends StatelessWidget {
  const SoberSynqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'SOBER SYNQ',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      builder: (context, child) {
        return rf.ResponsiveBreakpoints.builder(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final media = UiScale.enforceStableMediaQuery(
                MediaQuery.of(context),
              );
              UiScale.updateFrom(
                context,
                constraints: constraints,
                mediaQueryData: media,
              );

              final clamped = UiScale.clampTextScale(0.9, 1.1);

              return MediaQuery(
                data: media.copyWith(textScaler: TextScaler.linear(clamped)),
                child: rf.ResponsiveScaledBox(
                  width: rf.ResponsiveValue<double>(
                    context,
                    defaultValue: 390,
                    conditionalValues: const [
                      rf.Condition.largerThan(name: rf.TABLET, value: 600),
                      rf.Condition.largerThan(name: rf.DESKTOP, value: 720),
                    ],
                  ).value,
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) {
                      if (Get.isRegistered<SessionTimeoutService>()) {
                        Get.find<SessionTimeoutService>().resetTimer();
                      }
                    },
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              );
            },
          ),
          breakpoints: const [
            rf.Breakpoint(start: 0, end: 450, name: rf.MOBILE),
            rf.Breakpoint(start: 451, end: 800, name: rf.TABLET),
            rf.Breakpoint(start: 801, end: 1200, name: rf.DESKTOP),
            rf.Breakpoint(start: 1201, end: 2460, name: '4K'),
          ],
        );
      },
    );
  }
}
