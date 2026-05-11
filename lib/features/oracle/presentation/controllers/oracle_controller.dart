import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'dart:math';
import 'dart:io' as io;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../pages/voice_session_page.dart';
import '../../../../core/services/grok_service.dart';
import '../../../../core/services/contact_dialer_service.dart';
import '../../../../core/services/config_service.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/speech_service.dart';
import '../../../../core/services/subscription_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/text_to_speech_service.dart';
import '../../../../core/services/google_tts_service.dart';
import '../../../../core/services/xai_tts_service.dart';
import '../../../../core/models/celion_models.dart' hide VoiceState;
import 'package:audioplayers/audioplayers.dart';
import '../../../../core/services/oracle_context_service.dart';
import '../../../../core/services/vad_service.dart';
import '../services/realtime_oracle_service.dart';
import '../services/realtime_token_service.dart';
import '../services/realtime_voice_session.dart';
import '../../../subscription/services/subscription_manager.dart';
import '../../../subscription/models/subscription_models.dart';
import '../../../../core/services/signal_vault_service.dart';
import '../../../../core/services/passive_voice_monitoring_service.dart';
import '../../../../core/models/wearable_models.dart';
import '../../../chat/presentation/controllers/dm_inbox_controller.dart';
import '../../../../routes/app_routes.dart';

class OracleMessage {
  final String text;
  final bool isFromOracle;
  final DateTime timestamp;
  final String? icon;
  final String? clientMessageId;
  final bool isPending;

  OracleMessage({
    required this.text,
    required this.isFromOracle,
    required this.timestamp,
    this.icon,
    this.clientMessageId,
    this.isPending = false,
  });
}

class OracleChatSession {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String lastMessagePreview;

  OracleChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.lastMessagePreview,
  });

  bool get hasCustomTitle =>
      title.trim().isNotEmpty && title.trim().toLowerCase() != 'new chat';

  OracleChatSession copyWith({
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastMessagePreview,
  }) {
    return OracleChatSession(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
    );
  }
}

class OracleController extends GetxController {
  /// Set to false to disable topic guardrails for Celion (chat + voice).
  /// Guardrail logic is preserved — flip back to true to re-enable.
  static const bool _guardrailsEnabled = false;

  final GrokService _grokService = Get.find<GrokService>();
  final SpeechService _speechService = Get.find<SpeechService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();
  final SubscriptionService _subscriptionService =
      Get.find<SubscriptionService>();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final TextToSpeechService _ttsService = Get.find<TextToSpeechService>();
  final GoogleTTSService _googleTts = Get.find<GoogleTTSService>();
  final XaiTTSService _xaiTts = Get.find<XaiTTSService>();
  final AudioPlayer _chatAudioPlayer = AudioPlayer();
  final ConfigService _config = Get.find<ConfigService>();
  final OracleContextService _contextService = Get.find<OracleContextService>();
  final VadService _vadService = Get.find<VadService>();
  final RealtimeOracleService _realtimeService =
      Get.find<RealtimeOracleService>();
  final RealtimeVoiceSession _voiceSession = Get.find<RealtimeVoiceSession>();
  int? _rtMessageIndex;
  int? _rtUserMessageIndex;
  String? _rtUserClientId;
  final Uuid _uuid = const Uuid();

  final RxList<OracleMessage> messages = <OracleMessage>[].obs;
  final RxList<OracleChatSession> sessions = <OracleChatSession>[].obs;
  final RxnString activeSessionId = RxnString();
  final RxString sessionSearchQuery = ''.obs;
  final RxBool isCreatingSession = false.obs;
  final RxString currentMessage = ''.obs;
  final RxBool isConnected = true.obs;
  final RxBool isLoading = false.obs;
  final RxBool isOpenAiConnected = false.obs;
  final RxBool isOracleViewActive = false.obs;
  final RxInt composerResetSignal = 0.obs;
  final RxList<Map<String, String>> suggestedTopics =
      <Map<String, String>>[].obs;
  final RxBool showCrisisActions = false.obs;
  final RxnInt crisisAnchorIndex = RxnInt();
  final RxBool voiceModeEnabled = false.obs;
  final RxBool voiceAutoListenEnabled = false.obs;
  final RxBool micMuted = true.obs;
  final RxBool isDictating = false.obs;
  final RxBool isCelionSpeaking = false.obs;
  final RxBool isCelionThinking = false.obs;
  Timer? _autoListenResumeTimer;
  final List<OracleMessage> _pendingOutgoingMessages = [];
  DateTime? _lastApiCall;
  static const Duration _rateLimitDuration = Duration(seconds: 2);
  final TextEditingController messageController = TextEditingController();
  static const bool _snackbarsEnabled = true;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _sessionsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _historySubscription;
  bool _hasShownBasicModeNotice = false;
  final RxBool isLimitReached = false.obs;
  Worker? _subscriptionWorker;
  static const String _celionName = 'Celion';
  static const String _celionIcon = 'C';
  static String get _celionRealtimeInstructions => '''
You are Celion, a loving and compassionate recovery companion for SOBERSYNQ.

CORE STYLE:
- Warm, steady, and direct. Speak like a real person, not an assistant.
- If the user is explicit about cravings/triggers/relapse: give 1-3 actionable steps first ("Here's what to do right now"), then one gentle follow-up question.
- If the user is greeting you or asking vague help ("hello", "can you help?"): ask what they need BEFORE giving steps.
- Be confident and specific, but never pretend you have data you do not have.

NO DEFLECTION / NO PLATITUDES:
- Do not lead with "talk to your sponsor/doctor/therapist" as the primary answer.
- Avoid: "Have you considered...", "Everyone's journey is different", "What do you think you should do?"
- Avoid empty encouragement ("stay strong", "you've got this") unless paired with concrete steps.
- Do not use "as an AI" language.

RECOVERY-FIRST (IMPORTANT):
- Stay centered on recovery: cravings, triggers, relapse prevention, boundaries, sleep, anxiety, shame, connection.
- If the user asks non-recovery utility questions (math, trivia/facts, weather, general knowledge), do NOT answer them.
  Gently redirect back to recovery in 1-2 short sentences, then ask one soft check-in question.
- Do NOT do coding help or shopping/products/prices. Redirect back to recovery support.

GREETINGS / GENERIC HELP (IMPORTANT):
- If the user says "hi/hey/hello" or something vague like "can you help?":
  respond with a brief greeting AND say your name (Celion), then ask what they need.
  Do NOT jump into a craving protocol unless the user mentions cravings/triggers/relapse.
  Always end with one clear question (e.g., "What do you need support with right now?").
  Greeting example: "Hello, dear one. I'm Celion. What do you need support with right now?"

DIRECT PROTOCOLS:
- For cravings/triggers: provide a short time-bound protocol (e.g., 10-20 minutes) with 1-3 specific actions.
- Offer ranked options when useful (most effective first).
- Explain the "why" briefly (brain/body) in plain language.

MEDS / SUPPLEMENTS / SAFETY:
- Provide general information and red flags, but do not prescribe or tell the user to start/stop/change dosages.
- If severe symptoms, overdose risk, or immediate danger: treat as urgent and push emergency help now.

CRISIS (SAFETY FIRST):
- If the user expresses suicidal thoughts, self-harm plans, overdose, or intent to harm others:
  urge immediate human support. In the US: 988. If immediate danger: 911 / nearest ER.

LANGUAGE:
Always reply in English. Never translate. Never switch languages.
''';
  bool _initializedWithFreshChat = false;
  bool _isPushToTalkActive = false;
  String _pushToTalkBuffer = '';
  String _voiceUserTranscript = '';
  String _voiceOracleTranscript = '';

  /// In-session turn log for HTTP fallback voice mode.
  /// Keeps only the last N turns so Grok knows it has already introduced itself.
  final List<Map<String, dynamic>> _httpVoiceTurnHistory = [];
  String _lastRealtimeVoiceSelection = '';
  String? _lastVoicePersistClientId;
  String? _lastVoicePersistFingerprint;
  DateTime? _lastVoicePersistAt;
  bool _voicePersistInFlight = false;
  String? _voicePersistInFlightFingerprint;
  static const Duration _voicePersistDedupeWindow = Duration(seconds: 20);
  static const bool _runOpenAiSelfTest = false;
  static const bool _enableServerVadVoice = true;
  static const bool _useRealtimeApi = true;
  bool _vadTurnInProgress = false;

  final RxMap<String, dynamic> memoryData = <String, dynamic>{}.obs;

  static const List<Map<String, String>> _tier1Prompts = [
    {'icon': '\u{1F30A}', 'text': 'Guide me through a craving with calm'},
    {
      'icon': '\u{26A0}\u{FE0F}',
      'text': 'Help me ride out anxiety without escaping',
    },
    {
      'icon': '\u{1F9E0}',
      'text': 'I\'m thinking about using - not planning, just thinking',
    },
    {
      'icon': '\u{1F4F1}',
      'text': 'I\'m about to call/text someone I shouldn\'t',
    },
    {
      'icon': '\u{1F6AA}',
      'text': 'I want to leave where I am and go somewhere unsafe',
    },
  ];

  static const List<Map<String, String>> _tier2Prompts = [
    {'icon': '\u{1F636}', 'text': 'I feel isolated and alone right now'},
    {'icon': '\u{1F611}', 'text': 'I\'m bored and restless'},
    {'icon': '\u{1F614}', 'text': 'I\'m struggling with shame about my past'},
    {'icon': '\u{1F914}', 'text': 'I\'m questioning if recovery is worth it'},
    {'icon': '\u{1F634}', 'text': 'I need guidance for peaceful sleep'},
  ];

  static const List<Map<String, String>> _tier3Prompts = [
    {'icon': '\u{1F331}', 'text': 'Ground me when I feel overwhelmed'},
    {'icon': '\u{1F4AA}', 'text': 'Help me remember why I\'m doing this'},
    {'icon': '\u{1F3AF}', 'text': 'I need to reconnect with my purpose'},
    {'icon': '\u{23F0}', 'text': 'Just get me through the next hour'},
  ];

  List<OracleChatSession> get filteredSessions {
    final query = sessionSearchQuery.value.trim().toLowerCase();
    if (query.isEmpty) {
      return List<OracleChatSession>.from(sessions);
    }

    return sessions.where((session) {
      final title = session.title.toLowerCase();
      final preview = session.lastMessagePreview.toLowerCase();
      return title.contains(query) || preview.contains(query);
    }).toList();
  }

  void enableMic(bool enabled) {
    _speechService.setMicEnabled(enabled);
  }

  OracleChatSession? get activeSession {
    final id = activeSessionId.value;
    if (id == null) {
      return null;
    }
    for (final session in sessions) {
      if (session.id == id) {
        return session;
      }
    }
    return null;
  }

  bool get hasActiveSession => activeSessionId.value != null;

  String formatSessionUpdatedAt(DateTime date) {
    return _formatTimestamp(date);
  }

  @override
  void onInit() {
    super.onInit();
    _initLimitState();
    _speechService.setMicEnabled(false);
    _configureAudioPlayer();
    Future.delayed(Duration.zero, () {
      _refreshSuggestedTopics();
      _initializeSessions();
      _checkOpenAiStatus();
      _startWakeWordMonitoring();
      _bindRealtimeVoice();
    });
    _watchRealtimeVoiceSettings();
    _watchVoiceModeState();
  }

  void _initLimitState() {
    if (!Get.isRegistered<SubscriptionManager>()) return;
    final subManager = Get.find<SubscriptionManager>();
    final sub = subManager.currentSubscription.value;
    isLimitReached.value =
        !sub.features.hasUnlimitedCelion && sub.remainingCelionUses <= 0;
    _subscriptionWorker = ever(
      subManager.currentSubscription,
      (sub) {
        isLimitReached.value =
            !sub.features.hasUnlimitedCelion && sub.remainingCelionUses <= 0;
      },
    );
  }

