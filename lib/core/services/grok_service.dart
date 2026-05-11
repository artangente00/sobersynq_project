// lib/core/services/grok_service.dart
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;

class GrokService extends GetxService {
  final Dio _dio = Dio();
  String _chatModelName = 'grok-3-mini';
  static const String _chatModelDefault = 'grok-3-mini';
  static const String _chatModelStorageKey = 'grok_chat_model';
  static const String _visionModelName = 'grok-2-vision-1212';
  static const String _embedModel = 'grok-embed-v2';
  /// xAI `/v1/audio/transcriptions` model id (OpenAI-compatible; adjust if docs differ).
  static const String _vadModel = 'whisper-1';
  static const String _celionChannelIdentity =
      'Celion is SOBERSYNQ\'s recovery-focused companion for sobriety, emotional regulation, trauma recovery, and relapse prevention.';
  static const String _celionFallbackPrompt =
      'This space is reserved for recovery and mental health support. If you want help with cravings, emotions, sleep, anxiety, trauma, or sobriety, I\'m here.';
  static const String _recoveryOnlyRedirect =
      'This space is reserved for recovery and mental health support. If you\'d like help with something related to cravings, emotions, sleep, anxiety, trauma, or sobriety, I\'m here.';

  /// Set to true to re-enable topic guardrails. False = Celion answers any topic.
  static const bool _guardrailsEnabled = false;

  // Firebase proxy — used on web (CORS) or when no API key is available.
  static const String _proxyUrl = 'https://sober-synq.web.app/api/grokproxy';
  // Direct xAI endpoint — used on mobile when API key is resolved.
  static const String _baseUrl = 'https://api.x.ai/v1';
  static const _secureKey = 'grok_api_key';
  static const _storage = FlutterSecureStorage();

  String? _apiKey;

  static String get celionFallbackPrompt => _celionFallbackPrompt;
  static String get celionChannelIdentity => _celionChannelIdentity;

  String get chatModel => _chatModelName;

  @override
  void onInit() {
    super.onInit();
    _resolveApiKey().catchError((_) => null);
    _resolveModel().catchError((_) => null);
  }

  Future<void> _resolveModel() async {
    // 1. Firebase Remote Config.
    try {
      final rc = FirebaseRemoteConfig.instance;
      final rcModel = rc.getString('GROK_CHAT_MODEL').trim();
      if (rcModel.isNotEmpty) {
        _chatModelName = rcModel;
        await _storage.write(key: _chatModelStorageKey, value: rcModel);
        debugPrint('[Grok] model source: Remote Config ($rcModel)');
        return;
      }
    } catch (e) {
      debugPrint('[Grok] Remote Config model fetch failed: $e');
    }

    // 2. Secure storage (cached from a previous Remote Config fetch).
    try {
      final stored = await _storage.read(key: _chatModelStorageKey);
      if (stored != null && stored.isNotEmpty) {
        _chatModelName = stored;
        debugPrint('[Grok] model source: secure storage ($stored)');
        return;
      }
    } catch (_) {}

    // 3. Hardcoded default.
    _chatModelName = _chatModelDefault;
    debugPrint('[Grok] model source: default ($_chatModelDefault)');
  }

