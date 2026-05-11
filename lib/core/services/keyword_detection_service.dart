// lib/core/services/keyword_detection_service.dart
//
// KeywordDetectionService — GCP Speech-to-Text Layer 2
//
// Receives short PCM audio clips from CelionVADService (Layer 1) and
// sends them to GCP STT with recovery-vocabulary speech context.
// Classifies transcription into three tiers and emits a KeywordEvent.
//
// Cost: Only fires when VAD detects real speech — no continuous streaming.
// Quota: GCP nonprofit free tier covers ~1000 users at normal usage.
//
// Env variable: --dart-define=GCP_API_KEY=AIza...
// When no key is set, processAudioClip() is a no-op.

import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/celion_models.dart';

class KeywordDetectionService {
  static const String _gcpKey =
      String.fromEnvironment('GCP_API_KEY', defaultValue: '');
  static const String _endpoint =
      'https://speech.googleapis.com/v1/speech:recognize';

  final _dio = Dio();

  Function(KeywordEvent)? onKeywordDetected;

  // ─── Keyword tier lists ───────────────────────────────────────────────
  static const List<String> _crisisKeywords = [
    'want to die',
    'end it all',
    'kill myself',
    'no reason to live',
    'suicidal',
    "don't want to be here",
    'better off dead',
    'end my life',
  ];

  static const List<String> _struggleKeywords = [
    'want to use',
    'going to drink',
    'going to use',
    'relapse',
    'just one drink',
    'fuck it',
    'need to use',
    'about to use',
    "can't stop",
    'craving so bad',
    'want to give up',
  ];

  static const List<String> _engagementKeywords = [
    'celion',
    'help me',
    'talk to me',
    'i need support',
    'struggling',
    'really bad day',
    'check in',
    'need to talk',
  ];

  // ─── Process an audio clip from VAD ──────────────────────────────────
  Future<void> processAudioClip(List<int> pcmClip) async {
    if (_gcpKey.isEmpty) return;

    try {
      final audioBytes = Uint8List.fromList(pcmClip);
      final audioBase64 = base64Encode(audioBytes);

      final allPhrases = [
        ..._crisisKeywords,
        ..._struggleKeywords,
        ..._engagementKeywords,
      ];

      final response = await _dio.post(
        '$_endpoint?key=$_gcpKey',
        data: {
          'config': {
            'encoding': 'LINEAR16',
            'sampleRateHertz': 16000,
            'languageCode': 'en-US',
            'speechContexts': [
              {
                'phrases': allPhrases,
                'boost': 15.0,
              }
            ],
          },
          'audio': {'content': audioBase64},
        },
      );

      final results = response.data['results'] as List<dynamic>? ?? [];
      if (results.isEmpty) return;

      final transcript = (results.first['alternatives'] as List<dynamic>?)
              ?.first['transcript'] as String? ??
          '';

      if (transcript.isEmpty) return;

      final event = _classify(transcript.toLowerCase());
      if (event != null) onKeywordDetected?.call(event);
    } catch (_) {
      // Silently swallow — keyword detection is best-effort
    }
  }

  // ─── Classify transcript into a KeywordEvent ─────────────────────────
  KeywordEvent? _classify(String transcript) {
    for (final phrase in _crisisKeywords) {
      if (transcript.contains(phrase)) {
        return KeywordEvent(
          tier: KeywordTier.crisis,
          phrase: phrase,
          timestamp: DateTime.now(),
        );
      }
    }
    for (final phrase in _struggleKeywords) {
      if (transcript.contains(phrase)) {
        return KeywordEvent(
          tier: KeywordTier.struggle,
          phrase: phrase,
          timestamp: DateTime.now(),
        );
      }
    }
    for (final phrase in _engagementKeywords) {
      if (transcript.contains(phrase)) {
        return KeywordEvent(
          tier: KeywordTier.engagement,
          phrase: phrase,
          timestamp: DateTime.now(),
        );
      }
    }
    return null;
  }
}
