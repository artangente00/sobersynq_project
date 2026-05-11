import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sound_stream/sound_stream.dart';

import 'realtime_oracle_service.dart';

enum VoiceState { idle, listening, processing, thinking, speaking }

/// Handles full-duplex realtime audio with xAI (Grok) Realtime API.
/// - Streams mic PCM16 frames to the websocket.
/// - Plays response.audio.delta frames as they arrive.
/// - Lets xAI server VAD decide turn boundaries.
class RealtimeVoiceSession extends GetxService {
  // OpenAI Realtime audio is typically 24kHz PCM16.
  //
  // Important iOS note:
  // `sound_stream` PlayerStream can be unreliable at 24kHz on iOS on some devices
  // (silent playback even though we receive `response.audio.delta` frames).
  // To make playback robust, we upsample 24kHz PCM16 -> 48kHz PCM16 (x2) for iOS
  // and run the player at 48kHz. Mic capture stays at 24kHz (what Realtime expects).
  static const int _inputSampleRateHz = 24000;
  static const int _androidPlaybackSampleRateHz = 24000;
  static const int _iosPlaybackSampleRateHz = 48000;
  static const double _iosPlaybackGain =
      1.9; // software boost for low iOS output
  // Keep iOS in half-duplex mode by default to prevent assistant self-echo.
  // Enabling call-like full duplex can let playback leak into mic capture on
  // some devices (Celion hears/responds to herself).
  static const bool _iosPreferCallLikeRealtime = false;

