// lib/features/voice_mode/presentation/controllers/voice_mode_controller.dart

import 'dart:async';
import 'package:get/get.dart';
import '../../../../../core/models/celion_models.dart';
import '../../../../../core/services/grok_service.dart';
import '../../../../../core/services/speech_service.dart';
import '../../../../../core/services/voice_orchestrator.dart';
import '../../../../../core/services/text_to_speech_service.dart';
import '../../../../../core/services/celion_audio_player.dart';

class VoiceModeController extends GetxController {
  final VoiceOrchestrator _orchestrator;
  final GrokService _grokService;
  final SpeechService _speechService;
  final TextToSpeechService _ttsService;

  VoiceModeController()
      : _orchestrator = Get.find<VoiceOrchestrator>(),
        _grokService = Get.find<GrokService>(),
        _speechService = Get.find<SpeechService>(),
        _ttsService = Get.find<TextToSpeechService>();

  // ─── Observables ───────────────────────────────────────────────────
  final voiceState = VoiceState.idle.obs;
  final transcribedText = Rxn<String>();
  final celionResponse = Rxn<String>();
  final isLoading = false.obs;
  final activeMode = CelionMode.defaultMode.obs;
  final crisisLevel = CrisisLevel.none.obs;

  // ─── Audio player (owned here, wired to screen's avatar key) ──────
  final audioPlayer = CelionAudioPlayer();
  Function(int visemeIndex)? onViseme;

  StreamSubscription<VoiceState>? _stateSub;
  StreamSubscription<KeywordEvent>? _keywordSub;

  // ─── Conversation history for multi-turn context ──────────────────
  final List<Map<String, dynamic>> _history = [];

  @override
  void onInit() {
    super.onInit();

    // Sync mode from CelionChatController if it exists
    try {
      final chatCtrl = Get.find<dynamic>(tag: 'celion_chat');
      if (chatCtrl != null) {
        activeMode.value = (chatCtrl.activeMode?.value as CelionMode?) ??
            CelionMode.defaultMode;
      }
    } catch (_) {}

    _stateSub = _orchestrator.stateStream.listen((s) => voiceState.value = s);
    _keywordSub = _orchestrator.keywordStream.listen(_handleKeywordEvent);

    audioPlayer.onViseme = (idx) => onViseme?.call(idx);
    audioPlayer.onPlaybackComplete = _orchestrator.onPlaybackComplete;
  }

  void _handleKeywordEvent(KeywordEvent event) {
    if (event.tier == KeywordTier.crisis) {
      crisisLevel.value = CrisisLevel.suicidal;
    } else if (event.tier == KeywordTier.struggle) {
      crisisLevel.value = CrisisLevel.struggle;
    }
  }

  // ─── Mic control ──────────────────────────────────────────────────
  Future<void> startListening() async {
    transcribedText.value = null;
    celionResponse.value = null;
    _speechService.setMicEnabled(true);
    await _speechService.startListening(
      onPartialResult: (text) => transcribedText.value = text,
      onResult: (text) {
        transcribedText.value = text;
        if (text.trim().isNotEmpty) sendVoiceMessage(text.trim());
      },
    );
    voiceState.value = VoiceState.listening;
  }

  Future<void> stopListening() async {
    _speechService.setMicEnabled(false);
    await _speechService.stopListening();
    if (voiceState.value == VoiceState.listening) {
      voiceState.value = VoiceState.standby;
    }
  }

  // ─── Send transcribed text to Grok → TTS ──────────────────────────
  Future<void> sendVoiceMessage(String text) async {
    if (text.trim().isEmpty || isLoading.value) return;

    transcribedText.value = text;
    celionResponse.value = null;
    isLoading.value = true;

    // Guardrails
    crisisLevel.value = CelionGuardrails.detectCrisisLevel(text);

    if (CelionGuardrails.isOffTopic(text)) {
      _deliverResponse(
        "I'm here for your recovery journey. What's going on with you today?",
      );
      return;
    }

    try {
      final response = await _grokService.getOracleResponse(
        userMessage: text,
        userContext: 'User is speaking via voice mode.',
        conversationHistory: _history,
        isVoiceMode: true,
        toneMode: activeMode.value.toneMode,
      );

      _history.addAll([
        {'role': 'user', 'content': text},
        {'role': 'assistant', 'content': response},
      ]);

      await _deliverResponse(response);
    } catch (e) {
      isLoading.value = false;
      celionResponse.value = 'I ran into a connection issue. Try again.';
    }
  }

  // ─── Deliver response: try GCP TTS → fallback to flutter_tts ──────
  Future<void> _deliverResponse(String text) async {
    celionResponse.value = text;
    isLoading.value = false;

    // Try Google TTS (rich WAV with viseme timings)
    final ttsResult = await _orchestrator.speak(
      text: text,
      mode: activeMode.value,
    );

    if (ttsResult != null) {
      await audioPlayer.playTTSResult(ttsResult);
    } else {
      // Fallback to flutter_tts (offline, free)
      voiceState.value = VoiceState.speaking;
      await _ttsService.speak(text);
      voiceState.value = VoiceState.standby;
    }
  }

  void setMode(CelionMode mode) => activeMode.value = mode;

  void clearConversation() {
    _history.clear();
    transcribedText.value = null;
    celionResponse.value = null;
    crisisLevel.value = CrisisLevel.none;
  }

  @override
  void onClose() {
    _stateSub?.cancel();
    _keywordSub?.cancel();
    audioPlayer.dispose();
    _orchestrator.stopListening();
    super.onClose();
  }
}
