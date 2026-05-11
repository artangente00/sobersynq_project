import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';

import '../../features/oracle/presentation/controllers/oracle_controller.dart';
import 'config_service.dart';
import 'speech_service.dart';

/// Foreground-only passive voice monitoring.
///
/// IMPORTANT:
/// - Runs ONLY while the app is in the foreground (AppLifecycleState.resumed).
/// - Stops immediately when the app is backgrounded or inactive.
/// - Uses on-device speech-to-text (via SpeechService). This means it cannot
///   run at the same time as other speech capture (voice mode, etc.).
/// - Does NOT store audio; it only checks text for distress trigger phrases.
class PassiveVoiceMonitoringService extends GetxService
    with WidgetsBindingObserver {
  static const MethodChannel _channel =
      MethodChannel('celion/passive_voice_monitoring');

  final ConfigService _config = Get.find<ConfigService>();
  final SpeechService _speech = Get.find<SpeechService>();

  final RxBool isPassiveListening = false.obs;

  AppLifecycleState _appState = AppLifecycleState.resumed;
  Timer? _restartTimer;
  DateTime? _lastTriggerAt;

  // Set to true while the user is dictating text — prevents passive monitoring
  // from restarting and fighting for the microphone.
  bool _pausedForDictation = false;

  // Keep this list small and high-signal; expand later as needed.
  static const List<String> _triggerPhrases = [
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
  ];

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);

    // Keep the loop in sync with settings.
    everAll(
      [
        _config.passiveVoiceMonitoringEnabled,
        _config.passiveVoiceMonitoringConsentAccepted,
        _speech.isListening,
      ],
      (_) => _sync(),
    );

    _sync();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _restartTimer?.cancel();
    _restartTimer = null;
    unawaited(_stopInternal(force: true));
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appState = state;
    _sync();
  }

  bool get _enabledAndConsented =>
      _config.passiveVoiceMonitoringEnabled.value &&
      _config.passiveVoiceMonitoringConsentAccepted.value;

  bool get _isForeground => _appState == AppLifecycleState.resumed;

  bool get _androidShouldRun {
    if (!_enabledAndConsented) return false;
    if (!_speech.isSpeechAvailable) return false;

    // Avoid conflicts: do not run passive monitoring during any oracle voice mode.
    if (Get.isRegistered<OracleController>()) {
      final oracle = Get.find<OracleController>();
      if (oracle.voiceModeEnabled.value) return false;
    }
    return true;
  }

  bool get _shouldRun {
    if (!_enabledAndConsented) return false;
    if (!_isForeground) return false;
    if (!_speech.isSpeechAvailable) return false;
    if (_pausedForDictation) return false;

    // Avoid conflicts: do not run passive monitoring during realtime voice mode.
    if (Get.isRegistered<OracleController>()) {
      final oracle = Get.find<OracleController>();
      if (oracle.voiceModeEnabled.value) return false;
    }

    return true;
  }

  /// Call before starting chat dictation to prevent passive monitoring from
  /// restarting and competing for the microphone.
  Future<void> pauseForDictation() async {
    _pausedForDictation = true;
    await _stopInternal(force: true);
  }

  /// Call when dictation ends (success, error, or manual stop).
  void resumeAfterDictation() {
    _pausedForDictation = false;
    _sync();
  }

  void _sync() {
    if (!kIsWeb && Platform.isAndroid) {
      if (_androidShouldRun) {
        unawaited(_startAndroidForegroundService());
      } else {
        unawaited(_stopAndroidForegroundService());
      }
      return;
    }

    // iOS (and other platforms): foreground-only monitoring via SpeechService.
    if (_shouldRun) {
      unawaited(_startOrRestart());
    } else {
      unawaited(_stopInternal());
    }
  }

  Future<void> _startAndroidForegroundService() async {
    // Do not fight the in-app speech engine; Android background monitoring is native.
    isPassiveListening.value = true;
    try {
      await _channel.invokeMethod<bool>('start', <String, dynamic>{
        'triggerPhrases': _triggerPhrases,
      });
    } catch (_) {
      // If the channel isn't ready, we'll retry on the next sync tick.
    }
  }

  Future<void> _stopAndroidForegroundService() async {
    isPassiveListening.value = false;
    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (_) {}
  }

  Future<void> _startOrRestart() async {
    if (!_shouldRun) return;

    // If speech_to_text is already busy (another feature), do not steal it.
    if (_speech.isListeningNow) {
      isPassiveListening.value = true;
      return;
    }

    // Ensure the mic pipeline is enabled for speech recognition.
    _speech.setMicEnabled(true);

    // Start a listening window. We restart continuously while foregrounded.
    isPassiveListening.value = true;
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(seconds: 48), _sync);

    await _speech.startListening(
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(milliseconds: 900),
      onResult: (text) => _handleTranscript(text, isFinal: true),
      onPartialResult: (text) => _handleTranscript(text, isFinal: false),
      onError: (_) {
        // Speech engines can fail transiently; we'll retry shortly.
        _restartTimer?.cancel();
        _restartTimer = Timer(const Duration(seconds: 2), _sync);
      },
    );
  }

  // [force] true  → always stop the speech engine (called from pauseForDictation).
  // [force] false → only stop if *we* own the session, i.e. isPassiveListening.
  //                 Prevents _sync() from killing an active dictation session.
  Future<void> _stopInternal({bool force = false}) async {
    _restartTimer?.cancel();
    _restartTimer = null;
    isPassiveListening.value = false;

    if (_speech.isListeningNow && (force || !_pausedForDictation)) {
      await _speech.stopListening();
    }
  }

  void _handleTranscript(String transcript, {required bool isFinal}) {
    if (!_shouldRun) return;
    final lower = transcript.toLowerCase();
    if (lower.trim().isEmpty) return;

    // Throttle triggers so partial results don't spam.
    final now = DateTime.now();
    if (_lastTriggerAt != null &&
        now.difference(_lastTriggerAt!) < const Duration(seconds: 20)) {
      return;
    }

    for (final phrase in _triggerPhrases) {
      if (lower.contains(phrase)) {
        _lastTriggerAt = now;
        _onTriggerDetected(phrase: phrase, fullTranscript: transcript);
        break;
      }
    }
  }

  void _onTriggerDetected({
    required String phrase,
    required String fullTranscript,
  }) {
    // Foreground-only: just surface a direct prompt. We do not store audio.
    Get.snackbar(
      'Celion',
      'I heard \"$phrase\". Talk to me - what just happened?',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 5),
    );
  }
}