  int get _recordSampleRateHz => _inputSampleRateHz;
  int get _playbackSampleRateHz {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosPlaybackSampleRateHz;
    }
    return _androidPlaybackSampleRateHz;
  }

  int get _minSpeechSamples {
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final seconds = isIos
        ? (_currentTurnIsFirstAfterSessionStart ? 0.075 : 0.10)
        : 0.10;
    return (_recordSampleRateHz * seconds).round();
  }

  // Minimum audio to consider a "real" utterance. Keeping this close to 100ms
  // helps short greetings ("hello") register without requiring repeats.
  int get _minCommitBytes {
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final seconds = isIos
        ? (_currentTurnIsFirstAfterSessionStart ? 0.075 : 0.10)
        : 0.10;
    return (_recordSampleRateHz * seconds * 2).round(); // mono PCM16
  }

  static const String _defaultVoice = 'onyx';

  // Local "sanity" VAD to prevent phantom turns from background noise.
  // IMPORTANT: this must be permissive enough to catch quiet speech on some devices.
  double get _localVadRmsThreshold {
    // iOS mic amplitude from some devices can be noticeably lower; keep this
    // permissive so the first turn reliably triggers responses.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 0.004;
    }
    return 0.008;
  }

  double get _localVadPeakThreshold {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 0.012;
    }
    return 0.020;
  }

  int get _localVadMinHits {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 1;
    }
    return 2;
  }

  final RealtimeOracleService _rt = Get.find<RealtimeOracleService>();
  final RecorderStream _recorder = RecorderStream();
  final PlayerStream _player = PlayerStream();
  final AudioPlayer _iosFallbackPlayer = AudioPlayer();
  static const MethodChannel _audioSessionChannel = MethodChannel(
    'soberSynq/audioSession',
  );

  final Rx<VoiceState> voiceState = VoiceState.idle.obs;
  VoiceState get currentState => voiceState.value;
  bool get isListening => voiceState.value == VoiceState.listening;

  VoidCallback? onSpeechDetected;
  void Function(String text)? onPartialText;
  void Function(String text)? onFinalText;
  void Function(String text)? onFinalUserTranscript;

  void Function(String user, String ai)? onConversationComplete;

  /// Optional safety fallback: if the server returns assistant text but no audio
  /// deltas arrive (common on some iOS devices), the host app can speak the text
  /// via a separate TTS pipeline. This callback should resolve when playback is done.
  Future<void> Function(String aiText)? onTtsFallback;

  /// Optional guardrail hook (e.g., to block utility questions in voice mode).
  /// If provided and returns false, we will still create a response, but with a
  /// redirect instruction instead of answering the user's request.
  bool Function(String userText)? allowUserMessage;
  String Function(String userText)? guardrailRedirectInstruction;

  StreamSubscription<Uint8List>? _recSub;
  StreamSubscription<dynamic>? _wsSub;
  StreamSubscription<SoundStreamStatus>? _playerStatusSub;
  bool _sessionOpen = false;
  String? _sessionInstructions;
  String? _sessionVoice;
  String? _lastUserText;
  String? _lastAiText;
  String? _recentAssistantTextForEcho;
  DateTime? _recentAssistantTextAt;
  final StringBuffer _textBuffer = StringBuffer();
  final StringBuffer _userTranscriptBuffer = StringBuffer();
  final Queue<Uint8List> _audioQueue = Queue<Uint8List>();
  bool _audioPumpRunning = false;
  int _iosPlayerNotReadyStreak = 0;
  final BytesBuilder _iosStartPlaybackBuffer = BytesBuilder(copy: false);
  bool _iosPlaybackPrimedThisResponse = false;
  int _capturedSamples = 0;
  int _appendedBytes = 0;
  bool _localSpeechSeen = false;
  int _localVadHits = 0;
  bool _iosNoiseGateOpen = false;
  int _iosNoiseGateSilentFrames = 0;
  bool _bargeInTriggered = false;
  DateTime? _lastBargeInAt;
  bool _hasSpeechDetected = false;
  int _turnId = 0;
  bool _isPlaying = false;
  SoundStreamStatus? _lastPlayerStatus;
  DateTime? _lastPlayerStatusAt;
  DateTime? _lastPlaybackRestartAt;
  bool _restartingPlayback = false;
  bool _micPausedForPlayback = false;
  bool _speakerRouteForced = false;
  bool _responseInFlight = false;
  bool _receivedAudioThisResponse = false;
  bool _seenOutputTextThisResponse = false;
  DateTime? _lastAudioDeltaAt;
  DateTime? _lastAudioWriteAt;
  DateTime? _firstAudioWriteAt;
  int _audioBytesWrittenThisResponse = 0;
  bool _audioDoneReceived = false;
  bool _resumeAfterPlayback = false;
  bool _resetAfterPlayback = false;
  Timer? _playbackDrainTimer;
  Timer? _debugLogTimer;
  bool _commitPending = false;
  Timer? _commitWaitTimer;
  Timer? _commitHardTimeoutTimer;
  Timer? _commitFallbackTimer;
  bool _sawCommittedThisTurn = false;
  bool _awaitingUserTranscript = false;
  int _forceCommitRetries = 0;

  // iOS playback: `sound_stream` is sensitive to chunk sizes. Large writes can
  // be partially dropped, which sounds like the assistant says 1–2 words and
  // then goes silent. Keep chunks small and aligned to 16-bit samples.
  static const int _iosMaxWriteBytes = 4096; // must be even for PCM16
  static const int _iosStartPlaybackMinBytes = 12000; // ~125ms @ 48k mono pcm16
  final BytesBuilder _iosPcm24kBuffer = BytesBuilder(copy: false);
  bool _iosAbortStreamingThisResponse = false;
  bool _iosFallbackPlaybackInProgress = false;
  DateTime? _ignoreMicUntil;
  DateTime? _turnListeningStartedAt;
  bool _firstTurnAfterSessionStart = false;
  bool _currentTurnIsFirstAfterSessionStart = false;
  bool _httpFallback = false; // true when xAI WebSocket is unavailable

  bool _withinIgnoreMicWindow() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
    final until = _ignoreMicUntil;
    if (until == null) return false;
    return DateTime.now().isBefore(until);
  }

  String _normalizeEchoText(String s) {
    final lower = s.toLowerCase();
    final sb = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final c = lower.codeUnitAt(i);
      final isLetter = (c >= 97 && c <= 122);
      final isDigit = (c >= 48 && c <= 57);
      if (isLetter || isDigit) {
        sb.writeCharCode(c);
      } else {
        sb.write(' ');
      }
    }
    var normalized = sb.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    // Common shorthand from speech transcripts.
    normalized = normalized.replaceAll(RegExp(r'\bu\b'), 'you');
    normalized = normalized.replaceAll(RegExp(r'\bur\b'), 'your');
    return normalized;
  }

  bool _looksLikeAssistantEcho(String userText) {
    final recentAt = _recentAssistantTextAt;
    final isRecentAssistantText =
        recentAt != null &&
        DateTime.now().difference(recentAt) <= const Duration(seconds: 4);
    String ai = (_lastAiText ?? '').trim();
    if (ai.isEmpty) {
      final recent = (_recentAssistantTextForEcho ?? '').trim();
      final at = _recentAssistantTextAt;
      if (recent.isNotEmpty &&
          at != null &&
          DateTime.now().difference(at) <= const Duration(seconds: 6)) {
        ai = recent;
      }
    }
    if (ai.isEmpty) return false;
    final u = _normalizeEchoText(userText);
    final a = _normalizeEchoText(ai);
    if (u.isEmpty || a.isEmpty) return false;
    final uTokens = u.split(' ').where((t) => t.isNotEmpty).toList();
    final veryShortUser = uTokens.length <= 2;
    final mentionsCelion = u.contains('celion') || u.contains('celiion');
    if (isRecentAssistantText && _looksLikeAssistantNameIntroEcho(u, a)) {
      return true;
    }
    if (_looksLikeAssistantIdentityEcho(u, a)) return true;
    // Don't treat tiny generic phrases as echo; this caused false drops like
    // "Can you" on real user turns.
    if (veryShortUser && !mentionsCelion) return false;
    // On iOS we only drop strong, explicit identity echoes.
    // Phrase-overlap heuristics were causing false positives for real user
    // utterances like "need help with today".
    return false;
  }

  bool _looksLikeAssistantNameIntroEcho(String userNorm, String aiNorm) {
    // Catch "I'm Celia" type transcripts that are actually echo from
    // assistant self-intro like "I'm Celion".
    final userWords = userNorm.split(' ').where((w) => w.isNotEmpty).toList();
    if (userWords.length > 5) return false;

    final aiHasCelionLike = RegExp(r'\bceli[a-z]*\b').hasMatch(aiNorm);
    if (!aiHasCelionLike) return false;

    final aiIntro = RegExp(r'\b(i am|im|i m)\s+celi[a-z]*\b').hasMatch(aiNorm);
    final userLooksLikeNameOnly =
        userWords.length <= 3 &&
        RegExp(r'^(i am|im|i m)\s+celi[a-z]*$').hasMatch(userNorm);
    if (userLooksLikeNameOnly) return true;

    final userSingleName =
        userWords.length == 1 && RegExp(r'^celi[a-z]*$').hasMatch(userWords[0]);
    if (userSingleName) return true;

    if (!aiIntro) return false;

    final userIntro = RegExp(
      r'\b(i am|im|i m)\s+celi[a-z]*\b',
    ).hasMatch(userNorm);
    return userIntro;
  }

  bool _looksLikeAssistantIdentityEcho(String userNorm, String aiNorm) {
    final mentionsCelion =
        userNorm.contains('celion') || userNorm.contains('celiion');
    if (!mentionsCelion) return false;
    final words = userNorm.split(' ').where((w) => w.isNotEmpty).length;
    if (words > 6) return false;
    return aiNorm.contains('celion');
  }

  Future<void> startSession({
    String? systemPrompt,
    String? sessionVoice,
  }) async {
    final instructions = _normalizeSystemPrompt(systemPrompt);
    _sessionInstructions = instructions;
    final voiceRaw = sessionVoice ?? _sessionVoice ?? _defaultVoice;
    final voice = voiceRaw.trim().toLowerCase();
    _sessionVoice = (_isValidVoice(voice) ? voice : _defaultVoice);
    if (!_sessionOpen) {
      bool wsOk = false;
      try {
        await _rt.ensureConnected();
        wsOk = true;
      } catch (e) {
        debugPrint(
          '[RealtimeVoice] WebSocket unavailable; using HTTP fallback: $e',
        );
        _httpFallback = true;
      }
      if (wsOk) {
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          try {
            await _audioSessionChannel.invokeMethod('setVoiceChat', {
              'enabled': true,
            });
          } catch (e) {
            debugPrint(
              '[RealtimeVoice] iOS audio session voiceChat failed: $e',
            );
          }
        }
        if (!kIsWeb) {
          await _player.initialize(
            sampleRate: _playbackSampleRateHz,
            showLogs: kDebugMode,
          );
          _playerStatusSub?.cancel();
          _playerStatusSub = _player.status.listen((s) {
            _lastPlayerStatus = s;
            _lastPlayerStatusAt = DateTime.now();
            debugPrint('[RealtimeVoice] player status: $s');

            // iOS: PlayerStream can unexpectedly stop when the audio session changes
            // (route changes, interruptions). If we're in the middle of a response,
            // kick it back into Playing so audio doesn't cut after the first words.
            if (!kIsWeb &&
                defaultTargetPlatform == TargetPlatform.iOS &&
                s == SoundStreamStatus.Stopped &&
                voiceState.value == VoiceState.speaking &&
                (_receivedAudioThisResponse || _audioQueue.isNotEmpty)) {
              // If the player stops mid-response, streaming playback is unreliable
              // on this device. Abort streaming and fall back to WAV playback at
              // the end of the response.
              _iosAbortStreamingThisResponse = true;
              _audioQueue.clear();
              unawaited(_ensureIosPlaybackRunning(aggressive: true));
            }
          });
          // iOS often routes playAndRecord audio to the receiver by default.
          // Force speaker output so the assistant is actually audible.
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            try {
              await _player.usePhoneSpeaker(true);
            } catch (_) {}
          }
          await _player.start();
        }
        _wsSub?.cancel();
        _wsSub = _rt.stream.listen(_handleRealtimeEvent, onError: (_) {});
      }
      voiceState.value = VoiceState.idle;
      _sessionOpen = true;
    }
    if (!_httpFallback) {
      _rt.send({'type': 'session.update', 'session': _buildSessionPayload()});
    }
    _resetSpeechState();
    _firstTurnAfterSessionStart = true;
  }

  Future<void> updateVoice(String voice) async {
    final normalized = voice.trim().toLowerCase();
    final v = _isValidVoice(normalized) ? normalized : _defaultVoice;
    _sessionVoice = v;
    if (!_sessionOpen) return;
    _rt.send({'type': 'session.update', 'session': _buildSessionPayload()});
  }

  Future<void> stopSession({
    bool drain = false,
    Duration drainTimeout = const Duration(seconds: 2),
  }) async {
    // Always stop mic capture immediately so we never "listen" after the user exits voice mode.
    _recSub?.cancel();
    _recSub = null;
    if (!kIsWeb) await _recorder.stop();

    if (drain) {
      // Keep the websocket listener alive briefly so late events (especially
      // conversation.item.input_audio_transcription.completed) can arrive and
      // be persisted by the caller. This avoids "voice turn visible live, but
      // missing from history" when the user exits quickly.
      final deadline = DateTime.now().add(drainTimeout);
      while (DateTime.now().isBefore(deadline)) {
        final draining =
            _responseInFlight || _commitPending || _awaitingUserTranscript;
        if (!draining) {
          break;
        }
        await Future.delayed(const Duration(milliseconds: 50));
      }
    }

    _wsSub?.cancel();
    _wsSub = null;
    _playerStatusSub?.cancel();
    _playerStatusSub = null;
    try {
      await _iosFallbackPlayer.stop();
    } catch (_) {}
    _iosFallbackPlaybackInProgress = false;
    // Only stop _player if it was actually started (WebSocket path).
    // In HTTP fallback _player is never initialised; calling stop() on it
    // registers a new AVAudio engine node that conflicts with _chatAudioPlayer
    // and causes EXC_BAD_ACCESS in AVAudioIONodeImpl::AUI().
    if (!kIsWeb && !_httpFallback) await _player.stop();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await _audioSessionChannel.invokeMethod('setVoiceChat', {
          'enabled': false,
        });
      } catch (_) {}
    }
    _sessionOpen = false;
    _httpFallback = false;
    _micPausedForPlayback = false;
    voiceState.value = VoiceState.idle;
    _sessionInstructions = null;
    _sessionVoice = null;
    _textBuffer.clear();
    _speakerRouteForced = false;
    _resetSpeechState();
    _firstTurnAfterSessionStart = false;
    _currentTurnIsFirstAfterSessionStart = false;
  }

  Future<void> startTalking() async {
    if (!_sessionOpen) {
      try {
        await startSession();
      } catch (e) {
        debugPrint('[RealtimeVoice] startSession failed in startTalking: $e');
        voiceState.value = VoiceState.idle;
        return;
      }
    }
    if (voiceState.value == VoiceState.listening) return;
    // HTTP fallback: xAI WebSocket unavailable — signal listening state.
    // oracle_controller watches voiceState and starts SpeechService.
    if (_httpFallback) {
      voiceState.value = VoiceState.listening;
      return;
    }
    // Never re-open the mic while Celion is speaking — without hardware AEC
    // she will hear and transcribe her own voice, creating a response loop.
    // iOS in call-like mode is the only exception (intentional full-duplex).
    if (!kIsWeb &&
        !(defaultTargetPlatform == TargetPlatform.iOS &&
            _iosPreferCallLikeRealtime) &&
        (voiceState.value == VoiceState.speaking || _responseInFlight)) {
      return;
    }
    final hadRecentPlaybackBeforeTurn =
        _lastAudioWriteAt != null || _iosFallbackPlaybackInProgress;
    _currentTurnIsFirstAfterSessionStart = _firstTurnAfterSessionStart;
    _firstTurnAfterSessionStart = false;
    _micPausedForPlayback = false;
    await _prepareNewTurn();

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // Only apply an ignore window when resuming after assistant playback.
      // Applying this unconditionally drops the user's first words.
      if (hadRecentPlaybackBeforeTurn) {
        _ignoreMicUntil = DateTime.now().add(const Duration(milliseconds: 600));
      } else {
        _ignoreMicUntil = null;
      }
      _rt.send({'type': 'input_audio_buffer.clear'});
    }

    if (!kIsWeb) {
      await _recorder.stop();
      await _recorder.initialize(sampleRate: _recordSampleRateHz);
      _recSub?.cancel();
      _recSub = _recorder.audioStream.listen(
        _handleRecorderChunk,
        onError: (_) {},
        cancelOnError: true,
      );
      _capturedSamples = 0;
      _hasSpeechDetected = false;
      _textBuffer.clear();
      _turnListeningStartedAt = DateTime.now();
      await _recorder.start();
    }
    voiceState.value = VoiceState.listening;

    // Diagnostic: log how many audio bytes are being sent to xAI every 5s.
    // If this stays at 0 the mic is not capturing (emulator or permission issue).
    _debugLogTimer?.cancel();
    _debugLogTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (voiceState.value != VoiceState.listening) {
        _debugLogTimer?.cancel();
        return;
      }
      debugPrint(
        '[RealtimeVoice] mic bytes sent in last 5s: $_appendedBytes '
        '| localSpeech=$_localSpeechSeen',
      );
      _appendedBytes = 0;
    });
  }

  /// Manually commits the audio buffer and requests a response from xAI.
  /// Bypasses server VAD — useful on emulators where mic input is silent,
  /// or as a "tap to send" UX on real devices.
  Future<void> forceResponse() async {
    if (!_sessionOpen || voiceState.value != VoiceState.listening) return;
    _debugLogTimer?.cancel();
    debugPrint('[RealtimeVoice] forceResponse() called — committing buffer');

    // Commit whatever audio was captured.
    _rt.send({'type': 'input_audio_buffer.commit'});
    voiceState.value = VoiceState.processing;
    _responseInFlight = true;
    final turn = ++_turnId;

    final responsePayload = <String, dynamic>{
      'modalities': ['audio', 'text'],
      'metadata': {
        'client_event_id': 'force-turn-$turn',
        'turn': turn.toString(),
      },
      if ((_sessionInstructions?.isNotEmpty ?? false))
        'instructions': _sessionInstructions,
    };
    _rt.send({'type': 'response.create', 'response': responsePayload});
    debugPrint(
      '[RealtimeVoice] forceResponse: response.create sent turn=$turn',
    );
  }

  /// Triggers Celion to speak an opening greeting without any user input.
  /// Call this once after [startTalking] when the session screen first opens.
  Future<void> sendGreeting(String text) async {
    // Give the audio player time to fully initialise.
    await Future.delayed(const Duration(milliseconds: 600));
    if (!_sessionOpen) return;
    if (voiceState.value != VoiceState.listening) return;
    // HTTP fallback: speak greeting directly via TTS (no WebSocket needed).
    if (_httpFallback) {
      unawaited(_runTtsFallbackThenResume(text));
      return;
    }
    if (_responseInFlight) return;

    _responseInFlight = true;
    voiceState.value = VoiceState.processing;
    final turn = ++_turnId;

    // Inject a hidden user turn so the conversation history is coherent,
    // then immediately trigger a response with the greeting instruction.
    _rt.send({
      'type': 'conversation.item.create',
      'item': {
        'type': 'message',
        'role': 'user',
        'content': [
          {'type': 'input_text', 'text': '__greeting_trigger__'},
        ],
      },
    });
    _rt.send({
      'type': 'response.create',
      'response': {
        'modalities': ['audio', 'text'],
        'instructions': 'Greet the user warmly. Say exactly: "$text"',
        'metadata': {
          'client_event_id': 'greeting-$turn',
          'turn': turn.toString(),
        },
      },
    });
    debugPrint('[RealtimeVoice] sendGreeting: turn=$turn text="$text"');
  }

  Future<void> _prepareNewTurn() async {
    _capturedSamples = 0;
    _hasSpeechDetected = false;
    _textBuffer.clear();
    _appendedBytes = 0;
    _localSpeechSeen = false;
    _localVadHits = 0;
    _iosNoiseGateOpen = false;
    _iosNoiseGateSilentFrames = 0;
    _commitPending = false;
    _receivedAudioThisResponse = false;
    _seenOutputTextThisResponse = false;
    _lastAudioDeltaAt = null;
    _lastAudioWriteAt = null;
    _firstAudioWriteAt = null;
    _audioBytesWrittenThisResponse = 0;
    _audioDoneReceived = false;
    _resumeAfterPlayback = false;
    _resetAfterPlayback = false;
    _playbackDrainTimer?.cancel();
    _playbackDrainTimer = null;
    _audioQueue.clear();
    _iosStartPlaybackBuffer.clear();
    _iosPlaybackPrimedThisResponse = false;
    _iosPcm24kBuffer.clear();
    _iosAbortStreamingThisResponse = false;
    _iosFallbackPlaybackInProgress = false;
    _commitWaitTimer?.cancel();
    _commitWaitTimer = null;
    _commitHardTimeoutTimer?.cancel();
    _commitHardTimeoutTimer = null;
    _commitFallbackTimer?.cancel();
    _commitFallbackTimer = null;
    _sawCommittedThisTurn = false;
    _awaitingUserTranscript = false;
    _speakerRouteForced = false;
    _iosPlayerNotReadyStreak = 0;
  }

  Future<void> _pauseMicCaptureForPlayback() async {
    if (kIsWeb) return;
    if (_micPausedForPlayback) return;
    _micPausedForPlayback = true;
    try {
      await _recSub?.cancel();
    } catch (_) {}
    _recSub = null;
    // Do NOT stop the recorder — stopping/restarting the audio capture session
    // while the assistant is playing back can cause cut-off on some devices.
    // Cancelling the subscription is sufficient: no chunks reach xAI, so
    // server VAD will not be triggered by Celion's own voice.
  }

  Future<bool> stopTalking({
    bool commit = true,
    bool restartOnDiscard = true,
  }) async {
    if (voiceState.value != VoiceState.listening) return false;
    if (_httpFallback) {
      voiceState.value = VoiceState.idle;
      return false;
    }
    if (!kIsWeb) await _recorder.stop();
    await _recSub?.cancel();
    _recSub = null;

    if (!commit ||
        _capturedSamples < _minSpeechSamples ||
        _appendedBytes < _minCommitBytes) {
      _rt.send({'type': 'input_audio_buffer.clear'});
      _appendedBytes = 0;
      voiceState.value = VoiceState.idle;
      if (restartOnDiscard) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (voiceState.value == VoiceState.idle) {
            startTalking();
          }
        });
      }
      return false;
    }

    voiceState.value = VoiceState.processing;
    // server_vad will emit committed event; response will be sent there.
    return true;
  }

  Future<void> cancelAndFlushPlayback() async {
    await _bargeInCancel();
    // In HTTP fallback _player is never initialised; skip the stop/reinit cycle.
    // Reinitialising sound_stream's PlayerStream while _chatAudioPlayer is active
    // creates a second AVAudioEngine node that corrupts the shared IO node
    // and causes EXC_BAD_ACCESS in AVAudioIONodeImpl::AUI().
    if (!kIsWeb && !_httpFallback) {
      try {
        await _player.stop();
        await _player.initialize(
          sampleRate: _playbackSampleRateHz,
          showLogs: kDebugMode,
        );
        await _player.start();
      } catch (_) {}
    }
    voiceState.value = VoiceState.idle;
    _resetSpeechState();
  }

  Future<void> _ensureIosPlaybackRunning({bool aggressive = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final s = _lastPlayerStatus;
    if (s == SoundStreamStatus.Playing) return;
    if (_restartingPlayback) return;

    // `sound_stream` can briefly report `Stopped`/`Initialized` mid-stream even
    // while audio is still draining. Avoid restarting on transient status flips
    // because it can truncate playback (user hears only the first word).
    final lastStatusAt = _lastPlayerStatusAt;
    if (!aggressive &&
        lastStatusAt != null &&
        DateTime.now().difference(lastStatusAt) <
            const Duration(milliseconds: 500)) {
      return;
    }

    final now = DateTime.now();
    final last = _lastPlaybackRestartAt;
    if (last != null &&
        now.difference(last) < const Duration(milliseconds: 300)) {
      return;
    }

    _restartingPlayback = true;
    _lastPlaybackRestartAt = now;
    try {
      // First try a cheap restart (no re-init) to avoid audible glitches.
      try {
        await _player.start();
        return;
      } catch (_) {}

      // If that fails (or the player is stuck stopped), reinitialize.
      try {
        await _player.stop();
      } catch (_) {}
      await _player.initialize(
        sampleRate: _playbackSampleRateHz,
        showLogs: kDebugMode,
      );
      try {
        await _player.usePhoneSpeaker(true);
      } catch (_) {}
      await _player.start();
    } catch (e) {
      debugPrint('[RealtimeVoice] iOS playback restart failed: $e');
    } finally {
      _restartingPlayback = false;
    }
  }

  void _handleRecorderChunk(Uint8List chunk) {
    if (chunk.isEmpty || voiceState.value != VoiceState.listening) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      final until = _ignoreMicUntil;
      if (until != null && DateTime.now().isBefore(until)) {
        // Discard buffered frames (often containing assistant audio) that can be
        // delivered immediately after re-subscribing on iOS.
        return;
      }
      if (_micPausedForPlayback || _iosFallbackPlaybackInProgress) {
        return;
      }
    }

    // Mark "real" speech if mic energy crosses a small RMS threshold.
    // This is intentionally permissive so short greetings still work.
    final rms = _pcm16Rms(chunk);
    final peak = _pcm16Peak(chunk);
    final speechLike =
        rms >= _localVadRmsThreshold || peak >= _localVadPeakThreshold;
    if (speechLike) {
      _localVadHits++;
      if (_localVadHits >= _localVadMinHits) {
        _localSpeechSeen = true;
      }
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // Be slightly more permissive so quiet first words are not discarded.
      final openGate = rms >= 0.009 || peak >= 0.028;
      final keepGateOpen = rms >= 0.005 || peak >= 0.018;
      final lowSpeechLike = rms >= 0.0035 || peak >= 0.010;
      final veryLowSpeechLike = rms >= 0.0028 || peak >= 0.0085;
      final inWarmupWindow =
          _turnListeningStartedAt != null &&
          DateTime.now().difference(_turnListeningStartedAt!) <
              const Duration(milliseconds: 1500);
      final inEarlyStartWindow =
          _turnListeningStartedAt != null &&
          DateTime.now().difference(_turnListeningStartedAt!) <
              const Duration(milliseconds: 450);
      if (!_iosNoiseGateOpen) {
        if (!(openGate ||
            (inWarmupWindow && lowSpeechLike) ||
            (_currentTurnIsFirstAfterSessionStart &&
                inEarlyStartWindow &&
                veryLowSpeechLike))) {
          // Ignore low-energy ambient/background audio before speech starts.
          return;
        }
        _iosNoiseGateOpen = true;
        _iosNoiseGateSilentFrames = 0;
      } else {
        // Once we have detected speech in this turn, keep the gate open so
        // quieter syllables are not chopped (prevents "he hello", "of of").
        if (_localSpeechSeen || keepGateOpen) {
          _iosNoiseGateSilentFrames = 0;
        } else {
          _iosNoiseGateSilentFrames++;
          if (_iosNoiseGateSilentFrames >= 14) {
            _iosNoiseGateOpen = false;
            _iosNoiseGateSilentFrames = 0;
            return;
          }
        }
      }
    }

    _capturedSamples += chunk.lengthInBytes ~/ 2;
    _appendedBytes += chunk.lengthInBytes;
    _rt.send({
      'type': 'input_audio_buffer.append',
      'audio': base64Encode(chunk),
    });

    if (!_hasSpeechDetected && _localSpeechSeen) {
      _hasSpeechDetected = true;
      onSpeechDetected?.call();
    }
  }

  double _pcm16Rms(Uint8List bytes) {
    // Some iOS audio pipelines can produce byte order that doesn't match our
    // assumption. Compute both endians and take the larger value.
    return math.max(
      _pcm16RmsEndian(bytes, Endian.little),
      _pcm16RmsEndian(bytes, Endian.big),
    );
  }

  double _pcm16RmsEndian(Uint8List bytes, Endian endian) {
    if (bytes.length < 2) return 0.0;
    final bd = ByteData.sublistView(bytes);
    double sum = 0.0;
    int n = 0;
    for (int i = 0; i + 1 < bytes.length; i += 2) {
      final s = bd.getInt16(i, endian);
      final v = s / 32768.0;
      sum += v * v;
      n++;
    }
    if (n == 0) return 0.0;
    return math.sqrt(sum / n);
  }

  double _pcm16Peak(Uint8List bytes) {
    return math.max(
      _pcm16PeakEndian(bytes, Endian.little),
      _pcm16PeakEndian(bytes, Endian.big),
    );
  }

  double _pcm16PeakEndian(Uint8List bytes, Endian endian) {
    if (bytes.length < 2) return 0.0;
    final bd = ByteData.sublistView(bytes);
    int peak = 0;
    for (int i = 0; i + 1 < bytes.length; i += 2) {
      final s = bd.getInt16(i, endian).abs();
      if (s > peak) peak = s;
    }
    return peak / 32768.0;
  }

  Future<void> _bargeInCancel() async {
    if (_bargeInTriggered) return;
    final now = DateTime.now();
    if (_lastBargeInAt != null &&
        now.difference(_lastBargeInAt!) < const Duration(milliseconds: 1200)) {
      return;
    }
    // iOS: barge-in is unreliable without robust AEC and can incorrectly
    // cancel the assistant mid-sentence (user hears only 1–3 words). Prefer a
    // half-duplex experience instead of cancelling playback.
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        !_iosPreferCallLikeRealtime) {
      return;
    }
    _lastBargeInAt = now;
    _bargeInTriggered = true;
    if (_responseInFlight) {
      _rt.send({'type': 'response.cancel'});
    }
    _rt.send({'type': 'input_audio_buffer.clear'});
    _appendedBytes = 0;
    // In call-like mode, avoid hard player restarts on barge-in; frequent
    // stop/init/start cycles cause audible glitches and extra state churn.
    if (!(!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        _iosPreferCallLikeRealtime)) {
      try {
        await _player.stop();
        await _player.initialize(
          sampleRate: _playbackSampleRateHz,
          showLogs: kDebugMode,
        );
        await _player.start();
      } catch (_) {}
    }
    _isPlaying = false;
    _commitPending = false;
    _commitWaitTimer?.cancel();
    _commitWaitTimer = null;
    _commitHardTimeoutTimer?.cancel();
    _commitHardTimeoutTimer = null;
    _commitFallbackTimer?.cancel();
    _commitFallbackTimer = null;
    _sawCommittedThisTurn = false;
    voiceState.value = VoiceState.listening;
    Future.delayed(const Duration(milliseconds: 400), () {
      _bargeInTriggered = false;
    });
  }

  void _handleRealtimeEvent(dynamic event) {
    final data = _rt.tryDecode(event);
    if (data == null) return;
    final type = data['type']?.toString() ?? '';
    debugPrint('[RealtimeVoice] incoming event: $type');

    // xAI (like OpenAI) requires session.update to be sent AFTER session.created;
    // the voice field is locked at that point. Re-send the full session payload here
    // to guarantee the voice is honoured — the earlier send in startSession() is a
    // best-effort pre-send that may race with the server's session init.
    if (type == 'session.created') {
      debugPrint(
        '[RealtimeVoice] session.created → re-applying voice: ${_sessionVoice ?? _defaultVoice}',
      );
      _rt.send({'type': 'session.update', 'session': _buildSessionPayload()});
      return;
    }

    if (type == 'response.audio.delta' ||
        type == 'response.output_audio.delta') {
      final delta = data['delta']?.toString() ?? '';
      if (delta.isNotEmpty) {
        // Pause mic capture while Celion is speaking so she doesn't hear herself.
        // On iOS in call-like mode full-duplex is intentionally kept alive.
        if (!kIsWeb &&
            !(defaultTargetPlatform == TargetPlatform.iOS &&
                _iosPreferCallLikeRealtime)) {
          unawaited(_pauseMicCaptureForPlayback());
        }

        _receivedAudioThisResponse = true;
        _lastAudioDeltaAt = DateTime.now();
        _audioDoneReceived = false;
        _playbackDrainTimer?.cancel();
        _playbackDrainTimer = null;
        // iOS audio route can be stolen by other in-app sounds (system haptics,
        // etc.). Re-assert speaker route when we actually receive audio.
        if (!kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            !_speakerRouteForced) {
          _speakerRouteForced = true;
          unawaited(
            _player.usePhoneSpeaker(true).catchError((e) {
              debugPrint('[RealtimeVoice] usePhoneSpeaker failed: $e');
            }),
          );
        }
        _enterSpeakingState();
        // Google TTS is handling audio output — discard xAI audio bytes so the
        // player stays silent while we await the Neural2 synthesis in response.done.
        if (onTtsFallback != null) return;
        try {
          var bytes24k = base64Decode(delta);
          // PCM16 must be aligned to 2 bytes per sample.
          if (bytes24k.lengthInBytes.isOdd) {
            bytes24k = bytes24k.sublist(0, bytes24k.lengthInBytes - 1);
          }
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
            bytes24k = _applyPcm16Gain(bytes24k, _iosPlaybackGain);
          }
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
            // Buffer boosted 24kHz PCM so fallback loudness matches stream loudness.
            _iosPcm24kBuffer.add(bytes24k);
          }

          // If iOS streaming is unstable on this device, skip PlayerStream writes.
          if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.iOS &&
              _iosAbortStreamingThisResponse) {
            return;
          }

          var bytes = bytes24k;
          // iOS playback robustness: upsample to match the 48kHz player.
          if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.iOS &&
              _playbackSampleRateHz == _iosPlaybackSampleRateHz) {
            bytes = _upsamplePcm16x2(bytes);
          }
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
            // Enqueue and pump sequentially to avoid iOS race conditions where
            // concurrent writeChunk calls silently drop audio.
            if (!_iosPlaybackPrimedThisResponse) {
              _iosStartPlaybackBuffer.add(bytes);
              final staged = _iosStartPlaybackBuffer.length;
              if (staged < _iosStartPlaybackMinBytes && !_audioDoneReceived) {
                return;
              }
              _iosPlaybackPrimedThisResponse = true;
              final primedBytes = _iosStartPlaybackBuffer.takeBytes();
              _iosStartPlaybackBuffer.clear();
              for (final part in _splitPcm16(primedBytes, _iosMaxWriteBytes)) {
                _audioQueue.add(part);
              }
            } else {
              for (final part in _splitPcm16(bytes, _iosMaxWriteBytes)) {
                _audioQueue.add(part);
              }
            }
            unawaited(_pumpAudioQueue());
          } else {
            unawaited(
              _player.writeChunk(bytes).catchError((e) {
                debugPrint('[RealtimeVoice] writeChunk failed: $e');
              }),
            );
          }
        } catch (e) {
          debugPrint('[RealtimeVoice] audio.delta decode failed: $e');
        }
      }
      return;
    }

    if (type == 'response.audio.done' || type == 'response.output_audio.done') {
      _audioDoneReceived = true;
      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.iOS &&
          !_iosPlaybackPrimedThisResponse &&
          _iosStartPlaybackBuffer.isNotEmpty) {
        _iosPlaybackPrimedThisResponse = true;
        final tail = _iosStartPlaybackBuffer.takeBytes();
        _iosStartPlaybackBuffer.clear();
        for (final part in _splitPcm16(tail, _iosMaxWriteBytes)) {
          _audioQueue.add(part);
        }
        unawaited(_pumpAudioQueue());
      }
      // iOS: if streaming playback was aborted (player stopped mid-response),
      // play the buffered audio as a WAV so we get the full response.
      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.iOS &&
          _iosAbortStreamingThisResponse) {
        unawaited(_playBufferedIosResponseThenResume());
        return;
      }
      // When Google TTS is active, response.done will handle resume via
      // _runTtsFallbackThenResume — skip the drain check to avoid double-resume.
      if (onTtsFallback != null) return;
      _schedulePlaybackDrainCheck();
      return;
    }

    if (type == 'response.created') {
      _responseInFlight = true;
      _seenOutputTextThisResponse = false;
      // Proactively pause mic capture once the assistant response starts.
      // This prevents Celion's audio leaking into the mic and triggering
      // server VAD speech_started events that would cancel/loop playback.
      // iOS in call-like mode keeps full-duplex intentionally.
      if (!kIsWeb &&
          !(defaultTargetPlatform == TargetPlatform.iOS &&
              _iosPreferCallLikeRealtime)) {
        unawaited(_pauseMicCaptureForPlayback());
      }
      return;
    }

    if (type == 'response.output_text.delta') {
      if (!_responseInFlight) return;
      final delta = data['delta']?.toString() ?? '';
      if (delta.isNotEmpty) {
        _seenOutputTextThisResponse = true;
        _textBuffer.write(delta);
        onPartialText?.call(_textBuffer.toString());
      }
      return;
    }

    if (type == 'response.audio_transcript.delta' ||
        type == 'response.output_audio_transcript.delta') {
      if (!_responseInFlight) return;
      // Some sessions/devices emit BOTH output_text.delta and audio_transcript.delta.
      // Appending both makes replies look repeated/broken. Prefer output_text.
      if (_seenOutputTextThisResponse) return;
      final delta = data['delta']?.toString() ?? '';
      if (delta.isNotEmpty) {
        _textBuffer.write(delta);
        onPartialText?.call(_textBuffer.toString());
      }
      return;
    }

    if (type == 'conversation.item.input_audio_transcription.delta') {
      // Only accept transcript for the currently-committed turn. iOS can deliver
      // these events late; without this guard we can accidentally reuse an old
      // transcript and generate a "random" response.
      if (!_awaitingUserTranscript) return;
      if (_withinIgnoreMicWindow()) return;
      final delta = (data['delta'] ?? data['transcript'] ?? data['text'] ?? '')
          .toString();
      if (delta.isNotEmpty) {
        _userTranscriptBuffer.write(delta);
        // If our local RMS check missed speech (common on some iOS devices),
        // treat any transcript delta as real speech evidence.
        if (!_localSpeechSeen) {
          _localSpeechSeen = true;
          _hasSpeechDetected = true;
          onSpeechDetected?.call();
        }
      }
      return;
    }

    if (type == 'conversation.item.input_audio_transcription.completed') {
      if (!_awaitingUserTranscript) return;
      if (_withinIgnoreMicWindow()) {
        // Drop echoes from the assistant and clear the server buffer.
        _rt.send({'type': 'input_audio_buffer.clear'});
        _appendedBytes = 0;
        _commitPending = false;
        _awaitingUserTranscript = false;
        _userTranscriptBuffer.clear();
        return;
      }
      final full = (data['transcript'] ?? data['text'] ?? data['delta'] ?? '')
          .toString();
      final fallback = _userTranscriptBuffer.toString();
      final userText = (full.isNotEmpty ? full : fallback).trim();
      _userTranscriptBuffer.clear();
      if (userText.isNotEmpty) {
        if (!kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            _looksLikeNonLatinTranscript(userText)) {
          debugPrint(
            '[RealtimeVoice] suspect transcript encoding (iOS): $userText',
          );
          // Don't drop the whole turn. Keep it real-time by forcing a short
          // clarification response ("please repeat") instead of going silent.
          _lastUserText = '';
          _commitPending = false;
          _commitWaitTimer?.cancel();
          _commitWaitTimer = null;
          _commitHardTimeoutTimer?.cancel();
          _commitHardTimeoutTimer = null;
          _commitFallbackTimer?.cancel();
          _commitFallbackTimer = null;
          _forceCommitRetries = 0;
          _awaitingUserTranscript = false;
          _userTranscriptBuffer.clear();
          unawaited(_sendResponseCreateOnly());
          return;
        }
        // iOS: sometimes transcribes Celion’s own audio right after playback.
        // Detect and drop that so Celion doesn’t respond to herself.
        if (!kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            _looksLikeAssistantEcho(userText)) {
          debugPrint('[RealtimeVoice] drop echo transcript (iOS): $userText');
          _ignoreMicUntil = DateTime.now().add(
            const Duration(milliseconds: 250),
          );
          _rt.send({'type': 'input_audio_buffer.clear'});
          _appendedBytes = 0;
          _commitPending = false;
          _awaitingUserTranscript = false;
          voiceState.value = VoiceState.listening;
          _scheduleResumeListening(delay: const Duration(milliseconds: 120));
          return;
        }
        _lastUserText = userText;
        onFinalUserTranscript?.call(userText);
      }
      _awaitingUserTranscript = false;
      // If the assistant finished first, persist now.
      _persistConversation();
      _maybeSendResponseAfterCommit();
      return;
    }

    if (type == 'input_audio_buffer.speech_started') {
      // Server-side VAD can be triggered by Celion's audio leaking back into
      // the mic (no hardware AEC on most devices). Ignore speech_started while
      // assistant output is active to prevent cancel loops/stutter.
      if (!kIsWeb &&
          !(defaultTargetPlatform == TargetPlatform.iOS &&
              _iosPreferCallLikeRealtime) &&
          (voiceState.value == VoiceState.speaking ||
              _micPausedForPlayback ||
              _iosFallbackPlaybackInProgress ||
              _awaitingUserTranscript ||
              _commitPending ||
              _responseInFlight ||
              _receivedAudioThisResponse)) {
        return;
      }
      if (_withinIgnoreMicWindow()) return;
      // Only barge-in if the assistant response is actually active.
      // Using `_isPlaying` here caused false cancels (`response_cancel_not_active`)
      // from phantom/echo speech_started events.
      if (_responseInFlight) {
        unawaited(_bargeInCancel());
      }
      _hasSpeechDetected = true;
      return;
    }

    if (type == 'input_audio_buffer.speech_stopped') {
      debugPrint('[RealtimeVoice] server detected end of speech');
      // In server_vad mode, the server should commit automatically.
      //
      // Our manual commit fallback can cause duplicate commits/responses on some
      // iOS devices (timing/latency differences). Keep Android snappy, but avoid
      // the fallback on iOS.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        return;
      }
      _commitFallbackTimer?.cancel();
      _commitFallbackTimer = Timer(const Duration(milliseconds: 900), () {
        _commitFallbackTimer = null;
        if (_sawCommittedThisTurn) return;
        if (_responseInFlight) return;
        if (_commitPending) return;
        if (_appendedBytes < _minCommitBytes) return;
        debugPrint('[RealtimeVoice] commit fallback (short utterance)');
        _rt.send({'type': 'input_audio_buffer.commit'});
      });
      return;
    }

    if (type == 'input_audio_buffer.committed') {
      debugPrint('[RealtimeVoice] server committed audio buffer');
      if (_withinIgnoreMicWindow()) {
        debugPrint('[RealtimeVoice] ignore commit: within ignore window (iOS)');
        _rt.send({'type': 'input_audio_buffer.clear'});
        _appendedBytes = 0;
        _commitPending = false;
        _awaitingUserTranscript = false;
        _userTranscriptBuffer.clear();
        return;
      }
      // If the assistant is speaking (or mic is paused), treat commits as
      // feedback/phantom turns and ignore them to prevent Celion replying to herself.
      if (!kIsWeb &&
          !(defaultTargetPlatform == TargetPlatform.iOS &&
              _iosPreferCallLikeRealtime) &&
          (voiceState.value == VoiceState.speaking ||
              _micPausedForPlayback ||
              _iosFallbackPlaybackInProgress)) {
        debugPrint('[RealtimeVoice] ignore commit: speaking/mic-paused');
        _rt.send({'type': 'input_audio_buffer.clear'});
        _appendedBytes = 0;
        _commitPending = false;
        _awaitingUserTranscript = false;
        _userTranscriptBuffer.clear();
        return;
      }
      // Reset transcript for this turn so we never reuse a previous user message
      // if iOS delays transcript delivery.
      _lastUserText = null;
      _userTranscriptBuffer.clear();
      _commitPending = true;
      _sawCommittedThisTurn = true;
      _awaitingUserTranscript = true;
      _forceCommitRetries = 0;
      _commitFallbackTimer?.cancel();
      _commitFallbackTimer = null;

      // Transcripts can arrive later than commit events on both platforms.
      // Wait briefly for transcript, then use a hard timeout.
      final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      final isFirstTurn = _currentTurnIsFirstAfterSessionStart;
      _commitWaitTimer?.cancel();
      _commitWaitTimer = Timer(
        isIos
            ? (isFirstTurn
                  ? const Duration(milliseconds: 360)
                  : const Duration(milliseconds: 160))
            : (isFirstTurn
                  ? const Duration(milliseconds: 360)
                  : const Duration(milliseconds: 260)),
        () {
          _commitWaitTimer = null;
          _maybeSendResponseAfterCommit();
        },
      );
      _commitHardTimeoutTimer?.cancel();
      _commitHardTimeoutTimer = Timer(
        isIos
            ? (isFirstTurn
                  ? const Duration(milliseconds: 1650)
                  : const Duration(milliseconds: 700))
            : (isFirstTurn
                  ? const Duration(milliseconds: 1050)
                  : const Duration(milliseconds: 850)),
        () {
          _commitHardTimeoutTimer = null;
          _maybeSendResponseAfterCommit(force: true);
        },
      );
      _maybeSendResponseAfterCommit();
      return;
    }

    if (type == 'response.done') {
      final aiText = _textBuffer.toString();
      _textBuffer.clear();
      if (aiText.isNotEmpty) {
        _lastAiText = aiText;
        _recentAssistantTextForEcho = aiText;
        _recentAssistantTextAt = DateTime.now();
        onFinalText?.call(aiText);
      }

      // Some devices/models occasionally fail to emit the final
      // conversation.item.input_audio_transcription.completed event.
      // If we received deltas, fall back to whatever we captured so the first
      // short utterance ("can you help?") doesn't disappear from history.
      if ((_lastUserText ?? '').trim().isEmpty) {
        final fallbackUser = _userTranscriptBuffer.toString().trim();
        final fallbackWords = fallbackUser.isEmpty
            ? 0
            : fallbackUser.split(RegExp(r'\s+')).length;
        final fallbackLooksComplete =
            fallbackUser.length >= 4 || fallbackWords >= 1;
        if (fallbackLooksComplete) {
          _lastUserText = fallbackUser;
          onFinalUserTranscript?.call(fallbackUser);
        }
        _userTranscriptBuffer.clear();
        _awaitingUserTranscript = false;
      }

      _responseInFlight = false;
      _commitPending = false;
      _commitWaitTimer?.cancel();
      _commitWaitTimer = null;
      _commitHardTimeoutTimer?.cancel();
      _commitHardTimeoutTimer = null;
      _commitFallbackTimer?.cancel();
      _commitFallbackTimer = null;
      _persistConversation();

      // Use Google TTS Neural2 on all platforms when the callback is set.
      // xAI realtime audio is discarded above; this synthesises the correct voice.
      final shouldUseTtsFallback =
          !kIsWeb && aiText.trim().isNotEmpty && onTtsFallback != null;

      if (shouldUseTtsFallback) {
        _resetTurn();
        debugPrint(
          '[RealtimeVoice] iOS fallback: no realtime audio received; speaking via TTS',
        );
        unawaited(_runTtsFallbackThenResume(aiText));
      } else {
        // iOS: if we received audio deltas but never managed to write any bytes
        // to PlayerStream, force the buffered WAV fallback instead of waiting.
        if (!kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            _receivedAudioThisResponse &&
            _audioBytesWrittenThisResponse == 0) {
          _iosAbortStreamingThisResponse = true;
          unawaited(_playBufferedIosResponseThenResume());
          return;
        }
        // If iOS streaming playback was aborted, the WAV fallback will handle
        // resuming. Don't restart the mic here.
        if (!kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            _iosAbortStreamingThisResponse) {
          unawaited(_playBufferedIosResponseThenResume());
          return;
        }
        if (_receivedAudioThisResponse) {
          // Don't resume listening until buffered audio finishes playing; otherwise
          // iOS can cut the tail of the assistant response.
          _resumeAfterPlayback = true;
          _resetAfterPlayback = true;
          _schedulePlaybackDrainCheck();
        } else {
          _resetTurn();
          _scheduleResumeListening();
        }
      }
      return;
    }

    if (type == 'response.error' || type == 'error') {
      debugPrint('[RealtimeVoice] response error: $data');
      // If the server says there's already an active response, keep our state as in-flight.
      final code = data['error']?['code']?.toString() ?? '';
      // Benign race: we tried to cancel, but the response already ended.
      if (code == 'response_cancel_not_active') {
        return;
      }
      if (code != 'conversation_already_has_active_response') {
        _responseInFlight = false;
      }
      _commitPending = false;
      _commitWaitTimer?.cancel();
      _commitWaitTimer = null;
      _commitFallbackTimer?.cancel();
      _commitFallbackTimer = null;
      voiceState.value = VoiceState.idle;
      return;
    }
  }

  void _enterSpeakingState() {
    _isPlaying = true;
    if (voiceState.value != VoiceState.speaking) {
      voiceState.value = VoiceState.speaking;
    }
  }

  Future<void> _pumpAudioQueue() async {
    if (_audioPumpRunning) return;
    _audioPumpRunning = true;
    try {
      while (_audioQueue.isNotEmpty && _sessionOpen) {
        final chunk = _audioQueue.removeFirst();
        if (chunk.isEmpty) continue;

        // Ensure player is running if iOS reports it stopped.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          await _ensureIosPlaybackRunning(aggressive: true);
          final ok = await _waitForIosPlayerPlaying();
          if (!ok) {
            _iosPlayerNotReadyStreak++;
            // If the low-latency stream player never reaches Playing, writes can
            // starve forever (silent responses). Abort streaming for this turn and
            // use the buffered WAV fallback so Celion is still audible.
            if (_iosPlayerNotReadyStreak >= 10) {
              debugPrint(
                '[RealtimeVoice] iOS player not ready; abort streaming and fallback',
              );
              _iosAbortStreamingThisResponse = true;
              _audioQueue.clear();
              if (_audioDoneReceived) {
                unawaited(_playBufferedIosResponseThenResume());
              }
              return;
            }
            // If the player is still not ready, re-queue and try again shortly.
            _audioQueue.addFirst(chunk);
            await Future.delayed(const Duration(milliseconds: 30));
            continue;
          }
          _iosPlayerNotReadyStreak = 0;
        }

        try {
          _firstAudioWriteAt ??= DateTime.now();
          await _player.writeChunk(chunk);
          _lastAudioWriteAt = DateTime.now();
          _audioBytesWrittenThisResponse += chunk.lengthInBytes;
          await _throttleIosPlaybackWrites();
        } catch (e) {
          debugPrint('[RealtimeVoice] writeChunk failed: $e');
          // One recovery attempt: restart playback and retry once.
          try {
            await _ensureIosPlaybackRunning();
            _firstAudioWriteAt ??= DateTime.now();
            await _player.writeChunk(chunk);
            _lastAudioWriteAt = DateTime.now();
            _audioBytesWrittenThisResponse += chunk.lengthInBytes;
            await _throttleIosPlaybackWrites();
          } catch (e2) {
            debugPrint('[RealtimeVoice] writeChunk retry failed: $e2');
          }
        }
      }
    } finally {
      _audioPumpRunning = false;
      // If the server said audio is done and our queue drained, we can resume.
      if (_audioDoneReceived && _audioQueue.isEmpty) {
        _schedulePlaybackDrainCheck();
      }
    }
  }

  /// iOS: prevent flooding PlayerStream with audio faster than realtime.
  /// Some devices drop queued frames (user hears only the first word) if writes
  /// get too far ahead of the expected playback clock.
  Future<void> _throttleIosPlaybackWrites() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final first = _firstAudioWriteAt;
    final bytes = _audioBytesWrittenThisResponse;
    if (first == null || bytes <= 0) return;

    final bytesPerSecond = _playbackSampleRateHz * 2; // mono PCM16
    if (bytesPerSecond <= 0) return;

    final expectedMs = (bytes * 1000 / bytesPerSecond).round();
    final actualMs = DateTime.now().difference(first).inMilliseconds;
    final aheadMs = expectedMs - actualMs;

    // Keep a small buffer ahead for smooth playback, but avoid large bursts.
    const int maxAheadMs = 500;
    const int targetAheadMs = 300;
    if (aheadMs > maxAheadMs) {
      final waitMs = math.max(0, aheadMs - targetAheadMs);
      await Future.delayed(Duration(milliseconds: waitMs));
    }
  }

  Iterable<Uint8List> _splitPcm16(Uint8List input, int maxBytes) sync* {
    if (input.isEmpty) return;
    var limit = maxBytes;
    if (limit.isOdd) limit -= 1;
    if (limit <= 0) limit = 2;
    final len = input.lengthInBytes;
    if (len <= limit) {
      yield Uint8List.fromList(input);
      return;
    }
    int offset = 0;
    while (offset < len) {
      var end = math.min(offset + limit, len);
      // Ensure even boundary for PCM16.
      if (((end - offset) & 1) == 1) {
        end -= 1;
      }
      if (end <= offset) break;
      yield Uint8List.sublistView(input, offset, end);
      offset = end;
    }
  }

  Future<bool> _waitForIosPlayerPlaying({
    Duration timeout = const Duration(milliseconds: 600),
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return true;
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (_lastPlayerStatus == SoundStreamStatus.Playing) return true;
      await Future.delayed(const Duration(milliseconds: 20));
    }
    return _lastPlayerStatus == SoundStreamStatus.Playing;
  }

  void _schedulePlaybackDrainCheck() {
    _playbackDrainTimer?.cancel();
    _playbackDrainTimer = Timer(const Duration(milliseconds: 250), () {
      _playbackDrainTimer = null;
      // Don't resume until all queued audio has been written.
      if (_audioQueue.isNotEmpty || _audioPumpRunning) {
        _schedulePlaybackDrainCheck();
        return;
      }
      final last = _lastAudioWriteAt ?? _lastAudioDeltaAt;
      if (!_audioDoneReceived) return;
      if (last == null) return;

      // iOS: starting the recorder too early can interrupt playback, even if we
      // finished writing chunks. Estimate the expected audio duration from bytes
      // written and wait until that should have played out.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        // If the player was just stopped/restarted, wait a bit longer to avoid
        // reopening the mic while playback is still unstable (self-transcription).
        final statusAt = _lastPlayerStatusAt;
        if (statusAt != null &&
            DateTime.now().difference(statusAt) <
                const Duration(milliseconds: 350)) {
          _schedulePlaybackDrainCheck();
          return;
        }

        final firstWrite = _firstAudioWriteAt;
        final bytes = _audioBytesWrittenThisResponse;
        if (firstWrite != null && bytes > 0) {
          final bytesPerSecond = _playbackSampleRateHz * 2; // mono PCM16
          final durationMs = (bytes * 1000 / bytesPerSecond).round();
          final expectedEnd = firstWrite.add(
            Duration(milliseconds: durationMs + 300),
          );
          if (DateTime.now().isBefore(expectedEnd)) {
            _schedulePlaybackDrainCheck();
            return;
          }
        } else {
          // Fallback: minimum quiet time after last write.
          final silentFor = DateTime.now().difference(last);
          if (silentFor < const Duration(milliseconds: 350)) {
            _schedulePlaybackDrainCheck();
            return;
          }
        }
      } else {
        // Non-iOS: simple drain heuristic based on silence after last write.
        final silentFor = DateTime.now().difference(last);
        if (silentFor < const Duration(milliseconds: 350)) {
          _schedulePlaybackDrainCheck();
          return;
        }
      }

      _isPlaying = false;
      if (voiceState.value == VoiceState.speaking) {
        voiceState.value = VoiceState.idle;
      }
      _micPausedForPlayback = false;
      if (_resetAfterPlayback) {
        _resetAfterPlayback = false;
        // Late drain callbacks can race with the next user turn and clear it
        // (`speech_started` then `RESET TURN`). If we're already listening or
        // have started capturing speech, keep the active turn intact.
        final turnAlreadyActive =
            voiceState.value == VoiceState.listening ||
            _hasSpeechDetected ||
            _capturedSamples > 0;
        if (!turnAlreadyActive) {
          _resetTurn();
        }
      }

      if (_resumeAfterPlayback) {
        _resumeAfterPlayback = false;
        if (_sessionOpen) {
          // iOS: give the audio session a beat to settle; starting the recorder
          // too quickly can interrupt the tail of playback on some devices.
          final delay = (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
              ? const Duration(milliseconds: 250)
              : Duration.zero;
          Future.delayed(delay, () {
            if (_sessionOpen) {
              unawaited(startTalking());
            }
          });
        }
      }
    });
  }

  Future<void> _playBufferedIosResponseThenResume() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    if (_iosFallbackPlaybackInProgress) return;
    final pcm = _iosPcm24kBuffer.takeBytes();
    _iosPcm24kBuffer.clear();
    if (pcm.isEmpty) return;

    _iosFallbackPlaybackInProgress = true;
    _micPausedForPlayback = true;
    _enterSpeakingState();

    try {
      // Make absolutely sure we stop sending mic audio while Celion is speaking.
      await _pauseMicCaptureForPlayback();
      // Stop the recorder too; some iOS devices buffer captured audio while the
      // listener is detached, then flush it on re-subscribe (Celion hears itself).
      if (!kIsWeb) {
        try {
          await _recorder.stop();
        } catch (_) {}
      }
      _rt.send({'type': 'input_audio_buffer.clear'});
      _appendedBytes = 0;
      _commitPending = false;
      _awaitingUserTranscript = false;
      _userTranscriptBuffer.clear();

      final path = await _writeWavToTempFile(
        pcm16: pcm,
        sampleRateHz: _inputSampleRateHz,
      );
      await _iosFallbackPlayer.stop();
      await _iosFallbackPlayer.setVolume(1.0);
      await _iosFallbackPlayer.play(DeviceFileSource(path));
      await _iosFallbackPlayer.onPlayerComplete.first;
      try {
        await io.File(path).delete();
      } catch (_) {}
    } catch (e) {
      debugPrint('[RealtimeVoice] iOS WAV fallback failed: $e');
    } finally {
      _iosFallbackPlaybackInProgress = false;
      _isPlaying = false;
      if (voiceState.value == VoiceState.speaking) {
        voiceState.value = VoiceState.idle;
      }
      _micPausedForPlayback = false;
      // Clear any residual audio the server might still think is buffered.
      _rt.send({'type': 'input_audio_buffer.clear'});
      _appendedBytes = 0;
      _commitPending = false;
      _awaitingUserTranscript = false;
      _userTranscriptBuffer.clear();
      _ignoreMicUntil = DateTime.now().add(const Duration(milliseconds: 650));
      _resetTurn();
      _scheduleResumeListening(delay: const Duration(milliseconds: 300));
    }
  }

  Future<String> _writeWavToTempFile({
    required Uint8List pcm16,
    required int sampleRateHz,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = io.File(
      '${dir.path}${io.Platform.pathSeparator}'
      'celion_rt_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    final wav = _pcm16ToWav(
      pcm16: pcm16,
      sampleRateHz: sampleRateHz,
      channels: 1,
    );
    await file.writeAsBytes(wav, flush: true);
    return file.path;
  }

  Uint8List _pcm16ToWav({
    required Uint8List pcm16,
    required int sampleRateHz,
    required int channels,
  }) {
    final bytesPerSample = 2;
    final byteRate = sampleRateHz * channels * bytesPerSample;
    final blockAlign = channels * bytesPerSample;
    final dataLen = pcm16.lengthInBytes;
    final riffLen = 36 + dataLen;

    final header = BytesBuilder(copy: false);
    header.add(ascii.encode('RIFF'));
    header.add(_u32le(riffLen));
    header.add(ascii.encode('WAVE'));
    header.add(ascii.encode('fmt '));
    header.add(_u32le(16)); // PCM fmt chunk size
    header.add(_u16le(1)); // PCM format
    header.add(_u16le(channels));
    header.add(_u32le(sampleRateHz));
    header.add(_u32le(byteRate));
    header.add(_u16le(blockAlign));
    header.add(_u16le(16)); // bits per sample
    header.add(ascii.encode('data'));
    header.add(_u32le(dataLen));

    final out = BytesBuilder(copy: false);
    out.add(header.takeBytes());
    out.add(pcm16);
    return out.takeBytes();
  }

  Uint8List _u16le(int v) => Uint8List(2)
    ..[0] = v & 0xff
    ..[1] = (v >> 8) & 0xff;

  Uint8List _u32le(int v) => Uint8List(4)
    ..[0] = v & 0xff
    ..[1] = (v >> 8) & 0xff
    ..[2] = (v >> 16) & 0xff
    ..[3] = (v >> 24) & 0xff;

  Uint8List _applyPcm16Gain(Uint8List input, double gain) {
    if (gain <= 1.0 || input.isEmpty) return input;
    final out = Uint8List(input.lengthInBytes);
    final inData = ByteData.sublistView(input);
    final outData = ByteData.sublistView(out);
    for (int i = 0; i + 1 < input.lengthInBytes; i += 2) {
      final s = inData.getInt16(i, Endian.little);
      final boosted = (s * gain).round().clamp(-32768, 32767);
      outData.setInt16(i, boosted, Endian.little);
    }
    return out;
  }

  /// Upsamples little-endian PCM16 mono audio by 2x (24kHz -> 48kHz).
  /// This is a simple zero-order hold (sample duplication) to keep latency low.
  Uint8List _upsamplePcm16x2(Uint8List input) {
    if (input.isEmpty) return input;
    final len = input.lengthInBytes;
    if (len < 2) return input;
    final out = Uint8List(len * 2);
    int j = 0;
    for (int i = 0; i + 1 < len; i += 2) {
      final b0 = input[i];
      final b1 = input[i + 1];
      out[j++] = b0;
      out[j++] = b1;
      out[j++] = b0;
      out[j++] = b1;
    }
    return out;
  }

  Future<void> _sendResponseCreateOnly() async {
    if (_responseInFlight) return;
    _responseInFlight = true;
    final turn = ++_turnId;

    final userText = (_lastUserText ?? '').trim();
    final shouldAllow = allowUserMessage == null
        ? true
        : allowUserMessage!(userText);

    String? instructions = _sessionInstructions;
    if (userText.isEmpty) {
      // No transcript yet. If local VAD saw speech (or the server committed),
      // proceed anyway — xAI has the committed audio and can respond to it.
      // Only bail if there's truly no speech evidence at all.
      if (!_hasSpeechDetected && !_localSpeechSeen) {
        _responseInFlight = false;
        _scheduleResumeListening(delay: const Duration(milliseconds: 120));
        return;
      }
      // Fall through: let xAI respond to the committed audio without a transcript.
    } else if (_isAmbiguousUserTranscript(userText)) {
      // If transcript is very short/unclear, require a clarification turn
      // instead of inferring intent (e.g., adding "cravings" unprompted).
      instructions =
          '''
${instructions ?? ''}
The user's transcript may be short or unclear: "$userText".
Do not assume extra context, emotions, or symptoms.
Respond naturally and briefly with one clarification question.
Do not quote the user's words verbatim unless they ask you to repeat them.
Do not mention cravings, overwhelm, or relapse unless the user explicitly says so.
'''
              .trim();
    }
    if (!shouldAllow && userText.isNotEmpty) {
      final redirect = guardrailRedirectInstruction?.call(userText);
      if (redirect != null && redirect.trim().isNotEmpty) {
        // Force a redirect response instead of answering the user's utility question.
        instructions = redirect.trim();
      }
    }

    final responsePayload = {
      'modalities': ['audio', 'text'],
      'metadata': {'client_event_id': 'turn-$turn', 'turn': turn.toString()},
      if ((instructions?.isNotEmpty ?? false)) 'instructions': instructions,
    };
    _rt.send({'type': 'response.create', 'response': responsePayload});
    debugPrint('[RealtimeVoice] response.create sent for turn $turn');
  }

  void _maybeSendResponseAfterCommit({bool force = false}) {
    if (!_commitPending) return;
    if (_responseInFlight) return;
    // Only answer when we have evidence of real speech. On iOS, our local RMS
    // check can be flaky; the server transcript is strong evidence too.
    final hasEvidence = _hasSpeechEvidence();
    if (!hasEvidence) {
      // If we were forced (timer), clear and keep listening so the app doesn't
      // get stuck in a committed-but-silent state.
      if (force) {
        debugPrint('[RealtimeVoice] drop commit: no speech evidence (forced)');
        _rt.send({'type': 'input_audio_buffer.clear'});
        _appendedBytes = 0;
        _commitPending = false;
        _awaitingUserTranscript = false;
        voiceState.value = VoiceState.listening;
      }
      return;
    }
    // For guardrails we need the transcript; wait unless forced by timer.
    if (!force) {
      final hasTranscript = (_lastUserText ?? '').trim().isNotEmpty;
      if (!hasTranscript) return;
    }
    if (force && (_lastUserText ?? '').trim().isEmpty) {
      final buffered = _userTranscriptBuffer.toString().trim();
      final hasUsableBufferedTranscript = _hasUsableBufferedTranscript(
        buffered,
      );
      if (!hasUsableBufferedTranscript) {
        // If local VAD confirmed speech, send anyway — xAI has the committed
        // audio and transcription may simply not be available (e.g. no
        // input_audio_transcription model configured). This prevents the session
        // from silently dropping turns when the mic is clearly active.
        if (_localSpeechSeen) {
          debugPrint(
            '[RealtimeVoice] force send: no transcript but local speech seen',
          );
          // Fall through to _sendResponseCreateOnly below.
        } else {
          // Transcript can arrive late on both iOS and Android. Retry briefly
          // before dropping the turn.
          if (_forceCommitRetries < 2) {
            _forceCommitRetries++;
            Future.delayed(const Duration(milliseconds: 260), () {
              _maybeSendResponseAfterCommit(force: true);
            });
            return;
          }
          // No transcript and no local speech evidence — drop this turn.
          _rt.send({'type': 'input_audio_buffer.clear'});
          _appendedBytes = 0;
          _commitPending = false;
          _awaitingUserTranscript = false;
          _userTranscriptBuffer.clear();
          voiceState.value = VoiceState.listening;
          return;
        }
      }
    }
    _commitPending = false;
    _commitWaitTimer?.cancel();
    _commitWaitTimer = null;
    _commitHardTimeoutTimer?.cancel();
    _commitHardTimeoutTimer = null;
    _forceCommitRetries = 0;
    unawaited(_sendResponseCreateOnly());
  }

  bool _hasUsableBufferedTranscript(String buffered) {
    if (buffered.isEmpty) return false;
    final bufferedWords = buffered.split(RegExp(r'\s+')).length;
    return buffered.length >= 2 || bufferedWords >= 1;
  }

  bool _hasSpeechEvidence() {
    if (_localSpeechSeen) return true;
    final existing = (_lastUserText ?? '').trim();
    if (existing.isNotEmpty) return true;
    // If deltas arrived but "completed" is late/missing, this still proves speech.
    final buffered = _userTranscriptBuffer.toString().trim();
    return buffered.isNotEmpty;
  }

  bool _isAmbiguousUserTranscript(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return true;
    final words = trimmed
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    // Be less aggressive; short but meaningful requests should still be handled.
    if (words <= 1) return true;
    if (trimmed.length < 6) return true;
    return false;
  }

  bool _looksLikeNonLatinTranscript(String text) {
    final s = text.trim();
    if (s.isEmpty) return false;
    // Corrupted transcript payloads often include replacement characters or
    // escaped-byte artifacts. Treat these as invalid user text on iOS.
    if (s.contains('\uFFFD') ||
        s.contains(r'\M-') ||
        s.contains(r'\x') ||
        s.contains('Ã') ||
        s.contains('Â')) {
      return true;
    }
    final latin = RegExp(r'[A-Za-z]').allMatches(s).length;
    final nonLatin = RegExp(r'[^\x00-\x7F]').allMatches(s).length;
    if (latin >= 2) return false;
    return nonLatin >= 2;
  }

  void _resetTurn() {
    final turnAlreadyActive =
        voiceState.value == VoiceState.listening ||
        _hasSpeechDetected ||
        _capturedSamples > 0;
    if (turnAlreadyActive) {
      debugPrint('[RealtimeVoice] skip RESET TURN: active user turn');
      return;
    }
    debugPrint('[RealtimeVoice] RESET TURN');
    _capturedSamples = 0;
    _hasSpeechDetected = false;
    voiceState.value = VoiceState.idle;
    _isPlaying = false;
    _appendedBytes = 0;
  }

  void _resetSpeechState() {
    _capturedSamples = 0;
    _hasSpeechDetected = false;
    _userTranscriptBuffer.clear();
    _textBuffer.clear();
    _appendedBytes = 0;
    _responseInFlight = false;
    _receivedAudioThisResponse = false;
    _micPausedForPlayback = false;
    _lastAudioDeltaAt = null;
    _lastAudioWriteAt = null;
    _firstAudioWriteAt = null;
    _audioBytesWrittenThisResponse = 0;
    _audioDoneReceived = false;
    _resumeAfterPlayback = false;
    _resetAfterPlayback = false;
    _playbackDrainTimer?.cancel();
    _playbackDrainTimer = null;
    _audioQueue.clear();
    _iosStartPlaybackBuffer.clear();
    _iosPlaybackPrimedThisResponse = false;
    _iosPlayerNotReadyStreak = 0;
    _commitPending = false;
    _commitWaitTimer?.cancel();
    _commitWaitTimer = null;
    _commitHardTimeoutTimer?.cancel();
    _commitHardTimeoutTimer = null;
    _commitFallbackTimer?.cancel();
    _commitFallbackTimer = null;
    _sawCommittedThisTurn = false;
    _awaitingUserTranscript = false;
    _forceCommitRetries = 0;
    _localSpeechSeen = false;
    _localVadHits = 0;
    _iosNoiseGateOpen = false;
    _iosNoiseGateSilentFrames = 0;
    _turnListeningStartedAt = null;
    // Keep recent assistant text across turn resets to catch late self-echo
    // transcripts that can arrive after persistence clears _lastAiText.
  }

  Map<String, dynamic> _buildSessionPayload() {
    final resolvedVoice = _sessionVoice ?? _defaultVoice;
    debugPrint('[RealtimeVoice] session voice → $resolvedVoice');
    final payload = <String, dynamic>{
      'modalities': ['audio', 'text'],
      'voice': resolvedVoice,
      'input_audio_format': 'pcm16',
      'output_audio_format': 'pcm16',
      'input_audio_transcription': {'language': 'en'},
      'turn_detection': {
        'type': 'server_vad',
        // IMPORTANT: we manually send `response.create` after commit so we can
        // apply per-turn guardrails/instructions. If the server also auto-creates
        // responses, we can get duplicate assistant messages ("random" extra replies).
        'create_response': false,
        // Make short utterances feel snappier.
        'threshold': (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
            ? 0.42
            : 0.20,
        'prefix_padding_ms': 200,
        'silence_duration_ms':
            (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
            ? 240
            : 280,
      },
    };
    if ((_sessionInstructions?.isNotEmpty ?? false)) {
      payload['instructions'] = _sessionInstructions;
    }
    return payload;
  }

  void _persistConversation() {
    if (_lastUserText == null || _lastAiText == null) return;
    onConversationComplete?.call(_lastUserText!, _lastAiText!);
    _lastUserText = null;
    _lastAiText = null;
  }

  void _scheduleResumeListening({
    Duration delay = const Duration(milliseconds: 600),
  }) {
    Future.delayed(delay, () {
      if (!_sessionOpen) return;
      if (_isPlaying) return;

      // iOS recovery: stale flags after playback/echo filtering can leave the
      // mic detached until user toggles mute. Normalize state before retrying.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        if (voiceState.value != VoiceState.speaking && !_responseInFlight) {
          _micPausedForPlayback = false;
        }
      }

      Future<void> retryStart([int attempt = 0]) async {
        if (!_sessionOpen || _isPlaying) return;
        await startTalking();
        if (voiceState.value == VoiceState.listening) return;
        if (attempt >= 3) return;
        await Future.delayed(const Duration(milliseconds: 220));
        await retryStart(attempt + 1);
      }

      unawaited(retryStart());
    });
  }

  Future<void> _runTtsFallbackThenResume(String aiText) async {
    final tts = onTtsFallback;
    if (tts == null) {
      _scheduleResumeListening();
      return;
    }

    // Pause the microphone before TTS plays so Celion's own voice is not
    // picked up by the recorder and sent back to the server as user input.
    // The mic is reopened by _scheduleResumeListening() in the finally block.
    await _pauseMicCaptureForPlayback();

    _isPlaying = true;
    voiceState.value = VoiceState.speaking;
    try {
      await tts(aiText).timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          debugPrint('[RealtimeVoice] TTS fallback timeout — forcing idle');
        },
      );
    } catch (e) {
      debugPrint('[RealtimeVoice] TTS fallback error: $e');
    } finally {
      _isPlaying = false;
      if (voiceState.value == VoiceState.speaking) {
        voiceState.value = VoiceState.idle;
      }
      _scheduleResumeListening(delay: const Duration(milliseconds: 700));
    }
  }

  bool get isHttpFallback => _httpFallback;

  /// Inject a complete voice turn when in HTTP fallback mode.
  /// Fires all conversation callbacks and speaks the AI text via Google TTS.
  Future<void> injectFallbackTurn(String userText, String aiText) async {
    if (!_sessionOpen || !_httpFallback) return;
    _lastUserText = userText.trim();
    _lastAiText = aiText.trim();
    onFinalUserTranscript?.call(_lastUserText!);
    onFinalText?.call(_lastAiText!);
    onConversationComplete?.call(_lastUserText!, _lastAiText!);
    unawaited(_runTtsFallbackThenResume(_lastAiText!));
  }

  String? _normalizeSystemPrompt(String? prompt) {
    final trimmed = prompt?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  bool _isValidVoice(String voice) {
    const allowed = {
      'alloy',
      'ash',
      'coral',
      'echo',
      'fable',
      'nova',
      'onyx',
      'sage',
      'shimmer',
    };
    return allowed.contains(voice.toLowerCase());
  }
}