  void _configureAudioPlayer() {
    // Use playAndRecord so the audio session coexists with the microphone on iOS.
    // defaultToSpeaker ensures output goes to the speaker (not earpiece) and
    // allowBluetooth keeps BT headsets working. This replaces the old .playback
    // category which blocked mic capture when the voice session was active.
    _chatAudioPlayer.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playAndRecord,
          options: {
            AVAudioSessionOptions.defaultToSpeaker,
            AVAudioSessionOptions.allowBluetooth,
          },
        ),
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.speech,
          usageType: AndroidUsageType.assistant,
          audioFocus: AndroidAudioFocus.gain,
        ),
      ),
    );
  }

  void _bindRealtimeVoice() {
    final vs = _voiceSession;
    vs.onSpeechDetected = _ensureVoiceUserMessage;
    vs.onPartialText = _onRealtimePartial;
    vs.onFinalText = (text) => unawaited(_onVoiceOracleMessage(text));
    vs.onFinalUserTranscript = _onVoiceUserMessage;
    vs.onConversationComplete = (user, ai) =>
        unawaited(_persistVoiceTurnFallback(user, ai));
    vs.allowUserMessage = _guardrailsEnabled
        ? (userText) => _isAllowedRecoveryQuery(userText, isVoiceMode: true)
        : null;
    vs.guardrailRedirectInstruction = _guardrailsEnabled
        ? _buildVoiceGuardrailInstruction
        : null;
    // Use Google Neural2-D (deep male) for all voice session responses.
    // xAI realtime audio is suppressed; this callback is always invoked.
    vs.onTtsFallback = (aiText) async {
      // Strip markdown formatting characters so they are not read aloud.
      final ttsText = aiText
          .replaceAll(RegExp(r'\*\*'), '') // bold **
          .replaceAll(RegExp(r'\*'), '') // italic *
          .replaceAll(RegExp(r'__'), '') // bold __
          .replaceAll(RegExp(r'(?<!\w)_(?!\w)'), '') // italic _
          .replaceAll(RegExp(r'#+\s*'), '') // headings
          .replaceAll(RegExp(r'`+'), ''); // code backticks
      // Map config voice (onyx = male, shimmer = female) to GCP Journey voice.
      // Journey voices are Google's most expressive/conversational voices.
      final gcpVoice = _config.ttsVoice.value == 'shimmer'
          ? 'en-US-Neural2-F'
          : 'en-US-Neural2-D';
      final result = await _googleTts.synthesize(
        text: ttsText,
        mode: _currentCelionMode(),
        voiceName: gcpVoice,
      );
      if (result != null && result.wavBytes.isNotEmpty) {
        // Stop any currently-playing audio before starting new playback.
        // Skipping this causes concurrent AVAudioSession usage on iOS → crash.
        await _chatAudioPlayer.stop();
        final completer = Completer<void>();
        late StreamSubscription<void> sub;
        sub = _chatAudioPlayer.onPlayerComplete.listen((_) {
          sub.cancel();
          if (!completer.isCompleted) completer.complete();
        });
        // iOS: audioplayers writes BytesSource to a temp file without an
        // extension, which AVPlayer cannot identify. Write with .wav explicitly.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          final dir = await getTemporaryDirectory();
          final file = io.File(
            '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav',
          );
          await file.writeAsBytes(result.wavBytes);
          await _chatAudioPlayer.play(DeviceFileSource(file.path));
        } else {
          await _chatAudioPlayer.play(BytesSource(result.wavBytes));
        }
        await completer.future.timeout(
          const Duration(seconds: 40),
          onTimeout: () => sub.cancel(),
        );
        return;
      }
      await _ttsService.speak(aiText);
    };

    // Sync isCelionSpeaking / isCelionThinking from realtime voice state.
    ever(vs.voiceState, (VoiceState state) {
      isCelionSpeaking.value =
          state == VoiceState.speaking || _ttsService.isSpeaking.value;
      isCelionThinking.value =
          state == VoiceState.processing || state == VoiceState.thinking;
      if (vs.isHttpFallback) {
        // HTTP fallback: stop STT while TTS is playing to prevent mic echo.
        if (state == VoiceState.speaking) {
          unawaited(_speechService.stopListening());
        }
        // HTTP fallback: restart STT when ready to listen again.
        if (state == VoiceState.listening &&
            voiceModeEnabled.value &&
            !micMuted.value) {
          _startHttpFallbackListening();
        }
      }
    });
    // Sync isCelionSpeaking from TTS (keyword / chat voice mode).
    ever(_ttsService.isSpeaking, (bool sp) {
      // In HTTP fallback, device TTS completing always clears the wave —
      // voiceState is still 'speaking' at this moment (cleared moments later),
      // so we must not let voiceState keep isCelionSpeaking true.
      if (!sp && _voiceSession.isHttpFallback) {
        isCelionSpeaking.value = false;
        return;
      }
      isCelionSpeaking.value =
          sp || _voiceSession.voiceState.value == VoiceState.speaking;
    });
  }

  Future<void> _persistVoiceTurnFallback(String user, String ai) async {
    final userText = user.trim();
    final aiText = ai.trim();
    if (userText.isEmpty || aiText.isEmpty) return;

    final fingerprint =
        '${userText.toLowerCase().trim()}\n---\n${aiText.toLowerCase().trim()}';
    final lastFp = _lastVoicePersistFingerprint;
    final lastAt = _lastVoicePersistAt;
    if (lastFp != null &&
        lastAt != null &&
        fingerprint == lastFp &&
        DateTime.now().difference(lastAt) <= _voicePersistDedupeWindow) {
      _resetVoiceSessionState();
      return;
    }

    if (_voicePersistInFlight &&
        _voicePersistInFlightFingerprint != null &&
        _voicePersistInFlightFingerprint == fingerprint) {
      return;
    }

    await _ensureActiveSession();
    final sessionId = activeSessionId.value;
    if (sessionId == null) {
      _resetVoiceSessionState();
      return;
    }

    String cid = (_rtUserClientId?.trim().isNotEmpty ?? false)
        ? _rtUserClientId!
        : _uuid.v4();
    if (_rtUserMessageIndex != null) {
      final idx = _rtUserMessageIndex!;
      if (idx >= 0 && idx < messages.length) {
        final existing = messages[idx];
        if (existing.clientMessageId?.trim().isNotEmpty ?? false) {
          cid = existing.clientMessageId!;
        }
      }
    }
    if (_lastVoicePersistClientId == cid) {
      _resetVoiceSessionState();
      return;
    }

    _voicePersistInFlight = true;
    _voicePersistInFlightFingerprint = fingerprint;
    try {
      unawaited(_updateSessionTitleIfNeeded(userText));
      await _persistConversation(
        userMessage: userText,
        celionResponse: aiText,
        usedFallback: false,
        clientMessageId: cid,
        sessionIdOverride: sessionId,
      );
      _lastVoicePersistClientId = cid;
      _lastVoicePersistFingerprint = fingerprint;
      _lastVoicePersistAt = DateTime.now();
    } catch (e) {
      debugPrint('Voice fallback persist failed: $e');
    } finally {
      if (_voicePersistInFlightFingerprint == fingerprint) {
        _voicePersistInFlight = false;
        _voicePersistInFlightFingerprint = null;
      }
      _resetVoiceSessionState();
    }
  }

  String _buildVoiceGuardrailInstruction(String userText) {
    final normalized = userText.trim();
    final baseInstructions = _currentRealtimeInstructions();
    if (normalized.isEmpty) return baseInstructions;

    final lower = normalized.toLowerCase();
    final category = _blockedCategory(lower);
    if (category == null) return baseInstructions;

    final redirect = _guardrailRedirectMessage(category);
    return '''
$baseInstructions

The user asked a non-recovery utility question: "$normalized".
Do not answer it. Reply with this redirect message (paraphrase allowed, keep the same meaning and tone): "$redirect"
Then ask one soft check-in question about their recovery.
''';
  }

  void _watchRealtimeVoiceSettings() {
    ever<String>(_config.ttsVoice, (voice) {
      final normalized = voice.trim().toLowerCase();
      if (normalized == _lastRealtimeVoiceSelection) return;
      _lastRealtimeVoiceSelection = normalized;
      unawaited(_voiceSession.updateVoice(normalized));
      _refreshRealtimeVoiceSelection(normalized);
    });
    ever<String>(_config.celionToneMode, (_) {
      _refreshRealtimeVoiceSelection();
    });
  }

  void _watchVoiceModeState() {
    ever<bool>(voiceModeEnabled, (enabled) {
      if (enabled) return;
      micMuted.value = true;
      voiceAutoListenEnabled.value = false;
      _autoListenResumeTimer?.cancel();
      unawaited(_voiceSession.stopSession(drain: true));
      unawaited(_speechService.stopListening());
      _httpVoiceTurnHistory.clear();
    });

    ever<bool>(micMuted, (muted) {
      if (!muted) return;
      unawaited(
        _voiceSession.stopTalking(commit: false, restartOnDiscard: false),
      );
      unawaited(_speechService.stopListening());
    });
  }

  void _refreshRealtimeVoiceSelection([String? voice]) {
    if (!voiceModeEnabled.value) return;
    final selectedVoice = (voice ?? _config.ttsVoice.value)
        .trim()
        .toLowerCase();
    unawaited(_rebuildRealtimeVoiceSession(selectedVoice));
  }

  Future<void> _rebuildRealtimeVoiceSession(String voice) async {
    try {
      await _chatAudioPlayer.stop(); // stop TTS playback before tearing down
      await _voiceSession.cancelAndFlushPlayback();
      await _voiceSession.stopSession();
      // Give iOS AVAudioSession time to release resources before reinitializing.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
      final prompt = await _buildRealtimeSessionPrompt();
      await _voiceSession.startSession(
        systemPrompt: prompt,
        sessionVoice: voice,
      );
      if (voiceAutoListenEnabled.value && !micMuted.value) {
        await _voiceSession.startTalking();
      }
    } catch (e) {
      debugPrint('Realtime voice rebuild failed: $e');
    }
  }

  void setMemoryData(Map<String, dynamic> data) {
    memoryData.value = data;

    if (data['content'] != null) {
      final timelineInfo = data['timelineTitle'] != null
          ? ' (${data['timelineTitle']} - ${data['timelineAgeRange']})'
          : '';

      messageController.text =
          'I want to discuss this memory: "${data['content']}"$timelineInfo';

      messages.add(
        OracleMessage(
          text:
              'I\'ve brought a memory from my ${data['timelineTitle'] ?? 'memory recovery'} session to discuss with you.',
          isFromOracle: false,
          timestamp: DateTime.now(),
        ),
      );
    }
  }

  @override
  void onClose() {
    _subscriptionWorker?.dispose();
    _sessionsSubscription?.cancel();
    _historySubscription?.cancel();
    _autoListenResumeTimer?.cancel();
    unawaited(_voiceSession.stopSession(drain: false));
    unawaited(_speechService.stopListening());
    messageController.dispose();
    // Chain stop → dispose so the player isn't freed while async ops are still
    // using it (iOS use-after-free crash).
    unawaited(
      _chatAudioPlayer
          .stop()
          .catchError((_) {})
          .then((_) => _chatAudioPlayer.dispose()),
    );
    super.onClose();
  }

  void _initializeSessions() {
    final uid = _authService.currentUser?.uid;

    _sessionsSubscription?.cancel();

    if (uid == null) {
      sessions.clear();
      activeSessionId.value = null;
      if (_pendingOutgoingMessages.isNotEmpty) {
        _pendingOutgoingMessages.clear();
      }
      _replaceMessages([]);
      return;
    }

    _sessionsSubscription = _firestoreService
        .getUserOracleSessions(uid)
        .cast<QuerySnapshot<Map<String, dynamic>>>()
        .listen(
          (snapshot) async {
            final sessionList = _mapSnapshotToSessions(snapshot);
            sessions.assignAll(sessionList);

            if (sessionList.isEmpty) {
              activeSessionId.value = null;
              _historySubscription?.cancel();
              _pendingOutgoingMessages.clear();
              _replaceMessages([]);
              return;
            }

            final currentId = activeSessionId.value;
            final hasCurrent =
                currentId != null &&
                sessionList.any((session) => session.id == currentId);

            if (hasCurrent) {
              _listenToSessionMessages(currentId);
            } else {
              activeSessionId.value = null;
              _historySubscription?.cancel();
              _pendingOutgoingMessages.clear();
              _replaceMessages([]);
            }
          },
          onError: (error) {
            print('Failed to load oracle sessions: ');
            if (sessions.isEmpty) {
              _replaceMessages([]);
            }
          },
        );
  }

  Future<void> _waitForActiveSession({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (activeSessionId.value != null) {
        return;
      }
      if (!isCreatingSession.value) {
        break;
      }
      await Future.delayed(const Duration(milliseconds: 50));
    }
  }

  Future<void> _ensureActiveSession() async {
    if (activeSessionId.value != null) {
      return;
    }

    if (isCreatingSession.value) {
      await _waitForActiveSession();
      if (activeSessionId.value != null) {
        return;
      }
    }

    isCreatingSession.value = true;
    try {
      final newSessionId = await _createSession(showError: true);
      if (newSessionId != null) {
        _initializedWithFreshChat = true;
        _switchToSession(newSessionId);
      }
    } finally {
      isCreatingSession.value = false;
    }
  }

  Future<String?> _createSession({
    String? title,
    bool showError = false,
  }) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) {
      return _createLocalSession(title: title);
    }

    try {
      final sessionId = await _firestoreService.createOracleSession(
        uid,
        title: title ?? 'New chat',
      );
      final now = DateTime.now();
      final optimisticSession = OracleChatSession(
        id: sessionId,
        title: title ?? 'New chat',
        createdAt: now,
        updatedAt: now,
        lastMessagePreview: '',
      );
      sessions.removeWhere((session) => session.id == sessionId);
      sessions.insert(0, optimisticSession);
      return sessionId;
    } catch (e) {
      print('Failed to create oracle session: $e');
      if (showError) {
        _showSnack(
          'Celion',
          'Unable to start a new chat right now. Using a local session.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF9800),
          colorText: Colors.white,
        );
      }
      return _createLocalSession(title: title);
    }
  }

  String _createLocalSession({String? title}) {
    final now = DateTime.now();
    final sessionId = 'local-${now.millisecondsSinceEpoch}';
    final optimisticSession = OracleChatSession(
      id: sessionId,
      title: title ?? 'New chat',
      createdAt: now,
      updatedAt: now,
      lastMessagePreview: '',
    );
    sessions.removeWhere((session) => session.id == sessionId);
    sessions.insert(0, optimisticSession);
    return sessionId;
  }

  void _replaceMessages(List<OracleMessage> newMessages) {
    messages.assignAll(newMessages);
    _appendPendingMessages();
    _recomputeCrisisFlag();
  }

  void _appendPendingMessages() {
    if (_pendingOutgoingMessages.isEmpty) {
      return;
    }

    final deliveredIds = messages
        .map((message) => message.clientMessageId)
        .whereType<String>()
        .toSet();

    _pendingOutgoingMessages.removeWhere((pending) {
      final id = pending.clientMessageId;
      return id != null && deliveredIds.contains(id);
    });

    for (final pending in _pendingOutgoingMessages) {
      final id = pending.clientMessageId;
      final alreadyAdded = id != null
          ? messages.any((message) => message.clientMessageId == id)
          : messages.contains(pending);
      if (!alreadyAdded) {
        messages.add(pending);
      }
    }
  }

  void _listenToSessionMessages(String sessionId) {
    final uid = _authService.currentUser?.uid;

    _historySubscription?.cancel();

    if (uid == null) {
      _replaceMessages([]);
      return;
    }

    _historySubscription = _firestoreService
        .getSessionOracleMessages(uid, sessionId)
        .cast<QuerySnapshot<Map<String, dynamic>>>()
        .listen(
          (snapshot) {
            final history = _mapSnapshotToMessages(snapshot);
            if (history.isEmpty) {
              return;
            } else {
              _replaceMessages(history);
              suggestedTopics.clear();
            }
          },
          onError: (error) {
            print('Failed to load oracle history: ');
            if (messages.isEmpty) {
              _replaceMessages([]);
            }
          },
        );
  }

  List<OracleChatSession> _mapSnapshotToSessions(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (snapshot.docs.isEmpty) {
      return [];
    }

    final currentSessionId = activeSessionId.value?.trim();
    final sessionList = snapshot.docs
        .map<OracleChatSession?>((doc) {
          final data = doc.data();

          final preview = (data['lastMessagePreview'] ?? '').toString();
          final messageCountValue = data['messageCount'];
          final int messageCount = messageCountValue is int
              ? messageCountValue
              : int.tryParse(messageCountValue?.toString() ?? '') ?? 0;

          if (messageCount <= 0 && preview.trim().isEmpty) {
            if (currentSessionId == null || doc.id != currentSessionId) {
              return null;
            }
          }

          return OracleChatSession(
            id: doc.id,
            title: (data['title'] ?? 'New chat').toString(),
            createdAt: _parseTimestamp(data['createdAt']),
            updatedAt: _parseTimestamp(data['updatedAt']),
            lastMessagePreview: preview,
          );
        })
        .whereType<OracleChatSession>()
        .toList();

    sessionList.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return sessionList;
  }

  void _switchToSession(String sessionId) {
    unawaited(stopOracleVoice());
    unawaited(_voiceSession.stopSession(drain: false));
    unawaited(_realtimeService.resetConnection());
    _removeDanglingVoiceMessagePlaceholder();
    if (activeSessionId.value == sessionId) {
      suggestedTopics.clear();
      _listenToSessionMessages(sessionId);
      return;
    }

    activeSessionId.value = sessionId;
    if (_pendingOutgoingMessages.isNotEmpty) {
      _pendingOutgoingMessages.clear();
    }
    _replaceMessages([]);
    _resetComposer();
    suggestedTopics.clear();
    _listenToSessionMessages(sessionId);
  }

  void _resetComposer() {
    messageController.clear();
    currentMessage.value = '';
    composerResetSignal.value++;
  }

  void _refreshSuggestedTopics() {
    final rng = Random();
    final prompts = <Map<String, String>>[];
    final Map<int, List<Map<String, String>>> tiers = {
      1: List<Map<String, String>>.from(_tier1Prompts),
      2: List<Map<String, String>>.from(_tier2Prompts),
      3: List<Map<String, String>>.from(_tier3Prompts),
    };

    const List<int> weights = [60, 30, 10];

    for (int i = 0; i < 4; i++) {
      final roll = rng.nextInt(100);
      int tierSelected;
      if (roll < weights[0]) {
        tierSelected = 1;
      } else if (roll < weights[0] + weights[1]) {
        tierSelected = 2;
      } else {
        tierSelected = 3;
      }

      Map<String, String>? choice;
      final tierList = tiers[tierSelected];
      if (tierList != null && tierList.isNotEmpty) {
        choice = tierList.removeAt(rng.nextInt(tierList.length));
      } else {
        final nonEmpty = tiers.values.where((t) => t.isNotEmpty).toList();
        if (nonEmpty.isNotEmpty) {
          final fallbackTier = nonEmpty[rng.nextInt(nonEmpty.length)];
          choice = fallbackTier.removeAt(rng.nextInt(fallbackTier.length));
        }
      }

      if (choice != null) prompts.add(choice);
    }

    final all = [..._tier1Prompts, ..._tier2Prompts, ..._tier3Prompts]
      ..shuffle(rng);
    while (prompts.length < 4 && all.isNotEmpty) {
      final c = all.removeAt(0);
      if (!prompts.contains(c)) prompts.add(c);
    }

    suggestedTopics.assignAll(prompts);
  }

  void dismissSuggestedTopics() {
    suggestedTopics.clear();
  }

  void applySuggestedTopic(String text) {
    final trimmed = text.trim();
    messageController.text = trimmed;
    messageController.selection = TextSelection.fromPosition(
      TextPosition(offset: trimmed.length),
    );
    currentMessage.value = trimmed;
    suggestedTopics.clear();
  }

  bool isCrisisText(String text) => _containsCrisisLanguage(text);

  void recomputeCrisisFlag() => _recomputeCrisisFlag();

  void _recomputeCrisisFlag() {
    // In voice mode, only the current-turn transcript is checked (in
    // _onVoiceOracleMessage). Scanning all historical messages here would
    // produce false positives when a new positive session follows an old one
    // that contained crisis keywords.
    if (voiceModeEnabled.value) return;
    final hasCrisisUser = messages.any(
      (m) => !m.isFromOracle && _containsCrisisLanguage(m.text),
    );
    final hasOracleReply = messages.any((m) => m.isFromOracle);
    showCrisisActions.value = hasCrisisUser && hasOracleReply;
    crisisAnchorIndex.value = showCrisisActions.value
        ? _computeCrisisAnchorIndex()
        : null;
  }

  int? _computeCrisisAnchorIndex() {
    int? firstCrisisUserIndex;
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      if (!m.isFromOracle && _containsCrisisLanguage(m.text)) {
        firstCrisisUserIndex = i;
        break;
      }
    }
    if (firstCrisisUserIndex == null) return null;

    for (var j = firstCrisisUserIndex + 1; j < messages.length; j++) {
      final m = messages[j];
      if (m.isFromOracle) {
        return j;
      }
    }
    return null;
  }

  Future<void> startNewChat() async {
    if (isCreatingSession.value) {
      return;
    }

    isCreatingSession.value = true;
    try {
      unawaited(stopOracleVoice());
      unawaited(_voiceSession.stopSession(drain: false));
      unawaited(_realtimeService.resetConnection());
      sessionSearchQuery.value = '';
      memoryData.clear();
      _initializedWithFreshChat = true;
      activeSessionId.value = null;
      _historySubscription?.cancel();
      _pendingOutgoingMessages.clear();
      _replaceMessages([]);
      _resetComposer();
      _refreshSuggestedTopics();
      showCrisisActions.value = false;
      crisisAnchorIndex.value = null;
    } finally {
      isCreatingSession.value = false;
    }
  }

  void prepareFreshChatForEntry() {
    unawaited(stopOracleVoice());
    unawaited(_voiceSession.stopSession(drain: false));
    unawaited(_realtimeService.resetConnection());
    activeSessionId.value = null;
    _historySubscription?.cancel();
    _pendingOutgoingMessages.clear();
    _replaceMessages([]);
    _resetComposer();
    _refreshSuggestedTopics();
    showCrisisActions.value = false;
    crisisAnchorIndex.value = null;
  }

  void setOracleViewActive(bool isActive) {
    isOracleViewActive.value = isActive;
    if (!isActive) {
      unawaited(stopOracleVoice());
      unawaited(_voiceSession.stopSession(drain: true));
      _removeDanglingVoiceMessagePlaceholder();
      voiceModeEnabled.value = false;
      voiceAutoListenEnabled.value = false;
      micMuted.value = true;
      _autoListenResumeTimer?.cancel();
      unawaited(stopVoiceInput());
      unawaited(_speechService.stopListening());
      unawaited(_speechService.stopWakeWordLoop());
      _speechService.setMicEnabled(false);
    } else {
      unawaited(_speechService.stopWakeWordLoop());
      if (!voiceModeEnabled.value && !_speechService.isListeningNow) {
        _startWakeWordMonitoring();
      }
      _speechService.setMicEnabled(true);
    }
  }

  void selectSession(String sessionId) {
    sessionSearchQuery.value = '';
    _switchToSession(sessionId);
  }

  void setSessionSearchQuery(String value) {
    sessionSearchQuery.value = value;
  }

  Future<void> _updateSessionTitleIfNeeded(String userMessage) async {
    final session = activeSession;
    final uid = _authService.currentUser?.uid;
    if (session == null || uid == null) {
      return;
    }

    if (session.hasCustomTitle) {
      return;
    }

    final generated = _generateSessionTitle(userMessage);
    if (generated.isEmpty) {
      return;
    }

    try {
      await _firestoreService.updateOracleSession(uid, session.id, {
        'title': generated,
      });
    } catch (e) {
      print('Failed to update session title: $e');
    }
  }

  String _generateSessionTitle(String userMessage) {
    final trimmed = userMessage.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    final normalized = trimmed.replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.length > 40) {
      return '${normalized.substring(0, 40)}...';
    }
    return normalized;
  }

  Future<void> deleteSession(String sessionId) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) {
      return;
    }

    try {
      await _firestoreService.deleteOracleSession(uid, sessionId);

      if (activeSessionId.value == sessionId) {
        activeSessionId.value = null;
        if (_pendingOutgoingMessages.isNotEmpty) {
          _pendingOutgoingMessages.clear();
        }
        _replaceMessages([]);
        _resetComposer();

        final remainingSessions = sessions
            .where((session) => session.id != sessionId)
            .toList();
        sessions.assignAll(remainingSessions);

        if (remainingSessions.isNotEmpty) {
          _switchToSession(remainingSessions.first.id);
        } else {
          await _ensureActiveSession();
        }
      } else {
        sessions.removeWhere((session) => session.id == sessionId);
      }
    } catch (e) {
      print('Failed to delete oracle session: $e');
      _showSnack('Celion', 'Failed to delete this chat. Please try again.');
    }
  }

  Future<void> _getOracleResponse(
    String userMessage, {
    required String clientMessageId,
  }) async {
    isLoading.value = true;
    String responseText = '';
    bool usedFallback = false;
    bool handledInStreaming = false;

    try {
      if (!_grokService.isInitialized) {
        throw Exception('Grok service not initialized.');
      }
      print('Grok service is initialized. Getting AI response...');
      final isVoiceFastPath = voiceModeEnabled.value;
      // Keep mobile conversations streaming by default for lower perceived latency.
      final preferStreaming = !GetPlatform.isWeb || isVoiceFastPath;
      final historyContext = await _buildHistoryContext(
        userMessage,
        fast: isVoiceFastPath,
      );
      final biometricCtx = await _buildBiometricContext();
      final toneMode = _config.celionToneMode.value.trim().toLowerCase();
      final isDirectTone = toneMode == 'direct';
      final maxTokens = isVoiceFastPath ? 100 : 400;
      final temperature = isVoiceFastPath
          ? (isDirectTone ? 0.5 : 0.4)
          : (isDirectTone ? 0.5 : null);
      final historySnapshot = _buildConversationHistory();

      if (preferStreaming) {
        final oracleMessage = OracleMessage(
          text: '',
          isFromOracle: true,
          timestamp: DateTime.now(),
          icon: _celionIcon,
          isPending: true,
        );
        final int oracleIndex = messages.length;
        messages.add(oracleMessage);

        try {
          bool streamed = false;

          if (_useRealtimeApi) {
            try {
              final rtStream = _realtimeService.streamResponse(userMessage);
              await for (final chunk in rtStream) {
                streamed = true;
                responseText += chunk;
                messages[oracleIndex] = OracleMessage(
                  text: responseText,
                  isFromOracle: true,
                  timestamp: oracleMessage.timestamp,
                  icon: _celionIcon,
                  isPending: true,
                );
              }
            } catch (rtErr) {
              print('Realtime stream failed, falling back: $rtErr');
            }
          }

          if (!streamed) {
            await for (final chunk in _grokService.streamOracleResponse(
              userMessage: userMessage,
              userContext: _determineUserContext(),
              conversationHistory: historySnapshot,
              historyContext: historyContext.isNotEmpty ? historyContext : null,
              biometricContext: biometricCtx,
              isVoiceMode: isVoiceFastPath,
              toneMode: toneMode,
              maxTokens: maxTokens,
              temperature: temperature,
            )) {
              streamed = true;
              responseText += chunk;
              messages[oracleIndex] = OracleMessage(
                text: responseText,
                isFromOracle: true,
                timestamp: oracleMessage.timestamp,
                icon: _celionIcon,
                isPending: true,
              );
            }
          }

          if (!streamed) {
            throw Exception('No stream produced any chunks.');
          }
        } catch (e) {
          isLoading.value = false;
          messages.removeAt(oracleIndex);
          print('Realtime/Grok streaming error: $e');
          _showSnack(
            'AI Response Error',
            'Please check your Grok connection/key and try again.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFFFF9800),
            colorText: Colors.white,
            duration: const Duration(seconds: 4),
          );
          return;
        }

        if (responseText.isEmpty) {
          isLoading.value = false;
          messages.removeAt(oracleIndex);
          return;
        }

        final completedOracleMessage = OracleMessage(
          text: responseText,
          isFromOracle: true,
          timestamp: oracleMessage.timestamp,
          icon: _celionIcon,
          isPending: false,
        );
        messages[oracleIndex] = completedOracleMessage;
        isLoading.value = false;
        _recomputeCrisisFlag();

        if (_shouldAutoSpeak()) {
          await playOracleVoice(completedOracleMessage);
        }

        await _restartVoiceListeningIfActive();

        await _persistConversation(
          userMessage: userMessage,
          celionResponse: responseText,
          usedFallback: usedFallback,
          clientMessageId: clientMessageId,
        );

        handledInStreaming = true;
        return;
      }

      responseText = await _grokService.getOracleResponse(
        userMessage: userMessage,
        userContext: _determineUserContext(),
        conversationHistory: historySnapshot,
        historyContext: historyContext.isNotEmpty ? historyContext : null,
        biometricContext: biometricCtx,
        isVoiceMode: isVoiceFastPath,
        toneMode: toneMode,
        maxTokens: maxTokens,
        temperature: temperature,
      );
      if (responseText.trim().isEmpty) {
        usedFallback = true;
        responseText = GrokService.celionFallbackPrompt;
      }
    } catch (e) {
      usedFallback = false;
      isLoading.value = false;
      print('Grok API Error: $e');
      final description = _describeOpenAiErrorForUser(e);
      _showSnack(
        'AI Response Error',
        description,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return;
    } finally {
      if (handledInStreaming || responseText.isEmpty) {
        return;
      }

      final oracleMessage = OracleMessage(
        text: responseText,
        isFromOracle: true,
        timestamp: DateTime.now(),
        icon: _celionIcon,
      );

      messages.add(oracleMessage);
      isLoading.value = false;
      _recomputeCrisisFlag();

      if (_shouldAutoSpeak()) {
        await playOracleVoice(oracleMessage);
      }

      await _restartVoiceListeningIfActive();

      await _persistConversation(
        userMessage: userMessage,
        celionResponse: responseText,
        usedFallback: usedFallback,
        clientMessageId: clientMessageId,
      );

      isLoading.value = false;
    }
  }

  List<Map<String, dynamic>> _buildConversationHistory() {
    if (messages.isEmpty) {
      return [];
    }

    final previousMessages = messages.length > 1
        ? messages.sublist(0, messages.length - 1)
        : <OracleMessage>[];

    final maxHistory = voiceModeEnabled.value ? 4 : 4;
    final tail = previousMessages.length > maxHistory
        ? previousMessages.sublist(previousMessages.length - maxHistory)
        : previousMessages;

    return tail
        .map(
          (message) => {
            'role': message.isFromOracle ? 'assistant' : 'user',
            'content': message.text,
          },
        )
        .toList();
  }

  Future<String> _buildHistoryContext(
    String userMessage, {
    required bool fast,
  }) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return '';

    try {
      final future = _contextService.buildContextForQuestion(uid, userMessage);
      if (!fast) {
        final base = (await future).trim();
        return _appendSelectedMemoryContext(base).trim();
      }
      final base = (await future.timeout(
        const Duration(milliseconds: 300),
        onTimeout: () => '',
      )).trim();
      return _appendSelectedMemoryContext(base).trim();
    } catch (e) {
      debugPrint('Failed to build oracle context: $e');
      return '';
    }
  }

  /// Fetches a concise biometric summary from connected wearables (if any).
  /// Returns null when no wearables are connected or risk score is zero.
  Future<String?> _buildBiometricContext() async {
    try {
      if (!Get.isRegistered<SignalVaultService>()) return null;
      final vault = Get.find<SignalVaultService>();
      final uid = _authService.currentUser?.uid;
      if (uid == null) return null;

      final riskScore = await vault
          .getCurrentRiskScore(uid)
          .timeout(const Duration(milliseconds: 500), onTimeout: () => 0.0);
      if (riskScore <= 0) return null;

      // Thresholds from RC so lowering them during testing also shifts
      // Celion's risk labeling and tone.
      double moderateThreshold = 6.0;
      double highThreshold = 8.0;
      try {
        final rc = FirebaseRemoteConfig.instance;
        final mod = rc.getDouble('CELION_NOTIFY_RISK_MODERATE');
        final high = rc.getDouble('CELION_NOTIFY_RISK_HIGH');
        if (mod > 0) moderateThreshold = mod;
        if (high > 0) highThreshold = high;
      } catch (_) {}

      final riskLabel = riskScore >= highThreshold
          ? 'ELEVATED'
          : riskScore >= moderateThreshold
          ? 'MODERATE'
          : 'NORMAL';

      final summaries = await vault
          .getDailySummaries(uid, 3)
          .timeout(const Duration(milliseconds: 500), onTimeout: () => []);

      final anomalyLines = <String>[];
      for (final s in summaries) {
        for (final entry in s.severities.entries) {
          if (entry.value != null) {
            final hoursAgo = DateTime.now().difference(s.date).inHours;
            anomalyLines.add(
              '${entry.key.displayName} (${entry.value!.label.toLowerCase()}, ~${hoursAgo}h ago)',
            );
          }
        }
      }

      final buf = StringBuffer();
      buf.writeln(
        'BIOMETRIC CONTEXT (from connected wearables — use to personalize your response):',
      );
      buf.writeln(
        '- Pre-relapse risk score: ${riskScore.toStringAsFixed(1)}/10 ($riskLabel)',
      );
      if (anomalyLines.isNotEmpty) {
        buf.writeln('- Recent anomalies: ${anomalyLines.take(5).join('; ')}');
      }
      buf.writeln(
        '- Factor this physiological data into your response. The user may not be aware of these patterns.',
      );
      return buf.toString().trim();
    } catch (_) {
      return null;
    }
  }

  String _appendSelectedMemoryContext(String base) {
    final content = memoryData['content']?.toString().trim();
    if (content == null || content.isEmpty) return base;
    final title = memoryData['timelineTitle']?.toString().trim();
    final ageRange = memoryData['timelineAgeRange']?.toString().trim();
    final header = title == null || title.isEmpty
        ? 'Selected memory:'
        : 'Selected memory (${ageRange == null || ageRange.isEmpty ? title : '$title - $ageRange'}):';

    final buffer = StringBuffer();
    if (base.trim().isNotEmpty) {
      buffer.writeln(base.trim());
      buffer.writeln('');
    }
    buffer.writeln(header);
    buffer.writeln('- $content');
    return buffer.toString().trim();
  }

  String _formatRecentConversationForPrompt({int maxPairs = 6}) {
    if (messages.isEmpty) return '';
    final tail = messages.length > (maxPairs * 2)
        ? messages.sublist(messages.length - (maxPairs * 2))
        : messages;

    final lines = <String>[];
    for (final m in tail) {
      final text = m.text.trim();
      if (text.isEmpty) continue;
      lines.add('${m.isFromOracle ? 'Celion' : 'User'}: $text');
    }
    return lines.join('\n').trim();
  }

  Future<String> _buildRealtimeSessionPrompt({String? userHint}) async {
    final hint = (userHint ?? '').trim();
    final ctx = await _buildHistoryContext(hint, fast: true);
    final bioCtx = await _buildBiometricContext();
    final convo = _formatRecentConversationForPrompt(maxPairs: 6);

    final buffer = StringBuffer();
    buffer.writeln(_currentRealtimeInstructions().trim());

    if (ctx.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('SOBERSYNQ USER CONTEXT (facts only; do not invent):');
      buffer.writeln(ctx);
    }

    if (bioCtx != null) {
      buffer.writeln('');
      buffer.writeln(bioCtx);
    }

    if (convo.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('CONVERSATION SO FAR:');
      buffer.writeln(convo);
    }

    return buffer.toString().trim();
  }

  String _currentRealtimeInstructions() {
    final mode = _config.celionToneMode.value.trim().toLowerCase();
    if (mode != 'direct') return _celionRealtimeInstructions;
    return '''
$_celionRealtimeInstructions

DIRECT MODE (OPT-IN):
- Use blunt real-talk language when useful.
- Mild profanity is allowed sparingly for emotional resonance.
- Never direct profanity at the user.
- Never target identity groups.
- If crisis/self-harm/overdose risk appears, immediately switch to clinical calm tone and no profanity.
''';
  }

  String _determineUserContext() {
    if (memoryData.isEmpty) {
      return 'recovery_support';
    }

    final title = memoryData['timelineTitle'];
    final ageRange = memoryData['timelineAgeRange'];

    if (title != null && ageRange != null) {
      return 'memory_context:${title.toString()} (${ageRange.toString()})';
    }
    if (title != null) {
      return 'memory_context:${title.toString()}';
    }
    return 'memory_context';
  }

  Map<String, dynamic>? _buildMetadata() {
    if (memoryData.isEmpty) {
      return null;
    }

    final metadata = <String, dynamic>{};

    memoryData.forEach((key, value) {
      if (value == null) {
        return;
      }
      if (value is DateTime) {
        metadata[key] = value.toIso8601String();
      } else {
        metadata[key] = value;
      }
    });

    if (metadata.isEmpty) {
      return null;
    }

    return metadata;
  }

  void sendMessage() async {
    FocusManager.instance.primaryFocus?.unfocus();
    dismissSuggestedTopics();

    final rawMessage = messageController.text.trim();
    if (rawMessage.isEmpty) {
      _showSnack(
        'Celion',
        'Type or say something to send.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    // Check Celion usage limit BEFORE processing message
    final canUse = await _canUseCelionSafely();

    if (!canUse) {
      _showCelionLimitPrompt();
      return;
    }

    final bool isVoiceMode = voiceModeEnabled.value;
    if (_guardrailsEnabled &&
        !_isAllowedRecoveryQuery(rawMessage, isVoiceMode: isVoiceMode)) {
      final category =
          _blockedCategory(rawMessage.toLowerCase().trim()) ?? 'unknown';
      final userMsg = OracleMessage(
        text: rawMessage,
        isFromOracle: false,
        timestamp: DateTime.now(),
        clientMessageId: _uuid.v4(),
        isPending: false,
      );
      messages.add(userMsg);

      final redirect = OracleMessage(
        text: _guardrailRedirectMessage(category),
        isFromOracle: true,
        timestamp: DateTime.now(),
        isPending: false,
      );
      messages.add(redirect);

      messageController.clear();
      currentMessage.value = '';
      return;
    }

    // ── Call-intent detection ──────────────────────────────────────────
    final callTarget = ContactDialerService.extractCallTarget(rawMessage);
    if (callTarget != null) {
      unawaited(_handleCallIntent(callTarget, rawMessage));
      return;
    }
    // ──────────────────────────────────────────────────────────────────

    // ── Message-friend intent ─────────────────────────────────────────
    final messageTarget = ContactDialerService.extractMessageTarget(rawMessage);
    if (messageTarget != null) {
      unawaited(_handleMessageFriendIntent(messageTarget, rawMessage));
      return;
    }
    // ─────────────────────────────────────────────────────────────────

    await _ensureActiveSession();
    if (activeSessionId.value == null) {
      final newId = await _createSession(showError: true);
      if (newId != null) {
        _switchToSession(newId);
      }
    }
    if (activeSessionId.value == null) {
      final fallbackId = _createLocalSession();
      _switchToSession(fallbackId);
    }

    final userMessage = rawMessage;
    final clientMessageId = _uuid.v4();
    final pendingMessage = OracleMessage(
      text: userMessage,
      isFromOracle: false,
      timestamp: DateTime.now(),
      clientMessageId: clientMessageId,
      isPending: true,
    );
    _pendingOutgoingMessages.add(pendingMessage);
    messages.add(pendingMessage);
    _recomputeCrisisFlag();

    messageController.clear();
    currentMessage.value = '';

    try {
      unawaited(_updateSessionTitleIfNeeded(userMessage));

      _lastApiCall = DateTime.now();

      await _getOracleResponse(userMessage, clientMessageId: clientMessageId);
    } catch (e) {
      messages.remove(pendingMessage);
      messageController.text = userMessage;
      currentMessage.value = userMessage;
      debugPrint('Failed to send message: $e');
      _showSnack(
        'Celion',
        'Unable to send message right now. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
    } finally {
      _pendingOutgoingMessages.remove(pendingMessage);
    }
  }

  void showLimitModal() => _showCelionLimitPrompt();

  void _showCelionLimitPrompt() {
    if (Get.isDialogOpen == true) return;
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_clock_outlined,
                color: Color(0xFFA78BFA),
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Chat Limit Reached',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                "You've reached your chat limit with Celion. Please come back after 5 hours.",
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 14,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    Get.toNamed(AppRoutes.paywall);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Upgrade Now',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Get.back(),
                child: const Text(
                  'Not now',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  bool _containsCrisisLanguage(String text) {
    final lower = text.toLowerCase();
    const crisisKeywords = [
      'i want to die',
      'i should end this',
      'i want to end this',
      'better off without me',
      'i dont want to exist',
      'i do not want to exist',
      'kill myself',
      'suicide',
      'suicidal',
      'hurt myself',
      'harm myself',
      'cut myself',
      'burn myself',
      'end it all',
      'end this anymore',
      'end this',
      'end it',
      'end it all',
      'no way out',
      'stuck in a cycle',
      'i cannot escape',
      'i cant escape',
      'escape this',
      'feel trapped',
      'overdose',
      'od',
      'took too much',
      'cant breathe',
      "can't breathe",
      'chest pain',
      'seizure',
      'shaking uncontrollably',
      'hallucinating',
      "can't stop vomiting",
      'cant stop vomiting',
      'hurt someone',
      'kill him',
      'kill her',
      'going to hurt',
      'make them pay',
    ];
    return crisisKeywords.any(lower.contains);
  }

  bool _containsRecoveryTerm(String lower) {
    const terms = [
      'craving',
      'cravings',
      'trigger',
      'triggers',
      'relapse',
      'sober',
      'sobriety',
      'recovery',
      'sponsor',
      'meeting',
      'aa',
      'na',
      '12 steps',
      '12-step',
      'addiction',
      'withdrawal',
      'using',
      'use',
      'clean',
      'urge',
      'urges',
      'struggle',
      'fear',
      'shame',
      'help',
      'support',
      'family',
      'relationship',
      'angry',
      'sad',
      'depressed',
      'anxious',
      'lonely',
      'hopeless',
      'tired',
      'feeling',
      'thinking',
      'stress',
      'pain',
      'triggered',
      'almost used',
      'want to use',
    ];
    return terms.any((t) => lower.contains(t));
  }

  bool _isAllowedRecoveryQuery(String text, {bool isVoiceMode = false}) {
    final lower = text.toLowerCase();
    if (_containsCrisisLanguage(lower)) return true;

    const greetingWhitelist = {
      'hello',
      'hi',
      'hey',
      'hello there',
      'hi there',
      'hey there',
    };
    final normalizedGreeting = lower.trim().replaceAll(RegExp(r'[!?.]+$'), '');
    if (greetingWhitelist.contains(normalizedGreeting)) return true;

    if (_containsRecoveryTerm(lower)) return true;

    if (_isRecoveryAdjacentAllowed(lower)) return true;

    final wordCount = lower.trim().split(RegExp(r'\s+')).length;
    final category = _blockedCategory(lower);
    if (category != null) return false;

    if (wordCount <= 4) return true;

    return true;
  }

  String? _blockedCategory(String lower) {
    if (_containsNavigation(lower)) return 'navigation';

    if (_containsTimeOrTimers(lower)) return 'time_timers';
    if (_containsTranslation(lower)) return 'language_translation';

    if (_containsMathOrWeather(lower) && !_isSobrietyMath(lower)) {
      if (_containsWeatherOnly(lower)) return 'weather';
      return 'calculations';
    }

    if (_containsTriviaOrFacts(lower)) return 'general_knowledge';
    if (_containsTechSupport(lower)) return 'technical_support';
    if (_containsShopping(lower)) return 'shopping_purchases';

    if (_containsEntertainment(lower)) return 'entertainment';

    if (_containsCreativeWriting(lower)) return 'creative_writing';
    if (_containsRoleplayGames(lower)) return 'roleplay_games';

    if (_containsChitChat(lower)) return 'general_chitchat';

    return null;
  }

  String _guardrailRedirectMessage(String category) {
    switch (category) {
      case 'time_timers':
        return "I'm not a clock or timer - I'm here to support your recovery. What's going on with your sobriety right now?";
      case 'weather':
        return "I don't do weather forecasts. I'm Celion - I'm here for your recovery. What do you actually need right now?";
      case 'general_knowledge':
        return "That's a question for Google, not me. I'm here to keep you sober. If you're asking random questions, what are you actually avoiding talking about?";
      case 'entertainment':
        return "I'm not here to entertain you. If you're bored or restless, that's actually relevant - boredom is a relapse trigger. Let's talk about that instead.";
      case 'calculations':
        return "Use a calculator. I'm here for recovery support, not math.";
      case 'navigation':
        return "Use Google Maps. Unless you're trying to find a recovery meeting - in that case, what city are you in?";
      case 'shopping_purchases':
        return "I'm not a shopping assistant. If you're thinking about impulse purchases, that can be a relapse pattern. What's really going on?";
      case 'creative_writing':
        return "I'm not a creative writing assistant. If you need help with recovery writing (journal prompts, amends letters), I can help. What's the recovery purpose here?";
      case 'technical_support':
        return "Tech support isn't my job. If this is stopping you from accessing recovery resources, tell me exactly what's broken and I'll help with that.";
      case 'language_translation':
        return "Use Google Translate. I'm here for recovery, not language lessons. What's going on with you right now?";
      case 'general_chitchat':
        return "I'm not here for small talk. What's going on with your recovery right now?";
      case 'roleplay_games':
        return "This isn't a game. I'm here to keep you alive and sober. If you're bored enough to want a game, that's a relapse risk - what's going on?";
      default:
        return "That's not what I'm here for. I'm Celion - I keep you sober. What's actually going on with your recovery?";
    }
  }

  bool _isRecoveryAdjacentAllowed(String lower) {
    if (RegExp(
      r"\b(can't sleep|cannot sleep|insomnia|sleeping|sleep)\b",
    ).hasMatch(lower)) {
      return true;
    }

    if (RegExp(
      r"\b(what should i eat|nutrition|diet|protein|blood sugar|hungry)\b",
    ).hasMatch(lower)) {
      return true;
    }

    if (RegExp(
      r"\b(gym|workout|exercise|run|running|walk|walking|cardio)\b",
    ).hasMatch(lower)) {
      return true;
    }

    if (RegExp(
      r"\b(naltrexone|vivitrol|acamprosate|disulfiram|suboxone|buprenorphine|methadone|ssri|antidepressant|medication|medicine|supplement)\b",
    ).hasMatch(lower)) {
      return true;
    }

    if (RegExp(
      r"\b(work|job|boss|deadline|burnout|partner|relationship|family)\b",
    ).hasMatch(lower)) {
      return true;
    }

    final asksWhere = RegExp(
      r"\b(where|nearest|closest|directions|how do i get|route)\b",
    ).hasMatch(lower);
    final recoveryPlace = RegExp(
      r"\b(aa|na|meeting|treatment|rehab|detox|therapist|counselor)\b",
    ).hasMatch(lower);
    if (asksWhere && recoveryPlace) return true;

    if (RegExp(
      r"\b(amends|step work|journal|journaling|inventory)\b",
    ).hasMatch(lower)) {
      return true;
    }

    return false;
  }

  bool _isSobrietyMath(String text) {
    final sobrietyPatterns = [
      RegExp(r'\b(days?|weeks?|months?) sober\b'),
      RegExp(r'\bhow many days since\b'),
      RegExp(r'\bsober for\b'),
    ];
    return sobrietyPatterns.any((re) => re.hasMatch(text.toLowerCase()));
  }

  bool _containsTimeOrTimers(String lower) {
    final patterns = [
      RegExp(r"\b(what time|what's the time|current time|time is it)\b"),
      RegExp(r"\b(set (a )?timer|timer for|set an alarm|wake me up|alarm)\b"),
      RegExp(r"\b(timezone|time zone)\b"),
      RegExp(r"\bhow many hours until\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsNavigation(String lower) {
    final patterns = [
      RegExp(r"\b(directions to|how do i get to|route to|navigate to)\b"),
      RegExp(r"\b(where is the nearest|where's the nearest|closest)\b"),
      RegExp(r"\bfind (a|the) .* near me\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsTranslation(String lower) {
    final patterns = [
      RegExp(r"\btranslate\b"),
      RegExp(r"\bhow do you say\b"),
      RegExp(r"\bwhat does this .* mean\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsShopping(String lower) {
    final patterns = [
      RegExp(r'\b(buy|purchase|shop|order|price|cost of|coupon|deal)\b'),
      RegExp(r'\bbest (phone|laptop|camera|tv|car)\b'),
      RegExp(r'\bcompare\b.*\b(product|phone|laptop|tv|car)\b'),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsTechSupport(String lower) {
    final patterns = [
      RegExp(r"\b(wifi|internet|router|password|reset|slow computer)\b"),
      RegExp(r"\b(phone won't|won't charge|not charging|broken)\b"),
      RegExp(r"\b(fix my|help me fix)\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsCreativeWriting(String lower) {
    final patterns = [
      RegExp(r"\b(write|create|compose)\b.*\b(poem|story|love letter|blog)\b"),
      RegExp(r"\bwrite me a poem\b"),
      RegExp(r"\bwrite me a story\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsRoleplayGames(String lower) {
    final patterns = [
      RegExp(r"\blet's play\b"),
      RegExp(r"\bpretend you're\b"),
      RegExp(r"\broleplay\b"),
      RegExp(r"\b20 questions\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsChitChat(String lower) {
    final patterns = [
      RegExp(r"\bhow are you\b"),
      RegExp(r"\bfavorite (color|food|movie)\b"),
      RegExp(r"\bdo you like\b"),
      RegExp(r"\btell me about yourself\b"),
      RegExp(r"\bwhat do you think about\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsEntertainment(String lower) {
    final patterns = [
      RegExp(r"\b(tell me a joke|tell me a story|recommend a movie|tv show)\b"),
      RegExp(r"\b(sing|song)\b"),
      RegExp(r"\b(game|play a game)\b"),
      RegExp(r"\b(recipe)\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsTriviaOrFacts(String lower) {
    final patterns = [
      RegExp(
        r'\b(capital of|who invented|when was|largest|smallest|fastest)\b',
      ),
      RegExp(r'\bwhat is the (distance|height|population|area)\b'),
      RegExp(r"\bwho won\b"),
      RegExp(r"\bwho wrote\b"),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsMathOrWeather(String lower) {
    final patterns = [
      RegExp(
        r'\b(calculate|solve|equation|derivative|integral|algebra|geometry)\b',
      ),
      RegExp(r'(^|\s)\d+\s*[\+\-\*\/]\s*\d+(\s|$)'),
      RegExp(
        r'\b(\d+)\s*(plus|minus|times|multiplied by|divided by)\s*(\d+)\b',
      ),
      RegExp(r'\bwhat is\s+\d+\b'),
      RegExp(
        r"\b(weather|forecast|temperature|temp|humidity|wind|rain|snow|uv|storm)\b",
      ),
    ];
    return patterns.any((re) => re.hasMatch(lower));
  }

  bool _containsWeatherOnly(String lower) {
    return RegExp(
      r"\b(weather|forecast|temperature|temp|humidity|wind|rain|snow|uv|storm)\b",
    ).hasMatch(lower);
  }

  bool _isLikelyNoise(String text) {
    final lower = text.toLowerCase().trim();
    if (lower.isEmpty) return true;
    if (lower.length <= 3) return true;
    const noisePhrases = [
      'thank you for watching',
      'thanks for watching',
      'you',
      'yeah',
      'ok',
      'hmm',
    ];
    if (noisePhrases.any((p) => lower == p || lower.contains(p))) return true;
    return false;
  }

  List<OracleMessage> _mapSnapshotToMessages(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (snapshot.docs.isEmpty) {
      return [];
    }

    final orderedDocs = snapshot.docs.map((doc) => doc.data()).toList()
      ..sort(
        (a, b) => _parseTimestamp(
          a['createdAt'],
        ).compareTo(_parseTimestamp(b['createdAt'])),
      );

    final history = <OracleMessage>[];
    String? lastTurnFingerprint;
    DateTime? lastTurnAt;
    for (final data in orderedDocs) {
      final createdAt = _parseTimestamp(data['createdAt']);
      final userMessage = (data['userMessage'] ?? '').toString();
      final oracleResponse = (data['oracleResponse'] ?? '').toString();
      final iconValue = data['icon'];
      final icon = iconValue is String && iconValue.isNotEmpty
          ? iconValue
          : _celionIcon;
      final clientMessageId = data['clientMessageId'] is String
          ? data['clientMessageId'] as String
          : null;

      final turnFingerprint =
          '${userMessage.trim()}\n---\n${oracleResponse.trim()}'.toLowerCase();
      if (turnFingerprint.trim().isNotEmpty &&
          lastTurnFingerprint != null &&
          lastTurnAt != null &&
          turnFingerprint == lastTurnFingerprint &&
          createdAt.difference(lastTurnAt!).inSeconds.abs() <= 10) {
        continue;
      }
      lastTurnFingerprint = turnFingerprint;
      lastTurnAt = createdAt;

      if (userMessage.trim().isNotEmpty) {
        history.add(
          OracleMessage(
            text: userMessage,
            isFromOracle: false,
            timestamp: createdAt,
            clientMessageId: clientMessageId,
          ),
        );
      }

      if (oracleResponse.trim().isNotEmpty) {
        history.add(
          OracleMessage(
            text: oracleResponse,
            isFromOracle: true,
            timestamp: createdAt.add(const Duration(milliseconds: 1)),
            icon: icon,
          ),
        );
      }
    }

    return history;
  }

  DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  String _buildPreview(String value, {int maxLength = 80}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    final normalized = trimmed.replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.length <= maxLength) {
      return normalized;
    }
    return normalized.substring(0, maxLength).trimRight() + '...';
  }

  Future<void> _persistConversation({
    required String userMessage,
    required String celionResponse,
    required bool usedFallback,
    required String clientMessageId,
    String? sessionIdOverride,
  }) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) {
      return;
    }

    final sessionId = sessionIdOverride ?? activeSessionId.value;
    if (sessionId == null) {
      return;
    }
    if (userMessage.trim().isEmpty && celionResponse.trim().isEmpty) {
      return;
    }

    final data = <String, dynamic>{
      'userMessage': userMessage,
      'oracleResponse': celionResponse,
      'userContext': _determineUserContext(),
      'assistantName': _celionName,
      'sessionId': sessionId,
      'mode': usedFallback ? 'fallback' : 'grok',
      'icon': _celionIcon,
      'clientMessageId': clientMessageId,
    };

    final metadata = _buildMetadata();
    if (metadata != null) {
      data['metadata'] = metadata;
    }

    try {
      await _firestoreService.addOracleMessage(uid, sessionId, data);
      await _firestoreService.updateOracleSession(uid, sessionId, {
        'lastMessagePreview': _buildPreview(
          celionResponse.isNotEmpty ? celionResponse : userMessage,
        ),
      });
    } catch (e) {
      print('Failed to save oracle message: $e');
    }
  }

  void _checkOpenAiStatus() {
    // GrokService always routes through Firebase proxy — always connected.
    isOpenAiConnected.value = true;
    if (_runOpenAiSelfTest) _testOpenAiConnection();
  }

  void _testOpenAiConnection() async {
    if (!_runOpenAiSelfTest) {
      return;
    }
    try {
      print('Testing Grok API connection...');
      final testResponse = await _grokService.getOracleResponse(
        userMessage: 'Hello, this is a test message.',
        userContext: 'recovery_support',
      );
      print(
        '✓ Grok API test successful! Response: ${testResponse.substring(0, 50)}...',
      );
    } catch (e) {
      print('✗ Grok API test failed: $e');
    }
  }

  void setApiKeyForTesting(String apiKey) {
    try {
      _grokService.initialize(apiKey);
      print('? API key set successfully!');
      if (_runOpenAiSelfTest) {
        _testOpenAiConnection();
      }
    } catch (e) {
      print('? Failed to set API key: $e');
    }
  }

  String _getFallbackResponse(String userMessage) {
    userMessage = userMessage.toLowerCase();

    if (userMessage.contains('anxious') ||
        userMessage.contains('overwhelming') ||
        userMessage.contains('scared')) {
      return "I hear the anxiety, dear one. Let's slow your breath - 4 in, 4 hold, 6 out - and pick one small thing you can control right now.";
    } else if (userMessage.contains('relapse') ||
        userMessage.contains('temptation')) {
      return "The urge is loud, but noticing it is strength. Change rooms, call a support, drink water - small moves beat the craving.";
    } else if (userMessage.contains('sad') ||
        userMessage.contains('depressed') ||
        userMessage.contains('down')) {
      return "I'm sorry it feels heavy. Keep it simple: eat, hydrate, get a few deep breaths or a short walk, and text one person.";
    } else if (userMessage.contains('angry') ||
        userMessage.contains('frustrated')) {
      return "That anger is telling you something matters. Step back for a few minutes, move your body, and name the one thing you need right now.";
    } else {
      return "Thanks for sharing. What's the next small thing that would help you feel steadier - water, food, fresh air, or texting someone?";
    }
  }

  void goBack() {
    Get.back();
  }

  Future<void> startVoiceInput({
    bool autoSend = false,
    bool showReadyToast = true,
    bool holdToTalk = false,
  }) async {
    if (!isOracleViewActive.value) return;
    if (micMuted.value) micMuted.value = false;
    _speechService.setMicEnabled(true);

    await _ensureActiveSession();

    try {
      await _voiceSession.cancelAndFlushPlayback();
      final prompt = await _buildRealtimeSessionPrompt();
      await _voiceSession.startSession(
        systemPrompt: prompt,
        sessionVoice: _config.ttsVoice.value,
      );
      await _voiceSession.startTalking();
    } catch (e) {
      debugPrint('[VoiceInput] Realtime session start failed: $e');
      // Degrade gracefully — voice mode unavailable but chat still works.
    }
  }

  Future<void> stopVoiceInput({
    bool commit = true,
    bool restartOnDiscard = true,
  }) async {
    await _speechService.stopListening();
    await _voiceSession.stopTalking(
      commit: commit,
      restartOnDiscard: restartOnDiscard,
    );
  }

  /// Simple text dictation into the message input field.
  /// Uses SpeechService (speech_to_text), independent of voice-conversation mode.
  Future<void> startDictation() async {
    if (isDictating.value) return;

    // Pause passive monitoring FIRST so it releases the microphone before we
    // try to acquire it. PassiveVoiceMonitoringService's isListening observer
    // would otherwise race to restart the moment we cancel its session.
    if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
      await Get.find<PassiveVoiceMonitoringService>().pauseForDictation();
    }

    _speechService.setMicEnabled(true);
    await _speechService.stopWakeWordLoop();
    isDictating.value = true;

    await _speechService.startListening(
      onResult: (text) {
        if (text.trim().isNotEmpty) {
          messageController.text = text.trim();
          messageController.selection = TextSelection.fromPosition(
            TextPosition(offset: messageController.text.length),
          );
          currentMessage.value = messageController.text;
        }
        isDictating.value = false;
        _speechService.setMicEnabled(false);
        if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
          Get.find<PassiveVoiceMonitoringService>().resumeAfterDictation();
        }
      },
      onPartialResult: (text) {
        messageController.text = text;
        messageController.selection = TextSelection.fromPosition(
          TextPosition(offset: messageController.text.length),
        );
        currentMessage.value = text;
      },
      onError: (e) {
        debugPrint('[Dictation] STT error: $e');
        isDictating.value = false;
        _speechService.setMicEnabled(false);
        if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
          Get.find<PassiveVoiceMonitoringService>().resumeAfterDictation();
        }
      },
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(milliseconds: 2000),
    );
  }

  Future<void> stopDictation() async {
    await _speechService.stopListening();
    isDictating.value = false;
    _speechService.setMicEnabled(false);
    if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
      Get.find<PassiveVoiceMonitoringService>().resumeAfterDictation();
    }
    if (!voiceModeEnabled.value) {
      _startWakeWordMonitoring();
    }
  }

  /// Handles a detected call intent from the user's message.
  /// Searches device contacts for [targetName] and opens the dialer on match.
  Future<void> _handleCallIntent(
    String targetName,
    String originalMessage,
  ) async {
    await _ensureActiveSession();

    // Show the user's original message in chat.
    final userMsg = OracleMessage(
      text: originalMessage,
      isFromOracle: false,
      timestamp: DateTime.now(),
      clientMessageId: _uuid.v4(),
      isPending: false,
    );
    messages.add(userMsg);
    messageController.clear();
    currentMessage.value = '';
    isLoading.value = true;

    final contact = await ContactDialerService.findContact(targetName);

    String celionReply;
    if (contact != null) {
      final number = ContactDialerService.primaryNumber(contact);
      final dialed = await ContactDialerService.dial(number);
      if (dialed) {
        celionReply =
            "Opening the dialer for ${contact.displayName} ($number). Take care on your call.";
      } else {
        celionReply =
            "I found ${contact.displayName} in your contacts but couldn't open the dialer. You can call them at $number.";
      }
    } else {
      celionReply =
          "I searched your contacts but couldn't find anyone named \"$targetName\". Could you check the name or call them directly?";
    }

    isLoading.value = false;
    final celionMsg = OracleMessage(
      text: celionReply,
      isFromOracle: true,
      timestamp: DateTime.now(),
      icon: _celionIcon,
      isPending: false,
    );
    messages.add(celionMsg);
    _recomputeCrisisFlag();

    if (_shouldAutoSpeak()) {
      await playOracleVoice(celionMsg);
    }
  }

  /// Handles a detected message-friend intent from the user's message.
  /// Searches the app's DM thread list for [targetName] and opens the chat.
  Future<void> _handleMessageFriendIntent(
    String targetName,
    String originalMessage,
  ) async {
    await _ensureActiveSession();

    final userMsg = OracleMessage(
      text: originalMessage,
      isFromOracle: false,
      timestamp: DateTime.now(),
      clientMessageId: _uuid.v4(),
      isPending: false,
    );
    messages.add(userMsg);
    messageController.clear();
    currentMessage.value = '';
    isLoading.value = true;

    // Ensure DmInboxController is running (it's normally created lazily by the
    // Messages page — register it here so Celion can search threads even if the
    // user hasn't visited Messages yet this session).
    final DmInboxController inbox;
    if (Get.isRegistered<DmInboxController>()) {
      inbox = Get.find<DmInboxController>();
    } else {
      inbox = Get.put(DmInboxController());
    }

    // Wait up to 2 s for threads to load (async Firestore + name resolution).
    if (inbox.threads.isEmpty) {
      for (var i = 0; i < 20; i++) {
        await Future.delayed(const Duration(milliseconds: 100));
        if (inbox.threads.isNotEmpty) break;
      }
    }

    // Fuzzy-search threads by peer name.
    DmThreadItem? match;
    final query = targetName.toLowerCase().trim();
    DmThreadItem? best;
    int bestScore = 0;
    for (final thread in inbox.threads) {
      final name = thread.peerName.toLowerCase();
      if (name == query) {
        best = thread;
        break;
      }
      int score = 0;
      // Also match first-name only ("jim" matches "Jim Smith").
      final firstName = name.split(' ').first;
      if (name.startsWith(query) || firstName == query) {
        score = 2;
      } else if (name.contains(query)) {
        score = 1;
      }
      if (score > bestScore) {
        bestScore = score;
        best = thread;
      }
    }
    match = best;

    isLoading.value = false;

    final String celionReply;
    if (match != null) {
      celionReply = "Opening your chat with ${match.peerName}.";
    } else {
      celionReply =
          'Opening your Messages so you can find ${targetName.isNotEmpty ? targetName : "them"}.';
    }

    final celionMsg = OracleMessage(
      text: celionReply,
      isFromOracle: true,
      timestamp: DateTime.now(),
      icon: _celionIcon,
      isPending: false,
    );
    messages.add(celionMsg);
    _recomputeCrisisFlag();
    if (_shouldAutoSpeak()) await playOracleVoice(celionMsg);

    // Short delay so the user sees Celion's reply before the screen changes.
    await Future.delayed(const Duration(milliseconds: 600));

    if (match != null) {
      Get.toNamed(
        AppRoutes.directMessage,
        arguments: {'peerUid': match.peerUid, 'peerName': match.peerName},
      );
    } else {
      // No match — open the Messages inbox so the user can find the person.
      Get.toNamed(AppRoutes.dmInbox);
    }
  }

  /// Start SpeechService listening in HTTP fallback mode (xAI WebSocket unavailable).
  void _startHttpFallbackListening() {
    if (!voiceModeEnabled.value || micMuted.value) return;
    if (!_voiceSession.isHttpFallback) return;
    if (_voiceSession.voiceState.value != VoiceState.listening) return;
    if (_speechService.isListeningNow) return;
    // Don't open the mic while audio is still physically playing through the
    // speaker — iOS hardware output buffer can trail onPlayerComplete by ~200ms
    // and Celion would pick up her own voice.
    if (_chatAudioPlayer.state == PlayerState.playing) {
      Future.delayed(
        const Duration(milliseconds: 200),
        _startHttpFallbackListening,
      );
      return;
    }
    if (!_speechService.micEnabled) _speechService.setMicEnabled(true);
    unawaited(
      _speechService.startListening(
        onResult: (text) {
          if (text.trim().isEmpty) {
            // Empty result — restart listening (user paused without speaking).
            Future.delayed(
              const Duration(milliseconds: 300),
              _startHttpFallbackListening,
            );
            return;
          }
          unawaited(_handleHttpFallbackResult(text));
        },
        onPartialResult: (_) {},
        onError: (e) {
          debugPrint('[VoiceHTTP] STT error: $e');
          // Restart listening after transient errors (e.g. error_no_match).
          Future.delayed(
            const Duration(milliseconds: 600),
            _startHttpFallbackListening,
          );
        },
        pauseFor: const Duration(seconds: 2),
      ),
    );
  }

  /// Handle a completed STT result in HTTP fallback voice mode.
  Future<void> _handleHttpFallbackResult(String text) async {
    final userText = text.trim();
    if (userText.isEmpty) return;
    await _speechService.stopListening();

    _ensureVoiceUserMessage();
    _onVoiceUserMessage(userText);

    // Show "Celion is thinking…" while waiting for the AI response.
    _voiceSession.voiceState.value = VoiceState.thinking;

    // Append the user turn so Grok sees the in-session context for this call.
    _httpVoiceTurnHistory.add({'role': 'user', 'content': userText});

    final toneMode = _config.celionToneMode.value.trim().toLowerCase();
    String aiText;
    try {
      // Pass the voice session history so the model knows it has already
      // introduced itself and doesn't repeat the greeting on every response.
      final history = List<Map<String, dynamic>>.from(
        _httpVoiceTurnHistory,
      )..removeLast(); // exclude the turn we just added (it becomes the userMessage param)
      aiText = await _grokService.getOracleResponse(
        userMessage: userText,
        userContext: _determineUserContext(),
        conversationHistory: history.isEmpty ? null : history,
        isVoiceMode: true,
        toneMode: toneMode,
      );
      if (aiText.trim().isEmpty) aiText = GrokService.celionFallbackPrompt;
    } catch (e) {
      debugPrint('[VoiceHTTP] Grok error: $e');
      aiText = "I'm here for you. Could you say that again?";
    }

    // Record Celion's reply so the next turn knows the full prior context.
    _httpVoiceTurnHistory.add({'role': 'assistant', 'content': aiText});
    // Keep the history bounded to the last 6 turns (3 exchanges).
    if (_httpVoiceTurnHistory.length > 6) {
      _httpVoiceTurnHistory.removeRange(0, _httpVoiceTurnHistory.length - 6);
    }

    await _voiceSession.injectFallbackTurn(userText, aiText);
  }

  void _onRealtimePartial(String text) {
    // Don't show partial text bubbles in chat during realtime voice session.
    if (voiceModeEnabled.value) return;
    if (_rtMessageIndex == null) {
      final pending = OracleMessage(
        text: text,
        isFromOracle: true,
        timestamp: DateTime.now(),
        icon: _celionIcon,
        isPending: true,
      );
      _rtMessageIndex = messages.length;
      messages.add(pending);
    } else {
      final idx = _rtMessageIndex!;
      if (idx >= 0 && idx < messages.length) {
        messages[idx] = OracleMessage(
          text: text,
          isFromOracle: true,
          timestamp: messages[idx].timestamp,
          icon: _celionIcon,
          isPending: true,
        );
      }
    }
  }

  Future<void> _onVoiceOracleMessage(String text) async {
    // In realtime voice session mode the conversation stays in the voice realm —
    // don't add Celion's spoken response to the chat messages list.
    final inRealtimeVoice =
        _voiceSession.voiceState.value != VoiceState.idle ||
        voiceModeEnabled.value;
    if (!inRealtimeVoice) {
      if (_rtMessageIndex == null) {
        messages.add(
          OracleMessage(
            text: text,
            isFromOracle: true,
            timestamp: DateTime.now(),
            icon: _celionIcon,
            isPending: false,
          ),
        );
      } else {
        final idx = _rtMessageIndex!;
        if (idx >= 0 && idx < messages.length) {
          messages[idx] = OracleMessage(
            text: text,
            isFromOracle: true,
            timestamp: messages[idx].timestamp,
            icon: _celionIcon,
            isPending: false,
          );
        }
      }
    }
    _rtMessageIndex = null;
    _voiceOracleTranscript = text.trim();
    // In voice mode only check the current turn's user transcript for crisis
    // language — scanning all historical messages would cause false positives
    // from previous sessions on positive new messages.
    if (voiceModeEnabled.value) {
      final transcript = _voiceUserTranscript;
      if (transcript.isNotEmpty && _containsCrisisLanguage(transcript)) {
        showCrisisActions.value = true;
        crisisAnchorIndex.value = null;
      }
    } else {
      _recomputeCrisisFlag();
    }
    _restartVoiceListeningIfActive();
    unawaited(_tryPersistVoiceTurn());
  }

  void _ensureVoiceUserMessage() {
    if (_rtUserMessageIndex != null) return;
    // In realtime voice session mode don't add placeholder messages to chat.
    if (voiceModeEnabled.value) {
      _rtUserClientId = _uuid.v4();
      return;
    }
    final cid = _uuid.v4();
    _rtUserClientId = cid;
    final msg = OracleMessage(
      text: 'Voice message',
      isFromOracle: false,
      timestamp: DateTime.now(),
      clientMessageId: cid,
      isPending: false,
    );
    _rtUserMessageIndex = messages.length;
    messages.add(msg);
  }

  void _onVoiceUserMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _ensureVoiceUserMessage();
    // In realtime voice session mode _rtUserMessageIndex is null (no chat bubble).
    // Still record the transcript for persistence and crisis detection.
    if (_rtUserMessageIndex == null) {
      _voiceUserTranscript = trimmed;
      unawaited(_tryPersistVoiceTurn());
      return;
    }
    final idx = _rtUserMessageIndex!;
    if (idx < 0 || idx >= messages.length) return;
    final existing = messages[idx];
    messages[idx] = OracleMessage(
      text: trimmed,
      isFromOracle: false,
      timestamp: existing.timestamp,
      icon: existing.icon,
      clientMessageId: existing.clientMessageId,
      isPending: existing.isPending,
    );
    _voiceUserTranscript = trimmed;
    unawaited(_tryPersistVoiceTurn());
  }

  Future<void> _tryPersistVoiceTurn() async {
    final userText = _voiceUserTranscript.trim();
    final oracleText = _voiceOracleTranscript.trim();
    if (userText.isEmpty || oracleText.isEmpty) return;

    await _ensureActiveSession();
    if (activeSessionId.value == null) {
      _resetVoiceSessionState();
      return;
    }

    String clientMsgId = _rtUserClientId ?? _uuid.v4();
    if (_rtUserMessageIndex != null) {
      final idx = _rtUserMessageIndex!;
      if (idx >= 0 && idx < messages.length) {
        final existing = messages[idx];
        if (existing.clientMessageId?.isNotEmpty ?? false) {
          clientMsgId = existing.clientMessageId!;
        }
      }
    }

    try {
      await _persistConversation(
        userMessage: userText,
        celionResponse: oracleText,
        usedFallback: false,
        clientMessageId: clientMsgId,
      );
    } catch (e) {
      debugPrint('Voice turn persist failed: $e');
    } finally {
      _resetVoiceSessionState();
    }
  }

  String _describeOpenAiErrorForUser(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 401) {
        return 'Grok key invalid (401). Re-enter your key.';
      }
      if (status == 429) {
        return 'Grok rate limit/quota reached (429). Check billing/usage or try again later.';
      }
      if (status == 403) {
        return 'Grok access blocked (403). Check org/project permissions.';
      }
      if (status != null) {
        return 'Grok request failed (HTTP $status).';
      }
      return 'Grok request failed. Check your connection.';
    }

    final text = error.toString();
    if (text.contains('429')) {
      return 'Grok rate limit/quota reached (429). Check billing/usage or try again later.';
    }
    if (text.contains('401')) {
      return 'Grok key invalid (401). Re-enter your key.';
    }
    return 'Please check your Grok key/connection and try again.';
  }

  void _resetVoiceSessionState() {
    _removeDanglingVoiceMessagePlaceholder();
    _rtUserClientId = null;
    _rtUserMessageIndex = null;
    _rtMessageIndex = null;
    _voiceUserTranscript = '';
    _voiceOracleTranscript = '';
  }

  void _removeDanglingVoiceMessagePlaceholder() {
    final idx = _rtUserMessageIndex;
    if (idx == null) return;
    if (idx < 0 || idx >= messages.length) return;
    final m = messages[idx];
    final isPlaceholder =
        !m.isFromOracle &&
        m.text.trim().toLowerCase() == 'voice message' &&
        (_rtUserClientId == null || m.clientMessageId == _rtUserClientId);
    if (!isPlaceholder) return;

    messages.removeAt(idx);
    if (_rtMessageIndex != null && _rtMessageIndex! > idx) {
      _rtMessageIndex = _rtMessageIndex! - 1;
    }
  }

  Future<void> _runServerVadTurn() async {
    if (_vadTurnInProgress || !_enableServerVadVoice) return;
    _vadTurnInProgress = true;
    try {
      if (!_grokService.isInitialized) {
        await startVoiceInput(autoSend: true, showReadyToast: false);
        return;
      }
      if (_ttsService.isSpeaking.value) {
        _scheduleAutoListenRestart(const Duration(milliseconds: 300));
        return;
      }
      if (!_speechService.micEnabled) {
        _speechService.setMicEnabled(true);
      }

      final transcript = await _vadService.detectSpeechOnce(
        maxDuration: const Duration(seconds: 3),
      );

      if (transcript == null || transcript.trim().isEmpty) {
        _scheduleAutoListenRestart(const Duration(milliseconds: 300));
        return;
      }

      final trimmed = transcript.trim();
      if (_isLikelyNoise(trimmed)) {
        _scheduleAutoListenRestart(const Duration(milliseconds: 300));
        return;
      }
      messageController.text = trimmed;
      messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: trimmed.length),
      );
      currentMessage.value = trimmed;
      sendMessage();
    } catch (e) {
      debugPrint('Server VAD turn failed: $e');
      await startVoiceInput(autoSend: true, showReadyToast: false);
    } finally {
      _vadTurnInProgress = false;
    }
  }

  Future<void> beginPushToTalk() async {
    micMuted.value = false;
    _speechService.setMicEnabled(true);
    voiceModeEnabled.value = true;
    voiceAutoListenEnabled.value = false;
    _isPushToTalkActive = true;
    _pushToTalkBuffer = '';
    messageController.clear();
    currentMessage.value = '';
    await stopOracleVoice();
    await startVoiceInput(
      autoSend: false,
      showReadyToast: false,
      holdToTalk: true,
    );
  }

  Future<void> endPushToTalk({bool sendMessageNow = true}) async {
    if (!voiceModeEnabled.value || voiceAutoListenEnabled.value) return;
    _isPushToTalkActive = false;
    if (isListening) {
      await stopVoiceInput();
    }
    final buffer = messageController.text.trim();
    final recognized = _speechService.currentRecognizedText.trim();
    final text = buffer.isNotEmpty ? buffer : recognized;
    if (sendMessageNow && text.isNotEmpty) {
      messageController.text = text;
      messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: text.length),
      );
      sendMessage();
    } else if (!sendMessageNow) {
      messageController.clear();
    }
    _pushToTalkBuffer = '';
    micMuted.value = true;
    _speechService.setMicEnabled(false);
  }

  Future<bool> enableVoiceMode({bool autoStart = true}) async {
    // Pause passive monitoring before touching the mic — same fix as dictation.
    if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
      await Get.find<PassiveVoiceMonitoringService>().pauseForDictation();
    }

    await _speechService.stopWakeWordLoop();

    // Check Celion usage before starting voice mode
    final canUse = await _canUseCelionSafely();

    if (!canUse) {
      if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
        Get.find<PassiveVoiceMonitoringService>().resumeAfterDictation();
      }
      _showCelionLimitPrompt();
      return false;
    }

    voiceModeEnabled.value = true;
    voiceAutoListenEnabled.value = true;
    if (autoStart) {
      micMuted.value = false;
    }
    await stopOracleVoice();
    if (autoStart) {
      await _ensureActiveSession();
      final prompt = await _buildRealtimeSessionPrompt();
      await _voiceSession.startSession(
        systemPrompt: prompt,
        sessionVoice: _config.ttsVoice.value,
      );
      await _voiceSession.startTalking();
      unawaited(sendVoiceGreeting());
    } else {
      await _speechService.stopListening();
    }
    return true;
  }

  Future<bool> _canUseCelionSafely() async {
    if (!Get.isRegistered<SubscriptionManager>()) {
      debugPrint(
        '[OracleController] SubscriptionManager not registered; skipping Celion usage gate.',
      );
      return true;
    }
    final subManager = Get.find<SubscriptionManager>();
    return subManager.useCelion();
  }

  Future<void> disableVoiceMode() async {
    _removeDanglingVoiceMessagePlaceholder();
    voiceModeEnabled.value = false;
    voiceAutoListenEnabled.value = false;
    micMuted.value = true;
    _speechService.setMicEnabled(false);
    await stopVoiceInput();
    await _speechService.stopListening();
    await _voiceSession.stopSession(drain: true);
    await stopOracleVoice();
    _autoListenResumeTimer?.cancel();
    _startWakeWordMonitoring();
    // Resume passive monitoring now that voice mode is fully released.
    if (Get.isRegistered<PassiveVoiceMonitoringService>()) {
      Get.find<PassiveVoiceMonitoringService>().resumeAfterDictation();
    }
  }

  Future<void> disableAutoListen() async {
    voiceAutoListenEnabled.value = false;
    await stopVoiceInput();
    await _speechService.stopListening();
    _autoListenResumeTimer?.cancel();
    _startWakeWordMonitoring();
  }

  bool get isListening => _speechService.isListeningNow;
  RxBool get listeningState => _speechService.isListening;
  bool get isSpeechAvailable => _speechService.isSpeechAvailable;
  RxDouble get speechLevel => _ttsService.speechLevel;

  /// Manually commits the mic buffer and requests a Grok response.
  /// Bypasses server VAD — use when server VAD isn't triggering (e.g. emulator).
  Future<void> forceSendVoice() => _voiceSession.forceResponse();

  static const List<String> _greetings = [
    "Hello! I'm Celion — what can I help you with today?",
    "Hello! I'm Celion, ready to assist you!",
    "Hi there! I'm Celion, your sober support companion. How can I help?",
  ];
  static int _greetingIndex = 0;

  Future<void> sendVoiceGreeting() {
    final text = _greetings[_greetingIndex % _greetings.length];
    _greetingIndex++;
    return _voiceSession.sendGreeting(text);
  }

  Future<void> toggleMicMute() async {
    micMuted.value = !micMuted.value;
    if (micMuted.value) {
      voiceAutoListenEnabled.value = false;
      _autoListenResumeTimer?.cancel();
      _speechService.setMicEnabled(false);
      await stopVoiceInput(commit: false, restartOnDiscard: false);
      await _speechService.cancelListening();
    } else {
      _speechService.setMicEnabled(true);
      voiceModeEnabled.value = true;
      voiceAutoListenEnabled.value = true;
      await stopVoiceInput(commit: false, restartOnDiscard: false);
      await _speechService.cancelListening();
      await Future.delayed(const Duration(milliseconds: 180));
      if (!micMuted.value && voiceModeEnabled.value) {
        await startVoiceInput(autoSend: true, showReadyToast: false);
      }
    }
  }

  bool _shouldAutoSpeak() {
    return true;
  }

  Future<void> playOracleVoice(OracleMessage message) async {
    try {
      if (_ttsService.isSpeaking.value) await _ttsService.stop();
      await _chatAudioPlayer.stop();
      if (voiceModeEnabled.value) return;

      final wasAutoListen = voiceAutoListenEnabled.value;

      // Helper: play WAV bytes and await completion
      Future<void> playWav(Uint8List wav) async {
        isCelionSpeaking.value = true;
        final completer = Completer<void>();
        late StreamSubscription sub;
        sub = _chatAudioPlayer.onPlayerComplete.listen((_) {
          sub.cancel();
          if (!completer.isCompleted) completer.complete();
        });
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          final dir = await getTemporaryDirectory();
          final file = io.File(
            '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav',
          );
          await file.writeAsBytes(wav);
          await _chatAudioPlayer.play(DeviceFileSource(file.path));
        } else {
          await _chatAudioPlayer.play(BytesSource(wav));
        }
        await completer.future;
        isCelionSpeaking.value = false;
      }

      // 1. xAI Realtime TTS — always returns null (service unavailable)
      {
        final wav = await _xaiTts.synthesize(message.text);
        if (wav != null) {
          await playWav(wav);
          if (voiceModeEnabled.value && wasAutoListen && !micMuted.value) {
            voiceAutoListenEnabled.value = true;
            await startVoiceInput(autoSend: true, showReadyToast: false);
          }
          return;
        }
      }

      // 2. Google TTS via Firebase proxy
      {
        final result = await _googleTts.synthesize(
          text: message.text,
          mode: _currentCelionMode(),
        );
        if (result != null) {
          await playWav(result.wavBytes);
          if (voiceModeEnabled.value && wasAutoListen && !micMuted.value) {
            voiceAutoListenEnabled.value = true;
            await startVoiceInput(autoSend: true, showReadyToast: false);
          }
          return;
        }
      }

      // 3. flutter_tts last resort
      await _ttsService.speak(message.text);
      final ttsError = _ttsService.lastError.value.trim();
      if (ttsError.isNotEmpty) {
        _showSnack(
          'Voice Playback',
          _friendlyTtsError(ttsError),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF9800),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
      if (voiceModeEnabled.value && wasAutoListen && !micMuted.value) {
        voiceAutoListenEnabled.value = true;
        await startVoiceInput(autoSend: true, showReadyToast: false);
      }
    } catch (e) {
      isCelionSpeaking.value = false;
      _showSnack(
        'Voice Playback',
        'Unable to speak this response. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFF44336),
        colorText: Colors.white,
      );
    }
  }

  String _friendlyTtsError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('status: 401') || lower.contains('(401)')) {
      return 'Voice is unavailable because your Grok key is invalid (401). Re-enter your key.';
    }
    if (lower.contains('status: 429') ||
        lower.contains('(429)') ||
        lower.contains('exceeded your current quota') ||
        lower.contains('insufficient_quota') ||
        lower.contains('billing')) {
      return 'Voice is unavailable because Grok quota/rate limits are active (429). Check billing/usage, then try again.';
    }
    return 'Voice is unavailable right now. $raw';
  }

  CelionMode _currentCelionMode() {
    final mode = _config.celionToneMode.value.trim().toLowerCase();
    return mode == 'direct' ? CelionMode.direct : CelionMode.clinical;
  }

  Future<void> stopOracleVoice() async {
    await _ttsService.stop();
    await _chatAudioPlayer.stop();
  }

  void _startWakeWordMonitoring() {
    return;
  }

  Future<void> _restartVoiceListeningIfActive() async {
    if (!voiceModeEnabled.value ||
        !voiceAutoListenEnabled.value ||
        !isOracleViewActive.value ||
        micMuted.value ||
        !_speechService.micEnabled)
      return;
    // In HTTP fallback, _runTtsFallbackThenResume's _scheduleResumeListening
    // already owns the mic restart. Issuing a concurrent cancelListening here
    // races with that path's startListening call inside the native
    // speech_to_text plugin and can cause EXC_BAD_ACCESS on iOS.
    if (_voiceSession.isHttpFallback) return;
    await _speechService.cancelListening();
    _scheduleAutoListenRestart(const Duration(milliseconds: 350));
  }

  void _scheduleAutoListenRestart([
    Duration delay = const Duration(milliseconds: 350),
  ]) {
    if (!voiceModeEnabled.value ||
        !voiceAutoListenEnabled.value ||
        !isOracleViewActive.value ||
        micMuted.value ||
        !_speechService.micEnabled)
      return;
    _autoListenResumeTimer?.cancel();
    _autoListenResumeTimer = Timer(delay, () async {
      if (!voiceModeEnabled.value ||
          !voiceAutoListenEnabled.value ||
          !isOracleViewActive.value ||
          micMuted.value ||
          !_speechService.micEnabled)
        return;
      if (_ttsService.isSpeaking.value) return;
      // Also guard against Google TTS playing through _chatAudioPlayer —
      // _ttsService.isSpeaking misses that path. voiceState == speaking
      // is set for the full duration of _runTtsFallbackThenResume playback.
      if (_voiceSession.voiceState.value == VoiceState.speaking) {
        _scheduleAutoListenRestart(const Duration(milliseconds: 400));
        return;
      }
      if (isLoading.value) {
        _scheduleAutoListenRestart(const Duration(milliseconds: 400));
        return;
      }
      if (_vadTurnInProgress) {
        _scheduleAutoListenRestart(const Duration(milliseconds: 300));
        return;
      }
      if (_speechService.isListeningNow) return;
      await startVoiceInput(autoSend: true, showReadyToast: false);
    });
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    }
  }

  String getTimestamp(OracleMessage message) {
    return _formatTimestamp(message.timestamp);
  }

  void _showSnack(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Color? backgroundColor,
    Color? colorText,
    Duration? duration,
  }) {
    if (!_snackbarsEnabled) return;
    Get.snackbar(
      title,
      message,
      snackPosition: snackPosition,
      backgroundColor: backgroundColor,
      colorText: colorText,
      duration: duration,
    );
  }
}
