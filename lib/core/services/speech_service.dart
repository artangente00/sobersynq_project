import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService extends GetxService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final RxBool isListening = false.obs;
  final RxBool isWakeListening = false.obs;
  final RxBool isAvailable = false.obs;
  final RxString recognizedText = ''.obs;
  final RxString errorMessage = ''.obs;
  Function(String message)? _activeOnError;
  bool _justStopped = false;
  bool _wakeLoopActive = false;
  bool _micEnabled = false;

  // ─── Serialisation ────────────────────────────────────────────────────────
  // On iOS, speech_to_text uses Swift concurrency internally.  A concurrent
  // stop (AVAudioSession.setActive(false) — a blocking XPC call) while a
  // listen start accesses the same AVAudioIONode causes EXC_BAD_ACCESS in
  // AVAudioIONodeImpl::AUI().  Serialising every native call through a
  // Future-chain ensures only one is in-flight at a time.
  Future<void> _opLock = Future<void>.value();

  /// Enqueue [fn] to run after any in-progress operation completes.
  Future<void> _serialize(Future<void> Function() fn) {
    // Chain fn onto the tail of the queue; swallow errors so a failed op
    // doesn't prevent subsequent ones from running.
    final next = _opLock.then((_) => fn(), onError: (_) => fn());
    _opLock = next.catchError((_) {});
    return next;
  }

  // ─────────────────────────────────────────────────────────────────────────

  void setMicEnabled(bool enabled) {
    _micEnabled = enabled;
    if (!enabled) {
      try {
        _speech.stop();
      } catch (_) {}
      _wakeLoopActive = false;
      isListening.value = false;
      isWakeListening.value = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    _initializeSpeech();
  }

  Future<void> _initializeSpeech() async {
    try {
      isAvailable.value = await _speech.initialize(
        onError: (error) {
          debugPrint('Speech recognition error: $error');
          errorMessage.value = error.errorMsg;
          isListening.value = false;
          _activeOnError?.call(error.errorMsg);
        },
        onStatus: (status) {
          debugPrint('Speech recognition status: $status');
          if (status == 'done' || status == 'notListening') {
            isListening.value = false;
          }
        },
      );
      debugPrint('Speech recognition available: ${isAvailable.value}');
    } catch (e) {
      debugPrint('Error initializing speech recognition: $e');
      errorMessage.value = 'Failed to initialize speech recognition';
      isAvailable.value = false;
    }
  }

  Future<void> startListening({
    required Function(String text) onResult,
    required Function(String text) onPartialResult,
    Function(String message)? onError,
    String? languageCode,
    Duration listenFor = const Duration(seconds: 60),
    Duration pauseFor = const Duration(milliseconds: 1500),
  }) async {
    if (!_micEnabled) return;
    if (!isAvailable.value) {
      await _initializeSpeech();
    }
    if (!isAvailable.value) {
      errorMessage.value = 'Speech recognition not available';
      onError?.call('Speech recognition not available');
      return;
    }

    await _serialize(() async {
      try {
        if (_justStopped) {
          await Future.delayed(const Duration(milliseconds: 300));
          _justStopped = false;
        }
        if (_speech.isListening) {
          await _speech.stop();
          await Future.delayed(const Duration(milliseconds: 120));
        }
        recognizedText.value = '';
        errorMessage.value = '';
        _activeOnError = onError;

        await _speech.listen(
          onResult: (result) {
            recognizedText.value = result.recognizedWords;
            if (result.finalResult) {
              onResult(result.recognizedWords);
              isListening.value = false;
            } else {
              onPartialResult(result.recognizedWords);
            }
          },
          localeId: languageCode ?? 'en_US',
          listenFor: listenFor,
          pauseFor: pauseFor,
          listenOptions: stt.SpeechListenOptions(
            partialResults: true,
            cancelOnError: false,
            listenMode: stt.ListenMode.dictation,
          ),
        );

        isListening.value = true;
      } catch (e) {
        debugPrint('Error starting speech recognition: $e');
        errorMessage.value = 'Failed to start speech recognition';
        isListening.value = false;
      }
    });
  }

  Future<void> stopListening() => _serialize(() async {
    try {
      await _speech.stop();
      _justStopped = true;
      isListening.value = false;
      _activeOnError = null;
    } catch (e) {
      debugPrint('Error stopping speech recognition: $e');
    }
  });

  Future<void> cancelListening() => _serialize(() async {
    try {
      await _speech.cancel();
      _justStopped = true;
      isListening.value = false;
      _activeOnError = null;
    } catch (e) {
      debugPrint('Error canceling speech recognition: $e');
    }
  });

  bool get isListeningNow => isListening.value;
  bool get isSpeechAvailable => isAvailable.value;
  String get currentRecognizedText => recognizedText.value;
  String get currentErrorMessage => errorMessage.value;
  bool get micEnabled => _micEnabled;

  /// Basic wake-word loop.
  Future<void> startWakeWordLoop({
    String wakeWord = 'celion',
    required VoidCallback onWake,
  }) async {
    if (_wakeLoopActive || !isAvailable.value) return;
    _wakeLoopActive = true;
    final target = wakeWord.toLowerCase();

    while (_wakeLoopActive) {
      try {
        recognizedText.value = '';
        errorMessage.value = '';
        await _speech.listen(
          onResult: (result) async {
            final text = result.recognizedWords.toLowerCase();
            final agg = recognizedText.value.toLowerCase();
            if (text.contains(target) || agg.contains(target)) {
              _wakeLoopActive = false;
              await _speech.stop();
              isWakeListening.value = false;
              onWake();
            }
            recognizedText.value = text;
          },
          listenFor: const Duration(seconds: 8),
          pauseFor: const Duration(milliseconds: 1200),
          listenOptions: stt.SpeechListenOptions(
            partialResults: true,
            cancelOnError: false,
            listenMode: stt.ListenMode.dictation,
          ),
        );
        isWakeListening.value = true;
        await Future.delayed(const Duration(seconds: 8, milliseconds: 400));
      } catch (e) {
        errorMessage.value = 'Wake word listener error: $e';
      } finally {
        try {
          if (_speech.isListening) await _speech.stop();
        } catch (_) {}
        isWakeListening.value = false;
      }
      if (!_wakeLoopActive) break;
      await Future.delayed(const Duration(milliseconds: 200));
    }
    isWakeListening.value = false;
  }

  Future<void> stopWakeWordLoop() async {
    _wakeLoopActive = false;
    if (_speech.isListening) {
      try {
        await _speech.cancel();
      } catch (_) {}
      for (int i = 0; i < 30; i++) {
        await Future.delayed(const Duration(milliseconds: 50));
        if (!_speech.isListening) break;
      }
      await Future.delayed(const Duration(milliseconds: 150));
    }
    isWakeListening.value = false;
  }
}
