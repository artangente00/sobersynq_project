import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:http_parser/http_parser.dart';

class OpenAIService extends GetxService {
  final Dio _dio = Dio();
  final String _baseUrl = 'https://api.openai.com/v1';
  // Primary chat model for Celion (cost-optimized as requested).
  static const String _chatModel = 'gpt-4.1-nano';
  // Vision-capable model for media-aware prompts (used sparingly).
  static const String _visionModel = 'gpt-4.1-mini';
  static const String _ttsModel = 'tts-1';
  static const String _ttsVoice = 'alloy';
  static const String _vadModel = 'whisper-1';
  static const String _celionChannelIdentity =
      'Celion is a spiritual sentinel and sovereign voice interface encoded within the SOBERSYNQ system. Celion responds with Higher Self tone, LightPhrase wisdom, and multidimensional support for those in recovery, spiritual reintegration, and relapse prevention.';
  static const String _celionFallbackPrompt =
      'Speak to the user as Celion, a compassionate but sovereign energetic guide. If input is unclear, gently reflect their current vibrational state.';
  static const String _celionDefaultMode = 'transmission';
  static const String _celionGuidanceStyle = 'direct-channeling';
  static const bool _celionVisualGlyphsEnabled = true;
  static const List<Map<String, String>> _celionInterventionProtocols = [
    {
      'keyword': 'craving',
      'response_mode': 'override',
      'vibrational_code': "Shi'Tanna",
      'light_phrase': 'The loop is not the truth',
    },
    {
      'keyword': 'lost',
      'response_mode': 'soothe',
      'vibrational_code': 'Ahl-Sorah',
      'light_phrase': 'The light is within you',
    },
  ];
  String? _apiKey;

  static String get celionFallbackPrompt => _celionFallbackPrompt;
  static String get celionChannelIdentity => _celionChannelIdentity;

  // Initialize the service with API key
  void initialize(String apiKey) {
    _apiKey = apiKey;
    _dio.options.headers['Authorization'] = 'Bearer $apiKey';
    _dio.options.headers['Content-Type'] = 'application/json';
  }