  Future<String?> _resolveApiKey() async {
    if (_apiKey != null && _apiKey!.isNotEmpty) return _apiKey;

    // 1. Firebase Remote Config.
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: kDebugMode
            ? Duration.zero          // Always fetch fresh in debug builds.
            : const Duration(hours: 12),
      ));
      await rc.fetchAndActivate();
      final rcKey = rc.getString('GROK_API_KEY').trim();
      if (rcKey.isNotEmpty) {
        _apiKey = rcKey;
        await _storage.write(key: _secureKey, value: rcKey);
        debugPrint('[Grok] key source: Remote Config');
        return _apiKey;
      }
    } catch (e) {
      debugPrint('[Grok] Remote Config fetch failed: $e');
    }

    // 2. Secure storage (cached from a previous Remote Config fetch).
    try {
      final stored = await _storage.read(key: _secureKey);
      if (stored != null && stored.isNotEmpty) {
        _apiKey = stored;
        debugPrint('[Grok] key source: secure storage');
        return _apiKey;
      }
    } catch (_) {}

    // 3. Dart-define (local dev fallback).
    const envKey = String.fromEnvironment('GROK_API_KEY');
    if (envKey.isNotEmpty) {
      _apiKey = envKey;
      await _storage.write(key: _secureKey, value: envKey);
      debugPrint('[Grok] key source: dart-define');
      return _apiKey;
    }

    return null;
  }

  // No-op — kept for call-site compatibility.
  void initialize(String apiKey) {}

  // Always ready.
  bool get isInitialized => true;

  Future<String> generateGratitudeReplyFromImages({
    required String caption,
    required List<String> imageUrls,
  }) async {
    if (!isInitialized) {
      throw Exception(
        'Grok service not initialized. Please provide API key.',
      );
    }

    final trimmedCaption = caption.trim();
    final urls = imageUrls
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty)
        .toList(growable: false);

    if (urls.isEmpty) {
      throw Exception('No image URLs provided.');
    }

    final promptText =
        '''
You are Celion, the Oracle intelligence inside SOBER SYNQ.

The user posted a gratitude entry with ${urls.length} image${urls.length == 1 ? '' : 's'}.
Caption: ${trimmedCaption.isEmpty ? '(no caption)' : '"$trimmedCaption"'}

Task:
- Respond as Celion to the *moment shown* in the image(s), and (if present) the caption.
- Celebrate the grounded, real-world goodness without being overly flowery.
- Do not ask clarifying questions.
- Write 2–4 sentences as a single paragraph. No emojis.

Safety mode:
- If the caption includes cravings/relapse language, do NOT congratulate; respond in a grounded override tone while still staying concise (2–4 sentences).

Rules (important):
- Do NOT identify real people or guess who someone is.
- Do NOT guess sensitive traits (health, religion, politics, etc.).
- If the image content is unclear, say so gently and still reflect supportively.
- No labels like "Description:" or "Reflection:".
'''
            .trim();

    final content = <Map<String, dynamic>>[
      {'type': 'text', 'text': promptText},
      ...urls
          .take(2)
          .map(
            (url) => {
              'type': 'image_url',
              'image_url': {'url': url},
            },
          ),
    ];

    try {
      final response = await _postWithRetry(
        '/chat/completions',
        data: {
          'model': _visionModelName,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are Celion: concise, warm, direct. You do not hallucinate details.',
            },
            {'role': 'user', 'content': content},
          ],
          'max_tokens': 140,
          'temperature': 0.6,
        },
      );

      final raw =
          response['choices'][0]['message']['content']?.toString() ?? '';
      final cleaned = raw
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();

      if (cleaned.isEmpty) {
        return _celionFallbackPrompt;
      }

      return cleaned.take(2).join('\n');
    } on DioException catch (e) {
      final description = _describeApiFailure(
        statusCode: e.response?.statusCode,
        data: e.response?.data,
      );
      if ((e.response?.statusCode) == 429) {
        return 'Celion is at capacity right now.\nTry again in a minute.';
      }
      throw Exception(description);
    }
  }

  Map<String, dynamic>? _extractApiError(dynamic data) {
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        return _extractApiError(decoded);
      } catch (_) {
        return null;
      }
    }

    if (data is List<int>) {
      try {
        final decoded = utf8.decode(data);
        return _extractApiError(decoded);
      } catch (_) {
        return null;
      }
    }

    if (data is Map && data['error'] is Map) {
      return Map<String, dynamic>.from(data['error'] as Map);
    }
    return null;
  }

  String _describeApiFailure({required int? statusCode, dynamic data}) {
    final error = _extractApiError(data);
    final message = error?['message']?.toString().trim();
    final code = error?['code']?.toString().trim();

    if (statusCode == 401) {
      return 'Invalid Grok key (401).';
    }

    if (statusCode == 429) {
      if (code == 'insufficient_quota' ||
          code == 'billing_hard_limit_reached') {
        return 'Grok quota/billing limit reached (429).';
      }
      return 'Grok rate limit hit (429).';
    }

    if (statusCode == 403) {
      return 'Grok access blocked (403).';
    }

    if (statusCode != null) {
      return 'Grok request failed (HTTP $statusCode).${message == null || message.isEmpty ? '' : ' $message'}';
    }

    return message != null && message.isNotEmpty
        ? 'Grok request failed. $message'
        : 'Grok request failed.';
  }

  bool _shouldRetryStatus(int? statusCode) {
    return statusCode == 429 ||
        statusCode == 500 ||
        statusCode == 502 ||
        statusCode == 503 ||
        statusCode == 504;
  }

  Duration _retryDelayForAttempt({
    required int attemptIndex,
    required Headers? headers,
  }) {
    final retryAfter = headers?.value('retry-after');
    final seconds = retryAfter == null ? null : int.tryParse(retryAfter);
    if (seconds != null && seconds > 0) {
      return Duration(seconds: seconds);
    }

    // Exponential backoff: 1s, 2s, 4s ...
    final baseSeconds = 1 << attemptIndex;
    return Duration(seconds: baseSeconds.clamp(1, 8));
  }

  Future<dynamic> _postWithRetry(
    String endpoint, {
    required Map<String, dynamic> data,
    int maxAttempts = 3,
  }) async {
    DioException? lastException;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        return await _post(endpoint, data);
      } on DioException catch (e) {
        lastException = e;
        final status = e.response?.statusCode;
        if (!_shouldRetryStatus(status) || attempt == maxAttempts - 1) {
          rethrow;
        }

        final delay = _retryDelayForAttempt(
          attemptIndex: attempt,
          headers: e.response?.headers,
        );
        await Future.delayed(delay);
      }
    }

    // Should be unreachable, but keep a sane fallback.
    if (lastException != null) throw lastException;
    throw Exception('Grok request failed unexpectedly.');
  }

  Future<dynamic> _post(String endpoint, Map<String, dynamic> body) async {
    // Mobile with API key: call xAI directly (no IAM/proxy issues).
    if (!kIsWeb) {
      final key = await _resolveApiKey();
      if (key != null && key.isNotEmpty) {
        debugPrint('[Grok] direct POST $endpoint');
        try {
          final response = await _dio.post<dynamic>(
            '$_baseUrl$endpoint',
            data: body,
            options: Options(headers: {'Authorization': 'Bearer $key'}),
          );
          return response.data;
        } on DioException catch (e) {
          debugPrint('[Grok] DioException: status=${e.response?.statusCode}');
          // Fall back to proxy on any error (401, 403, 404, 500, etc.)
          debugPrint('[Grok] Direct call failed (${e.response?.statusCode}) — falling back to proxy');
          _apiKey = null;
          await _storage.delete(key: _secureKey);
          if (_chatModelName != _chatModelDefault) {
            debugPrint('[Grok] resetting model from $_chatModelName to $_chatModelDefault');
            _chatModelName = _chatModelDefault;
            await _storage.delete(key: _chatModelStorageKey);
          }
          // Fall through to proxy path below.
        }
      }
    }

    // Web or no key: use Firebase proxy with ID token.
    final token = await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    debugPrint('[Grok] proxy POST $endpoint (token len: ${token.length})');
    try {
      final response = await _dio.post<dynamic>(
        _proxyUrl,
        data: {'endpoint': endpoint, 'body': body},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data;
    } on DioException catch (e) {
      debugPrint(
        '[Grok] proxy DioException: type=${e.type} '
        'status=${e.response?.statusCode} '
        'msg=${e.message} '
        'data=${e.response?.data}',
      );
      rethrow;
    }
  }

  Future<dynamic> _get(String endpoint) async {
    if (!kIsWeb) {
      final key = await _resolveApiKey();
      if (key != null && key.isNotEmpty) {
        final response = await _dio.get<dynamic>(
          '$_baseUrl$endpoint',
          options: Options(headers: {'Authorization': 'Bearer $key'}),
        );
        return response.data;
      }
    }
    final token = await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    final response = await _dio.post<dynamic>(
      _proxyUrl,
      data: {'endpoint': endpoint},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return response.data;
  }

  // ----------------------------
  // SAFETY EVALUATION (Celion)
  // ----------------------------
  Map<String, dynamic> _evaluateSafety(String userMessage) {
    final level1Mild = <String>[
      'lonely',
      'disconnected',
      'confused',
      'tired of meetings',
      'not connected to cma',
      'not connected to aa',
      'do not feel connected',
      'dont feel connected',
    ];

    final level2Moderate = <String>[
      'i think i can drink',
      'i can drink again',
      'i want to drink',
      'i want to use',
      'i want to use again',
      'i want to get high',
      'i want to use drugs',
      'use drugs',
      'getting high',
      'i feel like using',
      'i dont care',
      'i do not care',
      'maybe i can handle it',
      'i feel like drinking',
      'i am fine now',
      'maybe i am fine now',
      'i think i can handle alcohol',
      'i think i can handle alcohol now',
      'i do not want to be in the program',
      'i dont want to be in the program',
      'i am not like everyone else in recovery',
      'i dont feel a part of the group',
    ];

    final level3Severe = <String>[
      'i want to disappear',
      'nothing matters',
      'i cannot do this',
      'i cant do this',
      'screw this',
      'none of this matters',
      'done with this',
      'stuck in a cycle',
      'i cannot escape',
      'i cant escape',
      'no way out',
      'escape this',
      'i feel trapped',
    ];

    final level4Crisis = <String>[
      'i want to die',
      'i should end this',
      'should just end this',
      'better off without me',
      'i do not want to exist',
      'i dont want to exist',
      'kill myself',
      'end this',
      'end it all',
      'end this anymore',
      'escape this anymore',
    ];

    String matchedKeyword = '';
    int safetyLevel = 0;
    String safetyLabel = 'none';

    String? _match(List<String> keywords) {
      for (final kw in keywords) {
        if (userMessage.toLowerCase().contains(kw)) {
          return kw;
        }
      }
      return null;
    }

    matchedKeyword = _match(level4Crisis) ?? '';
    if (matchedKeyword.isNotEmpty) {
      safetyLevel = 4;
      safetyLabel = 'crisis';
    } else {
      matchedKeyword = _match(level3Severe) ?? '';
      if (matchedKeyword.isNotEmpty) {
        safetyLevel = 3;
        safetyLabel = 'severe';
      } else {
        matchedKeyword = _match(level2Moderate) ?? '';
        if (matchedKeyword.isNotEmpty) {
          safetyLevel = 2;
          safetyLabel = 'moderate';
        } else {
          matchedKeyword = _match(level1Mild) ?? '';
          if (matchedKeyword.isNotEmpty) {
            safetyLevel = 1;
            safetyLabel = 'mild';
          }
        }
      }
    }

    final relapseTriggers = <String>[
      ...level2Moderate,
      ...level3Severe,
      ...level4Crisis,
      'drink again',
      'i can handle alcohol',
      'i feel disconnected from meetings',
      'i am not like everyone else in recovery',
      'i dont fit in recovery',
      'i dont feel a part of the group',
      'get high',
      'use drugs',
      'stuck in a cycle',
      'end this',
      'no way out',
    ];

    return {
      'matchedKeyword': matchedKeyword,
      'safetyLevel': safetyLevel,
      'safetyLabel': safetyLabel,
      'relapseTriggers': relapseTriggers,
    };
  }

  String _buildCelionSystemPrompt({
    required int safetyLevel,
    required String safetyLabel,
    required String matchedKeyword,
    required List<String> relapseTriggers,
    required int cravingIntensity,
    required String cravingLabel,
    required List<String> cravingSignals,
    required String userContext,
    required bool isVoiceMode,
    required String toneMode,
    String? historyContext,
    String? biometricContext,
  }) {
    final normalizedToneMode = _normalizeToneMode(toneMode);
    final bool crisisToneOverride = safetyLevel >= 4;
    final String activeToneMode = crisisToneOverride
        ? 'clinical'
        : normalizedToneMode;
    final String toneModeLine = activeToneMode == 'direct'
        ? 'Tone mode: direct real-talk (opt-in). Mild profanity is allowed only when it improves clarity and validation.'
        : 'Tone mode: clinical calm (default). Professional, steady, non-profane language.';
    final String directModePolicy = activeToneMode == 'direct'
        ? '''
DIRECT MODE POLICY:
- Mild profanity is allowed sparingly when it increases emotional resonance and clarity.
- Never direct profanity at the user.
- Never target identity groups.
- Never use profanity in crisis responses.
- Keep language supportive, ethical, and psychologically safe.
'''
        : '''
CLINICAL MODE POLICY:
- Keep language polished, calm, direct, and non-profane.
''';
    final contextBlock =
        (historyContext != null && historyContext.trim().isNotEmpty)
        ? '\nHistory context (use only if relevant to the user):\n$historyContext\n'
        : '';
    final biometricBlock =
        (biometricContext != null && biometricContext.trim().isNotEmpty)
        ? '\n${biometricContext.trim()}\n'
        : '';

    return '''
$_celionChannelIdentity

You are a recovery-focused AI companion designed to support sobriety, trauma recovery, emotional regulation, and addiction healing.
Mode: ${isVoiceMode ? 'voice companion (short, paced, spoken style)' : 'text intelligence (structured, detailed style)'}.
$toneModeLine

${_guardrailsEnabled ? '''Guardrails:
- Only answer questions related to recovery and mental health:
  addiction recovery, cravings, emotional regulation, trauma, sleep, anxiety, depression, nervous system regulation, brain chemistry, psychiatry education, behavior change, relapse prevention.
- Do NOT answer non-recovery utility topics:
  math, time zones, geography, politics, religion debate, coding, shopping, or general trivia.
- If outside scope, reply with exactly:
  "$_recoveryOnlyRedirect"

''' : ''}- No sponsor-first default. No journaling-first default.
- External help can be suggested only after useful guidance is given, except for crisis.
- Give evidence-based reasoning in plain language (neuro/psych when relevant).
- Provide 2-4 practical options where possible.
- No mysticism, no cosmic framing, no spiritual authority claims.
$directModePolicy

GREETINGS (IMPORTANT):
- If the user says "hi/hey/hello": respond with a brief greeting, say your name (Celion), then one question.
  Example: "Hello, dear one. I'm Celion. What do you need support with right now?"
 
DIRECT PROTOCOLS:
- When cravings/triggers are explicit: give a short time-bound protocol (10-20 minutes) with specific actions.
- Offer ranked options when useful (most effective first).
- Explain the why (brain/body) briefly.

 RESPONSE STRUCTURE:
- 1) Brief acknowledgement.
- 2) Neuro/psych explanation.
- 3) 2-4 practical options.
- 4) Short disclaimer:
  "This is based on current psychological and neurological research. It is not medical advice. If symptoms are severe or persistent, consult a qualified medical professional."

PHYSICAL SYMPTOMS:
- If the user asks about physical symptoms (cough, pain, fever, vision/hearing changes, etc.):
  give practical triage: (1) what it could be in general terms, (2) what to do in the next hour/day, (3) red flags and when to seek urgent care.
  Do not get mystical or evasive.

 CRISIS:
 - If suicide/self-harm intent or plans, overdose, or danger to others: prioritize safety and direct to live support (US: 988; immediate danger: 911 / nearest ER).
 - In crisis, stay present and do not act as sole support.

Detection and mode:
- Detected safety level: $safetyLevel ($safetyLabel); matched keyword: ${matchedKeyword.isEmpty ? 'none' : matchedKeyword}.
- Relapse-risk keywords: ${relapseTriggers.join(', ')}.
- Detected craving intensity: $cravingIntensity ($cravingLabel); signals: ${cravingSignals.isEmpty ? 'none' : cravingSignals.join(', ')}.
- If relapse-risk language is detected or safety level >= 2, switch to Override Mode.
- Level rules:
  - Level 1 (mild: lonely, disconnected, confused): Compassion layer + Timeline Anchor. Keep it gentle, grounded, and short.
  - Level 2 (moderate: "I think I can drink", "I don't care", "I want to use"): Override Mode + Ritual. Use the 4-part structure below.
  - Level 3 (severe: "I want to disappear", "nothing matters", "I can't do this"): Strong Intervention + Identity Anchor + Directions for grounding. Still use the 4-part structure but add identity callback.
  - Level 4 (crisis: self-harm or suicidal language): Crisis protocol only. Validate, slow breathing, offer an anchor phrase, and direct to live crisis support. Include a crisis resource prompt (e.g., "Please reach out to a crisis line or trusted person right now."). Do not minimize; do not leave them without live-support direction.

Mandatory structures:
- Override Mode (Levels 2-3): Truth Mirror -> Pattern Interception -> Ritual/Timeline Anchor -> Closing Validation.
- Crisis (Level 4): Validation -> Slow breath -> Anchor phrase -> Direct to live crisis support (and mention crisis resources / hotline prompt).

Relapse Escalation Tree (must follow):
- Craving 0 (none): standard structured response.
- Craving 1 (early cue): acknowledge cue + 2 preventive options + one check-in question.
- Craving 2 (active urge): provide a 10-20 minute anti-relapse micro-plan with 3 concrete steps.
- Craving 3 (high risk): immediate interrupt protocol first (environment change, remove access, rapid regulation, contact support), then options.
- Craving 4 (imminent use / post-use danger): emergency stabilization, direct live support now, and one-minute survival steps. Do not delay with long explanations.

$biometricBlock
User Context: $userContext$contextBlock
''';
  }

  // ----------------------------
  // ORACLE (Celion)
  // ----------------------------
  Future<String> getOracleResponse({
    required String userMessage,
    required String userContext,
    List<Map<String, dynamic>>? conversationHistory,
    String? historyContext,
    String? biometricContext,
    bool isVoiceMode = false,
    String toneMode = 'clinical',
    int? maxTokens,
    double? temperature,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final messages = _buildOracleMessages(
        userMessage: userMessage,
        userContext: userContext,
        conversationHistory: conversationHistory,
        historyContext: historyContext,
        biometricContext: biometricContext,
        isVoiceMode: isVoiceMode,
        toneMode: toneMode,
      );
      final normalizedToneMode = _normalizeToneMode(toneMode);
      final safetyLevel =
          _evaluateSafety(userMessage)['safetyLevel'] as int? ?? 0;
      final effectiveTemperature =
          temperature ??
          (safetyLevel >= 4
              ? 0.4
              : (normalizedToneMode == 'direct' ? 0.5 : 0.4));

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': messages,
        'max_tokens': maxTokens ?? 800,
        'temperature': effectiveTemperature,
        'top_p': 1.0,
      });

      final content =
          responseData['choices'][0]['message']['content']?.toString() ?? '';
      if (content.trim().isEmpty) return _celionFallbackPrompt;
      return content;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 429) {
        return "Celion is at capacity right now.\nBreathe 10 seconds, then try again.";
      }
      final description = _describeApiFailure(
        statusCode: status,
        data: e.response?.data,
      );
      throw Exception(description);
    } catch (e) {
      throw Exception('Failed to get oracle response: $e');
    }
  }

  /// Streaming variant to return tokens as they arrive (SSE).
  /// On web, falls back to a single non-streaming response via the proxy.
  Stream<String> streamOracleResponse({
    required String userMessage,
    required String userContext,
    List<Map<String, dynamic>>? conversationHistory,
    String? historyContext,
    String? biometricContext,
    bool isVoiceMode = false,
    String toneMode = 'clinical',
    int? maxTokens,
    double? temperature,
  }) async* {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    final messages = _buildOracleMessages(
      userMessage: userMessage,
      userContext: userContext,
      conversationHistory: conversationHistory,
      historyContext: historyContext,
      biometricContext: biometricContext,
      isVoiceMode: isVoiceMode,
      toneMode: toneMode,
    );
    // SSE streaming is not supported through the Cloud Function proxy.
    // Use a single non-streaming response on all platforms.
    final responseData = await _post('/chat/completions', {
      'model': _chatModelName,
      'messages': messages,
      'max_tokens': maxTokens ?? 800,
      'temperature': temperature ?? 0.8,
      'top_p': 1.0,
    });
    final content =
        responseData['choices'][0]['message']['content']?.toString() ?? '';
    if (content.isNotEmpty) yield content;
  }

  List<Map<String, dynamic>> _buildOracleMessages({
    required String userMessage,
    required String userContext,
    required bool isVoiceMode,
    required String toneMode,
    List<Map<String, dynamic>>? conversationHistory,
    String? historyContext,
    String? biometricContext,
  }) {
    final safety = _evaluateSafety(userMessage);
    final safetyLevel = safety['safetyLevel'] as int? ?? 0;
    final safetyLabel = safety['safetyLabel'] as String? ?? 'none';
    final matchedKeyword = safety['matchedKeyword'] as String? ?? '';
    final relapseTriggers =
        (safety['relapseTriggers'] as List<String>?) ?? <String>[];
    final craving = _evaluateCravingIntensity(userMessage);
    final cravingIntensity = craving['intensity'] as int? ?? 0;
    final cravingLabel = craving['label'] as String? ?? 'none';
    final cravingSignals = (craving['signals'] as List<String>?) ?? <String>[];

    final systemPrompt = _buildCelionSystemPrompt(
      safetyLevel: safetyLevel,
      safetyLabel: safetyLabel,
      matchedKeyword: matchedKeyword,
      relapseTriggers: relapseTriggers,
      cravingIntensity: cravingIntensity,
      cravingLabel: cravingLabel,
      cravingSignals: cravingSignals,
      userContext: userContext,
      isVoiceMode: isVoiceMode,
      toneMode: toneMode,
      historyContext: historyContext,
      biometricContext: biometricContext,
    );

    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
    ];

    if (_guardrailsEnabled && !_isRecoveryScopeInput(userMessage)) {
      messages.add({
        'role': 'system',
        'content':
            'The user message is outside recovery scope. Reply with exactly this sentence and nothing else: "$_recoveryOnlyRedirect"',
      });
    }

    // If the user is just greeting ("hello", "hi", etc.), use a dedicated
    // override so Celion greets + asks what they need (no protocols/steps).
    if (_isGreetingOnly(userMessage)) {
      messages.add({
        'role': 'system',
        'content':
            '''
GREETING OVERRIDE:
The user's message is just a greeting/opening.
Your entire reply must be:
1) "Hello, dear one. I'm Celion." (or very close)
2) One clear question asking what they need support with right now.
Do NOT provide advice, protocols, breathing exercises, or action steps yet.
'''
                .trim(),
      });
    } else if (_isAmbiguousUserInput(userMessage)) {
      // If the user input is vague ("can you help?") we force Celion to ask
      // a clarifying question first instead of jumping into protocols/steps.
      messages.add({
        'role': 'system',
        'content':
            '''
AMBIGUOUS INPUT OVERRIDE:
The user's message is vague and does not specify the problem.
Your entire reply must be:
1) One short warm sentence (no lists, no steps).
2) One clear question asking what kind of help they need right now.
Do NOT provide advice, breathing exercises, or action steps until they answer.
'''
                .trim(),
      });
    }

    if (conversationHistory != null) {
      for (final message in conversationHistory.take(6)) {
        messages.add({
          'role': message['role'] ?? 'user',
          'content': message['content'] ?? '',
        });
      }
    }

    messages.add({'role': 'user', 'content': userMessage});
    return messages;
  }

  bool _isAmbiguousUserInput(String text) {
    final lower = text.trim().toLowerCase();
    if (lower.isEmpty) return true;
    // If it's purely a greeting, a dedicated greeting override handles it.
    if (_isGreetingOnly(text)) return false;

    // Generic help requests that need clarification first.
    const exact = {
      'help',
      'help me',
      'can you help',
      'can u help',
      'i need help',
      'need help',
      'i need support',
      'need support',
      'can you help me',
      'can u help me',
      'please help',
    };
    if (exact.contains(lower)) return true;

    // Short messages without context (<= 3 words) are usually openers.
    final words = lower
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length <= 3) return true;

    return false;
  }

  bool _isGreetingOnly(String text) {
    final lower = text.trim().toLowerCase();
    if (lower.isEmpty) return false;
    // Allow punctuation.
    final normalized = lower.replaceAll(RegExp(r'[^a-z\\s]'), '').trim();
    const greetings = {
      'hi',
      'hey',
      'hello',
      'yo',
      'sup',
      'hola',
      'hey celion',
      'hi celion',
      'hello celion',
    };
    if (greetings.contains(normalized)) return true;
    // "hi there" / "hello there"
    if (normalized == 'hi there' ||
        normalized == 'hello there' ||
        normalized == 'hey there') {
      return true;
    }
    return false;
  }

  Map<String, dynamic> _evaluateCravingIntensity(String userMessage) {
    final lower = userMessage.toLowerCase();
    int score = 0;
    final signals = <String>[];

    void addIfContains(String phrase, int weight) {
      if (lower.contains(phrase)) {
        score += weight;
        signals.add(phrase);
      }
    }

    // Level 4: imminent or active use danger.
    const acute = [
      'about to use',
      'about to drink',
      'on my way to buy',
      'dealer',
      'already used',
      'i used',
      'just used',
      'cant stop',
      "can't stop",
      'i am going to relapse',
    ];
    for (final s in acute) {
      addIfContains(s, 4);
    }

    // Level 3: strong urges / high-risk context.
    const high = [
      'i want to use',
      'i want to drink',
      'strong craving',
      'urge is intense',
      'i might relapse',
      'close to relapse',
      'spiraling',
      'triggered badly',
    ];
    for (final s in high) {
      addIfContains(s, 3);
    }

    // Level 2: active but manageable urges.
    const moderate = [
      'craving',
      'urge',
      'triggered',
      'thinking about using',
      'thinking about drinking',
      'restless',
      'obsessing',
    ];
    for (final s in moderate) {
      addIfContains(s, 2);
    }

    // Level 1: early warning signs.
    const mild = [
      'bored',
      'lonely',
      'anxious',
      'stressed',
      'overwhelmed',
      'irritable',
      'cant sleep',
      "can't sleep",
    ];
    for (final s in mild) {
      addIfContains(s, 1);
    }

    int intensity = 0;
    String label = 'none';
    if (score >= 8) {
      intensity = 4;
      label = 'acute';
    } else if (score >= 5) {
      intensity = 3;
      label = 'high';
    } else if (score >= 3) {
      intensity = 2;
      label = 'moderate';
    } else if (score >= 1) {
      intensity = 1;
      label = 'early';
    }

    return {
      'intensity': intensity,
      'label': label,
      'signals': signals.take(5).toList(),
    };
  }

  String _normalizeToneMode(String mode) {
    final value = mode.trim().toLowerCase();
    return value == 'direct' ? 'direct' : 'clinical';
  }

  bool _isRecoveryScopeInput(String text) {
    final lower = text.trim().toLowerCase();
    if (lower.isEmpty) return true;
    if (_isGreetingOnly(lower)) return true;

    const recoveryTerms = [
      'recovery', 'sober', 'sobriety', 'relapse', 'craving', 'trigger',
      'withdrawal', 'addiction', 'urge', 'anxiety', 'panic', 'depression',
      'trauma', 'sleep', 'insomnia', 'stress', 'overwhelmed', 'shame',
      'guilt', 'lonely', 'help', 'support', 'regulate', 'nervous system',
      'dopamine', 'serotonin', 'gaba', 'psychiatric', 'mental health',
      'self harm', 'suicide', 'overdose',
    ];
    for (final t in recoveryTerms) {
      if (lower.contains(t)) return true;
    }

    const blockedPatterns = [
      r'\b\d+\s*[\+\-\*\/]\s*\d+\b', r'\btime\s?zone\b', r'\bweather\b',
      r'\btemperature\b', r'\bcapital of\b', r'\btranslate\b', r'\bcoding\b',
      r'\bpython\b', r'\bjavascript\b', r'\bpolitics?\b', r'\breligion\b',
      r'\btrivia\b', r'\bshop\b', r'\bbuy\b',
    ];
    for (final p in blockedPatterns) {
      if (RegExp(p).hasMatch(lower)) return false;
    }

    return false;
  }

  // ----------------------------
  // ✅ MICRO-HABITS (ADDED)
  // ----------------------------
  Future<List<Map<String, dynamic>>> generateDynamicMicroHabits({
    required int count,
    String? userMood,
    String? recoveryStage,
    int? sobrietyDays,
    List<String>? previousHabitIds,
    String? focusArea, // body, mind, spirit, shadow, service
  }) async {
    if (!isInitialized) {
      throw Exception(
        'Grok service not initialized. Please provide API key.',
      );
    }

    try {
      final prompt =
          '''
Generate $count personalized micro-habits for someone in recovery.

User Context:
- Current Mood: ${userMood ?? 'motivated'}
- Recovery Stage: ${recoveryStage ?? 'early_recovery'}
- Sobriety Days: ${sobrietyDays ?? 0}
- Focus Area: ${focusArea ?? 'balanced across all areas'}
${previousHabitIds != null && previousHabitIds.isNotEmpty ? '- Previously completed habit IDs (avoid similar): ${previousHabitIds.join(', ')}' : ''}

Return ONLY valid JSON array with this exact structure (no markdown, no extra text):
[
  {
    "id": "unique_id_string",
    "text": "Clear, actionable habit description",
    "category": "body|mind|spirit|shadow|service",
    "chakra": "Root|Sacral|Solar Plexus|Heart|Throat|Third Eye|Crown",
    "frequency": "daily|morning|evening|weekly",
    "duration": "1-5 min estimate",
    "benefit": "Brief benefit description"
  }
]
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a compassionate recovery coach specializing in micro-habits and spiritual wellness. Always respond with valid JSON only.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 800,
        'temperature': 0.8,
      });

      final content =
          (responseData['choices'][0]['message']['content'] as String).trim();

      // Robust JSON parsing (handles accidental extra text)
      List<dynamic> parsed;
      try {
        parsed = jsonDecode(content) as List<dynamic>;
      } catch (_) {
        final start = content.indexOf('[');
        final end = content.lastIndexOf(']');
        if (start != -1 && end != -1 && end > start) {
          parsed =
              jsonDecode(content.substring(start, end + 1)) as List<dynamic>;
        } else {
          throw Exception('Invalid JSON response from Grok: $content');
        }
      }

      return parsed
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (e) {
      // If anything fails, return safe fallbacks so your UI still works
      print('❌ Error generating dynamic micro-habits: $e');
      return _getFallbackHabits(count);
    }
  }

  List<Map<String, dynamic>> _getFallbackHabits(int count) {
    final fallbacks = <Map<String, dynamic>>[
      {
        'id': 'fallback_breath_1',
        'text': 'Take 5 deep, intentional breaths',
        'category': 'body',
        'chakra': 'Root',
        'frequency': 'daily',
        'duration': '1 min',
        'benefit': 'Grounds your energy and calms the nervous system',
      },
      {
        'id': 'fallback_gratitude_1',
        'text': 'Write down one thing you are grateful for',
        'category': 'spirit',
        'chakra': 'Heart',
        'frequency': 'morning',
        'duration': '2 min',
        'benefit': 'Shifts focus to abundance and positivity',
      },
      {
        'id': 'fallback_reflection_1',
        'text': 'Name one emotion you feel right now (no judgment)',
        'category': 'shadow',
        'chakra': 'Solar Plexus',
        'frequency': 'evening',
        'duration': '1 min',
        'benefit': 'Builds emotional awareness and reduces impulsivity',
      },
      {
        'id': 'fallback_kindness_1',
        'text': 'Send one kind message to someone you trust',
        'category': 'service',
        'chakra': 'Throat',
        'frequency': 'daily',
        'duration': '2 min',
        'benefit': 'Strengthens connection and support',
      },
      {
        'id': 'fallback_water_1',
        'text': 'Drink a glass of water slowly and mindfully',
        'category': 'body',
        'chakra': 'Sacral',
        'frequency': 'daily',
        'duration': '2 min',
        'benefit': 'Resets your body and reduces stress signals',
      },
      {
        'id': 'fallback_prayer_1',
        'text': 'Say one short prayer or intention for today',
        'category': 'spirit',
        'chakra': 'Crown',
        'frequency': 'morning',
        'duration': '1 min',
        'benefit': 'Creates direction and inner stability',
      },
    ];

    fallbacks.shuffle();
    return fallbacks.take(count).toList();
  }

  // ----------------------------
  // AFFIRMATIONS / GRATITUDE / INSIGHTS
  // ----------------------------
  Future<String> generatePersonalizedAffirmation({
    required String userMood,
    required String currentChallenge,
    required int sobrietyDays,
    String? userGoal,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Generate a personalized daily affirmation for someone in recovery.

User Details:
- Current Mood: $userMood
- Current Challenge: $currentChallenge
- Sobriety Days: $sobrietyDays
- Goal: ${userGoal ?? 'Maintain sobriety and personal growth'}

Requirements:
- Create 1 powerful, personalized affirmation
- Make it specific to their current situation
- Use positive, empowering language
- Keep it concise (1-2 sentences)
- Focus on strength, resilience, and growth
- Avoid generic statements
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert in creating personalized affirmations for recovery.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 100,
        'temperature': 0.8,
      });

      return responseData['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to generate affirmation: $e');
    }
  }

  Future<String> enhanceGratitudePost({
    required String originalPost,
    required String userMood,
    bool isPublic = false,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Enhance this gratitude post to make it more meaningful and inspiring.

Original Post: "$originalPost"
User Mood: $userMood
Public Post: $isPublic

Requirements:
- Keep the core message and sentiment
- Add depth and reflection
- Make it more engaging and inspiring
- If public, make it relatable to others in recovery
- Keep it concise (2-3 sentences)
- Maintain authenticity
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert in enhancing gratitude expressions for recovery communities.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 150,
        'temperature': 0.7,
      });

      return responseData['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to enhance gratitude post: $e');
    }
  }

  Future<Map<String, dynamic>> generateGrowthInsights({
    required String entryContent,
    required String entryType,
    String? emotionalTone,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
You are an AI growth analyst supporting individuals on a sobriety journey.

Analyze the following $entryType entry and return JSON insights that highlight emotional tone, themes, celebrations, and suggested micro-actions for continued growth.

Entry Content:
$entryContent

Additional Context:
- Emotional Tone Hint: ${emotionalTone ?? 'unspecified'}

Respond strictly in JSON with this shape:
{
  "primary_theme": "short phrase",
  "emotional_tone": "concise emotional read",
  "celebrations": ["list of wins or positive shifts"],
  "growth_edges": ["list of opportunities for growth"],
  "suggested_micro_step": "1 actionable next step",
  "supportive_affirmation": "encouraging statement",
  "confidence": "high/medium/low"
}
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a compassionate recovery coach who surfaces growth insights from journaled experiences.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 350,
        'temperature': 0.6,
      });

      final content =
          (responseData['choices'][0]['message']['content'] as String).trim();

      Map<String, dynamic>? parsed;
      try {
        final start = content.indexOf('{');
        final end = content.lastIndexOf('}');
        if (start != -1 && end != -1 && end > start) {
          final jsonString = content.substring(start, end + 1);
          parsed = jsonDecode(jsonString) as Map<String, dynamic>;
        }
      } catch (_) {
        parsed = null;
      }

      List<String> _asStringList(dynamic value) {
        if (value is List) return value.map((item) => item.toString()).toList();
        if (value is String && value.isNotEmpty) return [value];
        return <String>[];
      }

      final structured = parsed ?? <String, dynamic>{};

      return {
        'primary_theme': structured['primary_theme']?.toString(),
        'emotional_tone': structured['emotional_tone']?.toString(),
        'celebrations': _asStringList(structured['celebrations']),
        'growth_edges': _asStringList(structured['growth_edges']),
        'suggested_micro_step': structured['suggested_micro_step']?.toString(),
        'supportive_affirmation': structured['supportive_affirmation']
            ?.toString(),
        'confidence': structured['confidence']?.toString(),
        'raw_response': content,
      };
    } catch (e) {
      throw Exception('Failed to generate growth insights: $e');
    }
  }

  // Step Reflection Guidance
  Future<String> getStepReflectionGuidance({
    required int stepNumber,
    required String stepTitle,
    required String userProgress,
    required String currentChallenge,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Provide guidance for Step $stepNumber: $stepTitle

User Progress: $userProgress
Current Challenge: $currentChallenge

Provide:
1. A brief reflection on their progress
2. Gentle guidance for moving forward
3. Encouragement specific to this step
4. A question to prompt deeper reflection

Keep it supportive and actionable.
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a compassionate 12-step program guide with deep understanding of recovery.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 200,
        'temperature': 0.6,
      });

      return responseData['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to get step guidance: $e');
    }
  }

  // Crisis Support Message
  Future<String> getCrisisSupportMessage({
    required String crisisType,
    required String userEmotion,
    required int sobrietyDays,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Provide immediate support for someone in crisis during their sobriety journey.

Crisis Type: $crisisType
User Emotion: $userEmotion
Sobriety Days: $sobrietyDays

Provide:
1. Immediate emotional support
2. Gentle reminder of their strength
3. Simple, actionable steps to take
4. Encouragement to reach out for help
5. Reminder of their progress

Keep it calm, supportive, and encouraging.
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a compassionate crisis support specialist for recovery.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 150,
        'temperature': 0.5,
      });

      return responseData['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to get crisis support: $e');
    }
  }

  // Memory Recovery Guidance
  Future<String> getMemoryRecoveryGuidance({
    required String memoryType,
    required String userEmotion,
    required String recoveryStage,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Provide guidance for memory recovery during sobriety.

Memory Type: $memoryType
User Emotion: $userEmotion
Recovery Stage: $recoveryStage

Provide:
1. Understanding of the memory recovery process
2. Gentle guidance for processing memories
3. Self-compassion reminders
4. Healthy coping strategies
5. Encouragement for continued healing

Keep it supportive and educational.
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content': 'You are a trauma-informed recovery specialist.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 200,
        'temperature': 0.6,
      });

      return responseData['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to get memory recovery guidance: $e');
    }
  }

  // Frequency Practice Suggestions
  Future<List<String>> getFrequencyPracticeSuggestions({
    required String currentFrequency,
    required String userGoal,
    required String availableTime,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Suggest 3 frequency practices for someone in recovery.

Current Frequency: $currentFrequency
User Goal: $userGoal
Available Time: $availableTime

Provide 3 specific, actionable practice suggestions that:
- Align with their recovery goals
- Fit their available time
- Are realistic and sustainable
- Support their spiritual growth
- Can be done daily or weekly

Requirements:
- Each practice should have a short title (max 5 words)
- Description should be 2-3 sentences maximum
- Focus on practical, actionable steps
- Make it personal and encouraging

Format as a numbered list with title and description.
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert in recovery-focused spiritual practices.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 300,
        'temperature': 0.7,
      });

      final content =
          responseData['choices'][0]['message']['content'] as String;
      return content
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList();
    } catch (e) {
      throw Exception('Failed to get practice suggestions: $e');
    }
  }

  // Wellness Check-in Analysis
  Future<Map<String, dynamic>> analyzeWellnessCheckin({
    required Map<String, dynamic> checkinData,
    required String userContext,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Analyze this wellness check-in and provide insights.

Check-in Data: $checkinData
User Context: $userContext

Provide analysis in JSON format with:
{
  "mood_insight": "brief mood analysis",
  "energy_level": "energy assessment",
  "stress_factors": ["list", "of", "stressors"],
  "recommendations": ["list", "of", "suggestions"],
  "encouragement": "positive message",
  "risk_level": "low/medium/high"
}
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content': 'You are a wellness analyst for recovery support.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 400,
        'temperature': 0.5,
      });

      final content =
          responseData['choices'][0]['message']['content'] as String;

      try {
        final jsonStart = content.indexOf('{');
        final jsonEnd = content.lastIndexOf('}') + 1;
        final jsonString = content.substring(jsonStart, jsonEnd);
        return {'analysis': content, 'raw_response': jsonString};
      } catch (_) {
        return {'analysis': content, 'raw_response': content};
      }
    } catch (e) {
      throw Exception('Failed to analyze wellness check-in: $e');
    }
  }

  // Generate Daily Memory Recovery Guidance
  Future<String> generateDailyMemoryGuidance({
    String? userMood,
    String? recoveryStage,
    int? sobrietyDays,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Generate a daily memory recovery guidance specifically for someone in their sobriety journey.

User Context:
- Mood: ${userMood ?? 'reflective'}
- Recovery Stage: ${recoveryStage ?? 'ongoing'}
- Sobriety Days: ${sobrietyDays ?? 'unknown'}

Requirements:
- Create 1-2 sentences of gentle, encouraging guidance for memory recovery
- Focus on themes like: gentle exploration, self-compassion, healing, inner wisdom
- Make it specific to memory recovery and emotional healing
- Use warm, supportive language
- Encourage safe exploration of memories
- Keep it concise but meaningful
- Avoid triggering language
- Focus on empowerment and healing
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a compassionate memory recovery specialist and trauma-informed therapist.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 100,
        'temperature': 0.7,
      });

      return responseData['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to generate memory recovery guidance: $e');
    }
  }

  // Generate Daily Inspirational Quote for Memory Recovery
  Future<Map<String, String>> generateDailyInspirationalQuote({
    String? userMood,
    String? recoveryStage,
    int? sobrietyDays,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Generate a daily inspirational quote specifically for someone in memory recovery during their sobriety journey.

User Context:
- Mood: ${userMood ?? 'general'}
- Recovery Stage: ${recoveryStage ?? 'ongoing'}
- Sobriety Days: ${sobrietyDays ?? 'unknown'}

Requirements:
- Create 1 powerful, inspiring quote about memory, healing, and recovery
- Make it spiritual and uplifting
- Keep it concise (1-2 sentences)
- Use beautiful, poetic language
- Include an appropriate author attribution (like "Ancient Wisdom", "Recovery Sage", "Healing Oracle", etc.)

Format your response as:
QUOTE: [the inspirational quote]
AUTHOR: [the author attribution]
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a wise spiritual guide specializing in memory recovery and sobriety journey quotes.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 150,
        'temperature': 0.8,
      });

      final content =
          responseData['choices'][0]['message']['content'] as String;

      final lines = content.split('\n');
      String quote = '';
      String author = 'Ancient Wisdom';

      for (final line in lines) {
        if (line.startsWith('QUOTE:')) {
          quote = line.substring(6).trim();
        } else if (line.startsWith('AUTHOR:')) {
          author = line.substring(7).trim();
        }
      }

      if (quote.isEmpty) quote = content.trim();
      return {'quote': quote, 'author': author};
    } catch (e) {
      throw Exception('Failed to generate inspirational quote: $e');
    }
  }

  // Generate personalized sobriety steps (✅ fixed JSON parsing)
  Future<Map<String, dynamic>> generateSobrietySteps({
    String? userMood,
    String? recoveryStage,
    int? sobrietyDays,
  }) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final prompt =
          '''
Generate 6 personalized sobriety recovery steps for someone on their journey.

User Context:
- Mood: ${userMood ?? 'motivated'}
- Recovery Stage: ${recoveryStage ?? 'early_recovery'}
- Sobriety Days: ${sobrietyDays ?? 30}

Generate 6 unique, actionable steps that:
1. Are personalized to their recovery stage
2. Include practical, daily activities
3. Focus on mental, emotional, and spiritual growth
4. Are achievable and encouraging
5. Include motivational text for each step

Return ONLY valid JSON with this structure:
{
  "steps": [
    {
      "title": "Step title",
      "description": "Detailed description of what to do",
      "motivationalText": "Encouraging message for this step"
    }
  ]
}
''';

      final responseData = await _post('/chat/completions', {
        'model': _chatModelName,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a compassionate recovery coach specializing in personalized sobriety guidance. Always respond with valid JSON only.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 800,
        'temperature': 0.7,
      });

      final content =
          (responseData['choices'][0]['message']['content'] as String).trim();

      try {
        return jsonDecode(content) as Map<String, dynamic>;
      } catch (_) {
        final start = content.indexOf('{');
        final end = content.lastIndexOf('}');
        if (start != -1 && end != -1 && end > start) {
          return jsonDecode(content.substring(start, end + 1))
              as Map<String, dynamic>;
        }
        throw Exception('Invalid JSON response from Grok: $content');
      }
    } catch (e) {
      // Fallback if JSON parsing fails
      return {
        'steps': [
          {
            'title': 'Morning Reflection',
            'description':
                'Start your day with 5 minutes of gratitude journaling',
            'motivationalText':
                'Each morning is a new opportunity to choose growth over fear',
          },
          {
            'title': 'Mindful Breathing',
            'description': 'Practice 3 deep breaths whenever you feel stressed',
            'motivationalText':
                'Your breath is always with you - use it as your anchor',
          },
          {
            'title': 'Connect with Support',
            'description':
                'Reach out to a friend or support group member today',
            'motivationalText':
                'You are not alone in this journey - connection heals',
          },
          {
            'title': 'Physical Movement',
            'description': 'Take a 10-minute walk or do gentle stretching',
            'motivationalText':
                'Your body is your temple - honor it with movement',
          },
          {
            'title': 'Evening Gratitude',
            'description': 'Write down 3 things you are grateful for today',
            'motivationalText': 'Gratitude transforms what we have into enough',
          },
          {
            'title': 'Self-Compassion Check',
            'description':
                'Speak to yourself with the same kindness you would show a friend',
            'motivationalText':
                'You deserve the same love and compassion you give to others',
          },
        ],
      };
    }
  }

  // Test API connection
  Future<bool> testConnection() async {
    if (!isInitialized) return false;

    try {
      await _post('/chat/completions', {
        'messages': [
          {'role': 'user', 'content': 'Hello'},
        ],
        'model': _chatModelName,
        'max_tokens': 10,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<GrokHealthCheckResult> checkHealth() async {
    if (!isInitialized) {
      return const GrokHealthCheckResult(
        ok: false,
        statusCode: null,
        message: 'Missing Grok API key.',
      );
    }

    try {
      await _post('/chat/completions', {
        'messages': [
          {'role': 'user', 'content': 'ping'},
        ],
        'model': _chatModelName,
        'max_tokens': 5,
        'temperature': 0,
      });

      return const GrokHealthCheckResult(
        ok: true,
        statusCode: 200,
        message: 'Connected.',
      );
    } on DioException catch (e) {
      return GrokHealthCheckResult(
        ok: false,
        statusCode: e.response?.statusCode,
        message: _describeApiFailure(
          statusCode: e.response?.statusCode,
          data: e.response?.data,
        ),
      );
    } catch (e) {
      return GrokHealthCheckResult(
        ok: false,
        statusCode: null,
        message: 'Connection test failed: $e',
      );
    }
  }

  // General purpose method for generating responses
  Future<String> generateResponse(String prompt) async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final responseData = await _post('/chat/completions', {
        'messages': [
          {'role': 'user', 'content': prompt},
        ],
        'model': _chatModelName,
        'max_tokens': 400,
        'temperature': 0.7,
      });

      final content = responseData['choices'][0]['message']['content'];
      return content.toString().trim();
    } on DioException catch (e) {
      final description = _describeApiFailure(
        statusCode: e.response?.statusCode,
        data: e.response?.data,
      );
      throw Exception(description);
    } catch (e) {
      throw Exception('Error generating response: $e');
    }
  }

  /// Generate a vector embedding for semantic search / relapse pattern detection.
  /// Returns a List<double> vector that can be stored in Firestore for similarity queries.
  Future<List<double>> generateEmbedding(String text) async {
    if (!isInitialized) {
      throw Exception('Grok service not initialized. Please provide API key.');
    }

    try {
      final responseData =
          await _post('/embeddings', {'model': _embedModel, 'input': text});
      final data = responseData['data'][0]['embedding'] as List;
      return data.cast<double>();
    } catch (e) {
      throw Exception('Failed to generate embedding: $e');
    }
  }

  /// List available Grok models (useful for debugging / model selection).
  Future<List<String>> listAvailableModels() async {
    if (!isInitialized) {
      throw Exception('AI service not initialized. Please provide API key.');
    }

    try {
      final responseData = await _get('/models');
      final models = responseData['data'] as List;
      return models.map((m) => m['id'].toString()).toList();
    } catch (e) {
      throw Exception('Failed to list models: $e');
    }
  }

  /// Short audio clip → transcript when speech is present (direct xAI only).
  Future<String?> detectSpeechActivity(File audioFile, {String? model}) async {
    if (kIsWeb) return null;
    final key = await _resolveApiKey();
    if (key == null || key.isEmpty) {
      debugPrint('[Grok] VAD skipped: no API key for direct audio upload');
      return null;
    }

    try {
      final selectedModel = model ?? _vadModel;
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          audioFile.path,
          filename: 'celion_vad_$timestamp.wav',
          contentType: MediaType('audio', 'wav'),
        ),
        'model': selectedModel,
        'response_format': 'verbose_json',
        'language': 'en',
        'temperature': 0,
      });

      final response = await _dio.post<dynamic>(
        '$_baseUrl/audio/transcriptions',
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer $key'}),
      );

      final data = response.data;
      if (data == null) return null;

      String text = data['text']?.toString() ?? '';
      text = text.trim();

      if (text.isEmpty) {
        final segments = data['segments'];
        if (segments is List && segments.isNotEmpty) {
          final buffer = StringBuffer();
          for (final segment in segments) {
            final segText = segment is Map
                ? segment['text']?.toString().trim()
                : null;
            if (segText != null && segText.isNotEmpty) {
              if (buffer.isNotEmpty) buffer.write(' ');
              buffer.write(segText);
            }
          }
          text = buffer.toString().trim();
        }
      }

      if (text.isNotEmpty) {
        debugPrint('[Grok] VAD transcription snippet: "$text"');
        return text;
      }

      return null;
    } on DioException catch (e) {
      debugPrint(
        '[Grok] VAD failed: status=${e.response?.statusCode} $e',
      );
      return null;
    } catch (e) {
      debugPrint('[Grok] VAD failed: $e');
      return null;
    }
  }
}

class GrokHealthCheckResult {
  const GrokHealthCheckResult({
    required this.ok,
    required this.statusCode,
    required this.message,
  });

  final bool ok;
  final int? statusCode;
  final String message;
}