import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';

class TextToSpeechService extends GetxService {
  final FlutterTts _tts = FlutterTts();
  final RxBool isSpeaking = false.obs;
  final RxString lastError = ''.obs;
  Completer<void>? _speakCompleter;
  final RxDouble speechLevel =
      0.0.obs; // 0.0 - 1.0 amplitude envelope for visuals

  @override
  void onInit() {
    super.onInit();
    _configureTts();
  }

  Future<void> _configureTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.50);
    await _tts.setPitch(0.75); // lower pitch for a deeper male tone
    await _tts.setVolume(1.0);
    // iOS: allow TTS to play over other audio sessions and through the speaker.
    // Without this, flutter_tts defaults to .ambient which is muted by the
    // silent switch and blocked when another plugin holds .playAndRecord.
    await _tts.setSharedInstance(true);
    await _tts.setIosAudioCategory(
      IosTextToSpeechAudioCategory.playback,
      [
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
        IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
      ],
      IosTextToSpeechAudioMode.defaultMode,
    );
    await _setPreferredVoice();

    _tts.setCompletionHandler(() {
      isSpeaking.value = false;
      _speakCompleter?.complete();
      _speakCompleter = null;
      speechLevel.value = 0.0;
    });

    _tts.setCancelHandler(() {
      isSpeaking.value = false;
      _speakCompleter?.complete();
      _speakCompleter = null;
      speechLevel.value = 0.0;
    });

    _tts.setErrorHandler((msg) {
      isSpeaking.value = false;
      lastError.value = msg;
      _speakCompleter?.complete();
      _speakCompleter = null;
      speechLevel.value = 0.0;
      debugPrint('TTS error: $msg');
    });
  }

  /// Pick the best en-US voice for the given gender preference ('male' or 'female').
  /// Falls back to any en-US voice if a gender match isn't found.
  Future<void> _setPreferredVoice({bool preferFemale = false}) async {
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) return;

      Map<String, String>? bestMatch;

      final femaleTokens = ['samantha', 'ava', 'allison', 'karen', 'victoria', 'zoe', 'female', 'f1', 'f2'];
      final maleTokens = ['alex', 'daniel', 'aaron', 'fred', 'tom', 'male', 'm1', 'm2'];
      final preferredTokens = preferFemale ? femaleTokens : maleTokens;

      for (final dynamic v in voices) {
        if (v is! Map) continue;
        final locale = (v['locale'] ?? '').toString().toLowerCase();
        final name = (v['name'] ?? '').toString().toLowerCase();
        final gender = (v['gender'] ?? '').toString().toLowerCase();
        final isEnUs = locale.contains('en-us');

        final genderMatch = preferFemale
            ? gender.contains('female') || preferredTokens.any(name.contains)
            : (gender.contains('male') && !gender.contains('female')) || preferredTokens.any(name.contains);

        if (isEnUs && genderMatch) {
          bestMatch = Map<String, String>.from(
            v.map((k, value) => MapEntry(k.toString(), value.toString())),
          );
          break;
        }
        if (bestMatch == null && isEnUs) {
          bestMatch = Map<String, String>.from(
            v.map((k, value) => MapEntry(k.toString(), value.toString())),
          );
        }
      }

      if (bestMatch != null) {
        await _tts.setVoice(bestMatch);
        await _tts.setPitch(preferFemale ? 1.05 : 0.75);
        debugPrint('TTS voice set to ${bestMatch['name']} / ${bestMatch['locale']}');
      }
    } catch (e) {
      debugPrint('TTS voice selection failed: $e');
    }
  }

  /// Switch between male and female device voices at runtime.
  /// Call this when the user picks a voice in settings.
  /// [voice] accepts 'shimmer', 'nova' (→ female) or anything else (→ male).
  Future<void> setVoicePreset(String voice) async {
    final preferFemale = {'shimmer', 'nova'}.contains(voice.toLowerCase().trim());
    await _setPreferredVoice(preferFemale: preferFemale);
  }

  Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    lastError.value = '';
    await stop();
    _speakCompleter = Completer<void>();
    isSpeaking.value = true;
    speechLevel.value = 0.85;
    await _tts.speak(trimmed);
    return _pendingSpeakFuture();
  }

  Future<void> stop() async {
    await _tts.stop();
    isSpeaking.value = false;
    _speakCompleter?.complete();
    _speakCompleter = null;
    speechLevel.value = 0.0;
  }

  Future<void> _pendingSpeakFuture() {
    final completer = _speakCompleter;
    if (completer != null) {
      return completer.future;
    }
    return Future.value();
  }

  @override
  void onClose() {
    _tts.stop();
    super.onClose();
  }
}
