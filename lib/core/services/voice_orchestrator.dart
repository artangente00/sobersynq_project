// lib/core/services/voice_orchestrator.dart
//
// VoiceOrchestrator — GetxService coordinator for the full voice pipeline
//
// Wires together:
//   CelionVADService    → on-device speech detection (Layer 1)
//   KeywordDetectionService → GCP STT keyword classification (Layer 2)
//   GoogleTTSService    → neural TTS synthesis
//
// Consumers (VoiceModeController) subscribe to stateStream and
// keywordStream to react to pipeline events.

import 'dart:async';
import 'package:get/get.dart';
import '../models/celion_models.dart';
import 'celion_vad_service.dart';
import 'keyword_detection_service.dart';
import 'google_tts_service.dart';

class VoiceOrchestrator extends GetxService {
  final CelionVADService _vadService = CelionVADService();
  late final KeywordDetectionService _keywordService;
  late final GoogleTTSService _ttsService;

  VoiceState _state = VoiceState.idle;
  final _stateController = StreamController<VoiceState>.broadcast();
  final _keywordController = StreamController<KeywordEvent>.broadcast();

  Stream<VoiceState> get stateStream => _stateController.stream;
  Stream<KeywordEvent> get keywordStream => _keywordController.stream;
  VoiceState get currentState => _state;

  @override
  void onInit() {
    super.onInit();
    _keywordService = KeywordDetectionService();
    _ttsService = Get.find<GoogleTTSService>();
    _wireCallbacks();
  }

  // ─── Wire VAD → Keyword → State events ──────────────────────────────
  void _wireCallbacks() {
    _vadService.onSpeechDetected = (clip) async {
      _setState(VoiceState.classifying);
      await _keywordService.processAudioClip(clip);
    };

    _vadService.onSpeechStart = () => _setState(VoiceState.listening);

    _vadService.onSpeechEnd = () {
      if (_state == VoiceState.listening) _setState(VoiceState.standby);
    };

    _vadService.onError = (_) => _setState(VoiceState.error);

    _keywordService.onKeywordDetected = (event) {
      _keywordController.add(event);
      _setState(VoiceState.triggered);
    };
  }

  // ─── Start background listening ──────────────────────────────────────
  Future<void> startListening() async {
    _setState(VoiceState.standby);
    await _vadService.startListening();
  }

  // ─── Stop listening ──────────────────────────────────────────────────
  Future<void> stopListening() async {
    await _vadService.stopListening();
    _setState(VoiceState.idle);
  }

  // ─── Speak text via GoogleTTS ─────────────────────────────────────────
  Future<TTSResult?> speak({
    required String text,
    required CelionMode mode,
  }) async {
    _setState(VoiceState.speaking);
    try {
      final result = await _ttsService.synthesize(text: text, mode: mode);
      if (result == null) _setState(VoiceState.standby);
      return result;
    } catch (_) {
      _setState(VoiceState.standby);
      return null;
    }
  }

  // ─── Called when audio playback finishes ─────────────────────────────
  void onPlaybackComplete() => _setState(VoiceState.standby);

  void _setState(VoiceState state) {
    _state = state;
    if (!_stateController.isClosed) _stateController.add(state);
  }

  @override
  void onClose() {
    _vadService.dispose();
    _stateController.close();
    _keywordController.close();
    super.onClose();
  }
}