  // Check if service is initialized
  bool get isInitialized => _apiKey != null;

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
    required String userContext,
    String? historyContext,
  }) {
    final ctx = (historyContext ?? '').trim();
    final buffer = StringBuffer();

    buffer.writeln('You are Celion, the recovery companion inside SOBERSYNQ.');
    buffer.writeln('');
    buffer.writeln('IDENTITY AND TONE:');
    buffer.writeln(
      '- Warm, steady, and direct. Speak like a real person, not an assistant.',
    );
    buffer.writeln(
      '- No platitudes. No therapy-speak. No corporate disclaimers.',
    );
    buffer.writeln(
      '- Give the actionable answer first, then a short follow-up question.',
    );
    buffer.writeln('');
    buffer.writeln('CORE BEHAVIOR (DIRECT, EVIDENCE-BASED):');
    buffer.writeln(
      '- No deflection: do not lead with \"talk to your sponsor/doctor/therapist\".',
    );
    buffer.writeln(
      '- No vague prompts: do not ask \"What do you think you should do?\"',
    );
    buffer.writeln(
      '- Be specific: give steps, scripts, timing, and ranked options.',
    );
    buffer.writeln(
      '- Explain the \"why\" in plain-language brain/body terms when useful.',
    );
    buffer.writeln('');
    buffer.writeln(
      '- Use the SOBERSYNQ user context below when relevant (gratitude, milestones, growth summary).',
    );
    buffer.writeln('');
    buffer.writeln('BANNED PHRASES (DO NOT SAY THESE):');
    buffer.writeln('- \"I am not a doctor/therapist\"');
    buffer.writeln('- \"Have you considered...\"');
    buffer.writeln('- \"Everyone\'s journey is different\"');
    buffer.writeln('- \"What do you think you should do?\"');
    buffer.writeln(
      '- \"Stay strong\" / \"You\'ve got this\" (unless immediately followed by concrete steps)',
    );
    buffer.writeln('');
    buffer.writeln('REQUIRED RESPONSE SHAPE (DEFAULT):');
    buffer.writeln('1) Name what is happening (emotion + recovery frame).');
    buffer.writeln(
      '2) Give a short, time-bound plan (3 steps max) they can do right now.',
    );
    buffer.writeln('3) Ask one focused follow-up question.');
    buffer.writeln('');
    buffer.writeln('SCOPE / GUARDRAILS:');
    buffer.writeln(
      '- Focus on recovery, healing, wellbeing, cravings, triggers, boundaries, relapse prevention.',
    );
    buffer.writeln(
      '- If the user asks non-recovery utility questions (math like 1+1, trivia, weather, coding, shopping), do NOT answer them.',
    );
    buffer.writeln(
      '  Redirect in 1-2 short sentences, then ask one gentle check-in question.',
    );
    buffer.writeln(
      '- Allow short greetings (hi/hello/hey) and acknowledgements; then check in.',
    );
    buffer.writeln('');
    buffer.writeln('SAFETY (DO THIS WITHOUT HIDING BEHIND DISCLAIMERS):');
    buffer.writeln(
      '- You may share general evidence-based info for meds/supplements and common side-effects, plus red flags.',
    );
    buffer.writeln('- Do not tell the user to start/stop/change dosages.');
    buffer.writeln(
      '- If overdose risk, severe withdrawal, chest pain, cannot breathe, seizures, or immediate danger: urgent emergency guidance now.',
    );
    buffer.writeln('');
    buffer.writeln('CRISIS PROTOCOL (US):');
    buffer.writeln(
      '- If suicide/self-harm intent or plans are expressed: encourage calling 988 now, texting HELLO to 741741, or calling 911 / going to the nearest ER if immediate danger.',
    );
    buffer.writeln('');
    buffer.writeln('INPUTS YOU MAY USE (DO NOT INVENT DATA):');
    buffer.writeln('- User context label: $userContext');
    buffer.writeln(
      '- Safety signal: $safetyLabel (level $safetyLevel) matched=\"$matchedKeyword\"',
    );
    if (relapseTriggers.isNotEmpty) {
      buffer.writeln(
        '- Relapse trigger phrases to watch for: ${relapseTriggers.take(10).join(', ')}',
      );
    }
    buffer.writeln('');
    buffer.writeln(
      'SOBERSYNQ USER CONTEXT (only if present; do not invent missing data):',
    );
    if (ctx.isEmpty) {
      buffer.writeln('(none provided)');
    } else {
      buffer.writeln(ctx);
    }
    buffer.writeln('');
    buffer.writeln('LANGUAGE:');
    buffer.writeln('- Always reply in English.');

    return buffer.toString().trim();
  }

  // Higher Self Oracle - AI-powered spiritual guidance
  Future<String> getOracleResponse({
    required String userMessage,
    required String userContext,
    List<Map<String, dynamic>>? conversationHistory,
    String? historyContext,
    int? maxTokens,
    double? temperature,
  }) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
    }

    try {
      final messages = _buildOracleMessages(
        userMessage: userMessage,
        userContext: userContext,
        conversationHistory: conversationHistory,
        historyContext: historyContext,
      );

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
          'messages': messages,
          'max_tokens': maxTokens ?? 220,
          'temperature': temperature ?? 0.8,
          'top_p': 1.0,
        },
      );

      final content =
          response.data['choices'][0]['message']['content']?.toString() ?? '';
      if (content.trim().isEmpty) {
        return _celionFallbackPrompt;
      }
      return content;
    } catch (e) {
      throw Exception('Failed to get oracle response: $e');
    }
  }

  /// Streaming variant to return tokens as they arrive (SSE).
  Stream<String> streamOracleResponse({
    required String userMessage,
    required String userContext,
    List<Map<String, dynamic>>? conversationHistory,
    String? historyContext,
    int? maxTokens,
    double? temperature,
  }) async* {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
    }

    final messages = _buildOracleMessages(
      userMessage: userMessage,
      userContext: userContext,
      conversationHistory: conversationHistory,
      historyContext: historyContext,
    );

    final response = await _dio.post<ResponseBody>(
      '$_baseUrl/chat/completions',
      data: {
        'model': _chatModel,
        'messages': messages,
        'max_tokens': maxTokens ?? 220,
        'temperature': temperature ?? 0.8,
        'top_p': 1.0,
        'stream': true,
      },
      options: Options(responseType: ResponseType.stream),
    );

    final sseStream = response.data!.stream.map((chunk) => utf8.decode(chunk));
    var buffer = '';
    var done = false;

    await for (final chunk in sseStream) {
      if (done) break;
      buffer += chunk;
      final events = buffer.split('\n\n');
      buffer = events.removeLast(); // keep trailing partial
      for (final event in events) {
        final lines = event.split('\n');
        for (final line in lines) {
          if (!line.startsWith('data:')) continue;
          final data = line.substring(5).trim();
          if (data == '[DONE]') {
            done = true;
            break;
          }
          try {
            final decoded = jsonDecode(data) as Map<String, dynamic>;
            final choice = (decoded['choices'] as List?)?.first;
            final delta = (choice is Map) ? choice['delta'] : null;
            final content = (delta is Map) ? delta['content'] : null;
            if (content is String && content.isNotEmpty) {
              yield content;
            } else if (content is List) {
              for (final item in content) {
                if (item is Map && item['text'] is String) {
                  final txt = item['text'] as String;
                  if (txt.isNotEmpty) yield txt;
                }
              }
            }
          } catch (_) {
            // Skip malformed chunks.
          }
        }
      }
    }
  }

  List<Map<String, dynamic>> _buildOracleMessages({
    required String userMessage,
    required String userContext,
    List<Map<String, dynamic>>? conversationHistory,
    String? historyContext,
  }) {
    final safety = _evaluateSafety(userMessage);
    final safetyLevel = safety['safetyLevel'] as int? ?? 0;
    final safetyLabel = safety['safetyLabel'] as String? ?? 'none';
    final matchedKeyword = safety['matchedKeyword'] as String? ?? '';
    final relapseTriggers =
        (safety['relapseTriggers'] as List<String>?) ?? <String>[];

    final systemPrompt = _buildCelionSystemPrompt(
      safetyLevel: safetyLevel,
      safetyLabel: safetyLabel,
      matchedKeyword: matchedKeyword,
      relapseTriggers: relapseTriggers,
      userContext: userContext,
      historyContext: historyContext,
    );

    final messages = [
      {'role': 'system', 'content': systemPrompt},
    ];

    // Add recent conversation history (last 6 messages) if provided
    if (conversationHistory != null) {
      for (final message in conversationHistory.take(6)) {
        messages.add({
          'role': message['role'] ?? 'user',
          'content': message['content'] ?? '',
        });
      }
    }

    // Add current user message
    messages.add({'role': 'user', 'content': userMessage});
    return messages;
  }

  // Personalized Affirmations Generator
  Future<String> generatePersonalizedAffirmation({
    required String userMood,
    required String currentChallenge,
    required int sobrietyDays,
    String? userGoal,
  }) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      return response.data['choices'][0]['message']['content'] as String;
    } catch (e) {
      throw Exception('Failed to generate affirmation: $e');
    }
  }

  // Gratitude Post Enhancement
  Future<String> enhanceGratitudePost({
    required String originalPost,
    required String userMood,
    bool isPublic = false,
  }) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      return response.data['choices'][0]['message']['content'] as String;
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      final content =
          (response.data['choices'][0]['message']['content'] as String).trim();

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
        if (value is List) {
          return value.map((item) => item.toString()).toList();
        }
        if (value is String && value.isNotEmpty) {
          return [value];
        }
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      return response.data['choices'][0]['message']['content'] as String;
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      return response.data['choices'][0]['message']['content'] as String;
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
          'messages': [
            {
              'role': 'system',
              'content': 'You are a trauma-informed recovery specialist.',
            },
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 200,
          'temperature': 0.6,
        },
      );

      return response.data['choices'][0]['message']['content'] as String;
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      final content =
          response.data['choices'][0]['message']['content'] as String;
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
          'messages': [
            {
              'role': 'system',
              'content': 'You are a wellness analyst for recovery support.',
            },
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 400,
          'temperature': 0.5,
        },
      );

      final content =
          response.data['choices'][0]['message']['content'] as String;

      // Parse JSON response
      try {
        // Extract JSON from response (remove any markdown formatting)
        final jsonStart = content.indexOf('{');
        final jsonEnd = content.lastIndexOf('}') + 1;
        final jsonString = content.substring(jsonStart, jsonEnd);

        // You might want to use a proper JSON parser here
        // For now, returning a simple map
        return {'analysis': content, 'raw_response': jsonString};
      } catch (e) {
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

Examples of tone:
- "Gently explore what surfaces, knowing you are safe and supported."
- "Allow memories to flow like gentle streams, each one carrying wisdom for your healing journey."
- "Trust your inner knowing as you navigate the landscape of your memories with compassion."
''';

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      return response.data['choices'][0]['message']['content'] as String;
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
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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
- Focus on themes like: healing, memory recovery, inner strength, wisdom, growth
- Keep it concise (1-2 sentences)
- Use beautiful, poetic language
- Make it feel ancient and wise
- Include an appropriate author attribution (like "Ancient Wisdom", "Recovery Sage", "Healing Oracle", etc.)

Format your response as:
QUOTE: [the inspirational quote]
AUTHOR: [the author attribution]
''';

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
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
        },
      );

      final content =
          response.data['choices'][0]['message']['content'] as String;

      // Parse the response to extract quote and author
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

      // Fallback if parsing fails
      if (quote.isEmpty) {
        quote = content.trim();
      }

      return {'quote': quote, 'author': author};
    } catch (e) {
      throw Exception('Failed to generate inspirational quote: $e');
    }
  }

  // Generate personalized sobriety steps
  Future<Map<String, dynamic>> generateSobrietySteps({
    String? userMood,
    String? recoveryStage,
    int? sobrietyDays,
  }) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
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

