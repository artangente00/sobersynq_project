// lib/core/models/celion_models.dart
import 'dart:typed_data';

// ─── Communication Mode ────────────────────────────────────────────────────
enum CelionMode {
  defaultMode,
  clinical,
  direct;

  String get displayName => switch (this) {
        CelionMode.defaultMode => 'Default',
        CelionMode.clinical => 'Clinical',
        CelionMode.direct => 'Direct',
      };

  String get promptModifier => switch (this) {
        CelionMode.defaultMode =>
          'Be warm, present, conversational. Meet the person where they are.',
        CelionMode.clinical =>
          'Use evidence-based, professional language. Reference neuroscience and clinical frameworks where appropriate.',
        CelionMode.direct =>
          'Be blunt and real. No fluff, no softening. Speak plainly.',
      };

  /// Maps to the toneMode string expected by GrokService.getOracleResponse()
  String get toneMode => switch (this) {
        CelionMode.direct => 'direct',
        _ => 'clinical',
      };
}

// ─── Message Role ─────────────────────────────────────────────────────────
enum MessageRole { user, celion }

// ─── Crisis Level ─────────────────────────────────────────────────────────
enum CrisisLevel { none, struggle, relapse, suicidal }

// ─── Message Model ────────────────────────────────────────────────────────
class CelionMessage {
  final String id;
  final String content;
  final MessageRole role;
  final DateTime timestamp;
  final CelionMode mode;

  const CelionMessage({
    required this.id,
    required this.content,
    required this.role,
    required this.timestamp,
    required this.mode,
  });
}

// ─── Guardrails ───────────────────────────────────────────────────────────
class CelionGuardrails {
  /// Returns true if the message is clearly off-topic (pre-flight check).
  static bool isOffTopic(String message) {
    final lower = message.toLowerCase().trim();

    final offTopicPatterns = [
      RegExp(r'\bweather\b'),
      RegExp(r'\btemperature\b.*\bcity\b'),
      RegExp(r'\bwhat time is it\b'),
      RegExp(r'\btime zone\b'),
      RegExp(r'\bsports score\b'),
      RegExp(r'\bwho won the game\b'),
      RegExp(r'\bcalculate\b.*\b\d+\b'),
      RegExp(r'^\d+[\s\+\-\*\/]\d+'), // math expressions
      RegExp(r'\bstock price\b'),
      RegExp(r'\brecipe for\b(?!.*sobriety|.*recovery)'),
    ];

    return offTopicPatterns.any((p) => p.hasMatch(lower));
  }

  /// Detects the crisis level from the user's message for UI response.
  static CrisisLevel detectCrisisLevel(String message) {
    final lower = message.toLowerCase();

    const highCrisisTerms = [
      'want to die',
      'kill myself',
      'end my life',
      'suicidal',
      "don't want to be here",
      'no point in living',
      'better off dead',
    ];

    const relapseCrisisTerms = [
      'i used',
      'i relapsed',
      'just used',
      "i'm using",
      "can't stop",
      'need to use',
      'about to use',
      'going to use',
    ];

    const struggleTerms = [
      'craving',
      'tempted',
      'triggered',
      'want to use',
      'thinking about using',
      "can't sleep",
      'so stressed',
      'struggling',
      'really bad day',
    ];

    if (highCrisisTerms.any((t) => lower.contains(t))) {
      return CrisisLevel.suicidal;
    }
    if (relapseCrisisTerms.any((t) => lower.contains(t))) {
      return CrisisLevel.relapse;
    }
    if (struggleTerms.any((t) => lower.contains(t))) {
      return CrisisLevel.struggle;
    }
    return CrisisLevel.none;
  }
}

// ─── Voice State ───────────────────────────────────────────────────────────
enum VoiceState { idle, standby, listening, classifying, triggered, speaking, error }

extension VoiceStateLabel on VoiceState {
  String get label => switch (this) {
        VoiceState.idle => 'Off',
        VoiceState.standby => 'Listening',
        VoiceState.listening => 'Hearing you...',
        VoiceState.classifying => 'Processing...',
        VoiceState.triggered => 'Got it',
        VoiceState.speaking => 'Celion speaking',
        VoiceState.error => 'Error',
      };

  bool get isActive => this != VoiceState.idle;
}

// ─── TTS / Lip-Sync Models ─────────────────────────────────────────────────

/// A single word's playback timing and associated viseme index (0–11).
class WordTiming {
  final String word;
  final int startMs;
  final int durationMs;
  final int visemeIndex;

  const WordTiming({
    required this.word,
    required this.startMs,
    required this.durationMs,
    required this.visemeIndex,
  });
}

/// Result from GoogleTTSService: raw WAV bytes + per-word timing data.
class TTSResult {
  final Uint8List wavBytes;
  final List<WordTiming> wordTimings;

  const TTSResult({required this.wavBytes, required this.wordTimings});
}

// ─── Keyword Detection Models ──────────────────────────────────────────────
enum KeywordTier { crisis, struggle, engagement }

class KeywordEvent {
  final KeywordTier tier;
  final String phrase;
  final DateTime timestamp;

  const KeywordEvent({
    required this.tier,
    required this.phrase,
    required this.timestamp,
  });
}
