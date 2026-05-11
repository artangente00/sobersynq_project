// lib/core/services/celion_audio_player.dart
//
// CelionAudioPlayer — WAV playback with lip-sync timing callbacks
//
// Plays TTSResult.wavBytes via audioplayers and fires onViseme(index)
// at ~60 fps so the Rive avatar can animate mouth shapes in sync.

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/celion_models.dart';

class CelionAudioPlayer {
  final AudioPlayer _player = AudioPlayer();
  Timer? _visemeTimer;
  List<WordTiming> _timings = [];
  int _startMs = 0;
  bool _playing = false;

  // ─── Callbacks ─────────────────────────────────────────────────────
  Function(int visemeIndex)? onViseme;
  VoidCallback? onPlaybackStart;
  VoidCallback? onPlaybackComplete;

  // ─── Play a TTSResult ───────────────────────────────────────────────
  Future<void> playTTSResult(TTSResult result) async {
    _stopVisemeTimer();
    _timings = result.wordTimings;
    _startMs = DateTime.now().millisecondsSinceEpoch;
    _playing = true;

    onPlaybackStart?.call();

    // Listen for completion before starting playback
    final completer = Completer<void>();
    late StreamSubscription sub;
    sub = _player.onPlayerComplete.listen((_) {
      sub.cancel();
      if (!completer.isCompleted) completer.complete();
    });

    await _player.play(BytesSource(result.wavBytes));
    _startVisemeTimer();

    completer.future.then((_) {
      _stopVisemeTimer();
      _playing = false;
      onViseme?.call(0); // reset to silence
      onPlaybackComplete?.call();
    });
  }

  // ─── Stop playback ──────────────────────────────────────────────────
  Future<void> stop() async {
    _stopVisemeTimer();
    _playing = false;
    await _player.stop();
    onViseme?.call(0);
  }

  // ─── 16 ms timer fires viseme based on elapsed playback time ────────
  void _startVisemeTimer() {
    _visemeTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!_playing || _timings.isEmpty) return;

      final elapsed = DateTime.now().millisecondsSinceEpoch - _startMs;

      // Find the word currently being spoken
      WordTiming? current;
      for (final t in _timings) {
        if (elapsed >= t.startMs && elapsed < t.startMs + t.durationMs) {
          current = t;
          break;
        }
      }

      onViseme?.call(current?.visemeIndex ?? 0);
    });
  }

  void _stopVisemeTimer() {
    _visemeTimer?.cancel();
    _visemeTimer = null;
  }

  bool get isPlaying => _playing;

  void dispose() {
    _stopVisemeTimer();
    _player.dispose();
  }
}