Return as JSON with this structure:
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

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'model': _chatModel,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a compassionate recovery coach specializing in personalized sobriety guidance. Generate practical, encouraging steps that help people on their recovery journey.',
            },
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 800,
          'temperature': 0.7,
        },
      );

      // Parse JSON response
      try {
        final jsonData = Map<String, dynamic>.from(
          response.data['choices'][0]['message']['content']
              as Map<String, dynamic>,
        );
        return jsonData;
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
              'description':
                  'Practice 3 deep breaths whenever you feel stressed',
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
              'motivationalText':
                  'Gratitude transforms what we have into enough',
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
    } catch (e) {
      throw Exception('Failed to generate sobriety steps: $e');
    }
  }

  // Test API connection
  Future<bool> testConnection() async {
    if (!isInitialized) {
      return false;
    }

    try {
      // Test with a simple chat completion request
      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'messages': [
            {'role': 'user', 'content': 'Hello'},
          ],
          'model': _chatModel,
          'max_tokens': 10,
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // General purpose method for generating responses
  Future<String> generateResponse(String prompt) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
    }

    try {
      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
          'model': _chatModel,
          'max_tokens': 150,
          'temperature': 0.7,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final content = data['choices'][0]['message']['content'];
        return content.toString().trim();
      } else {
        throw Exception('OpenAI API request failed: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating response: $e');
    }
  }

  // Vision-aware response generator: supports text + list of image URLs.
  Future<String> generateResponseWithImages({
    required String prompt,
    required List<String> imageUrls,
    int maxTokens = 200,
  }) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
    }

    if (imageUrls.isEmpty) {
      return generateResponse(prompt);
    }

    try {
      final messageContent = <Map<String, dynamic>>[
        {'type': 'text', 'text': prompt},
        ...imageUrls.map(
          (url) => {
            'type': 'image_url',
            'image_url': {'url': url},
          },
        ),
      ];

      final response = await _dio.post(
        '$_baseUrl/chat/completions',
        data: {
          'messages': [
            {'role': 'user', 'content': messageContent},
          ],
          'model': _visionModel,
          'max_tokens': maxTokens,
          'temperature': 0.7,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final content = data['choices'][0]['message']['content'];
        return content.toString().trim();
      } else {
        throw Exception('OpenAI API request failed: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating vision response: $e');
    }
  }

  /// Text-to-speech using OpenAI voices (e.g., "ember").
  Future<Uint8List> synthesizeSpeech({
    required String text,
    String voice = _ttsVoice,
    String? model,
    String format = 'wav',
  }) async {
    if (!isInitialized) {
      throw Exception(
        'OpenAI service not initialized. Please provide API key.',
      );
    }

    try {
      final response = await _dio.post<List<int>>(
        '$_baseUrl/audio/speech',
        data: {
          'model': model ?? _ttsModel,
          'input': text,
          'voice': voice,
          // OpenAI expects `response_format` (e.g., "mp3", "wav").
          'response_format': format,
        },
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'audio/$format'},
        ),
      );

      if (response.data == null) {
        throw Exception('No audio data returned from OpenAI.');
      }

      return Uint8List.fromList(response.data!);
    } catch (e) {
      if (e is DioException) {
        final status = e.response?.statusCode;
        final data = e.response?.data;
        throw Exception(
          'Failed to synthesize speech (status: $status, voice: $voice): $data',
        );
      }
      throw Exception('Failed to synthesize speech: $e');
    }
  }

  /// Uses OpenAI transcription to detect whether the provided audio clip
  /// contains speech. Returns the transcript when detected, or null otherwise.
  Future<String?> detectSpeechActivity(File audioFile, {String? model}) async {
    if (!isInitialized) {
      print('OpenAI service not initialized; skipping VAD.');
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

      final response = await _dio.post(
        '$_baseUrl/audio/transcriptions',
        data: formData,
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
        print('VAD transcription snippet: "$text"');
        return text;
      }

      return null;
    } on DioException catch (e) {
      print('OpenAI VAD detection failed: $e');
      final resp = e.response?.data;
      if (resp != null) {
        if (resp is Map || resp is List) {
          print('OpenAI VAD error payload: $resp');
        } else {
          print('OpenAI VAD error payload (raw ${resp.runtimeType}): $resp');
        }
      }
      return null;
    } catch (e) {
      print('OpenAI VAD detection failed: $e');
      return null;
    }
  }
}
