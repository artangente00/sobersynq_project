// lib/core/services/celion_vad_service.dart
//
// CelionVADService — On-Device Voice Activity Detection (Layer 1)
//
// Uses a TFLite model (Silero VAD recommended) to detect when the user
// is speaking, then emits audio clips to Layer 2 (keyword classification).
//
// If vad_model.tflite is absent or invalid the service gracefully degrades —
// the VAD threshold is never reached, so tap-to-talk mode still works.
//
// Setup:
//   1. Download Silero VAD: https://github.com/snakers4/silero-vad
//   2. Convert ONNX → TFLite (see comments in README_PHASE2.md)
//   3. Place at: assets/tflite/vad_model.tflite

import 'dart:async';
import 'dart:typed_data';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class CelionVADService {
  static const int _sampleRate = 16000;
  static const int _frameSize = 512;      // ~32 ms at 16 kHz
  static const int _clipDurationMs = 2000;
  static const double _vadThreshold = 0.5;

  Interpreter? _interpreter;
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _audioSub;

  bool _isListening = false;
  bool _speechActive = false;
  List<int> _audioBuffer = [];
  DateTime? _speechStart;

  // ─── Callbacks ────────────────────────────────────────────────────────
  Function(List<int> audioClip)? onSpeechDetected;
  Function()? onSpeechStart;
  Function()? onSpeechEnd;
  Function(String error)? onError;

  bool get isListening => _isListening;

  // ─── Initialize TFLite model ──────────────────────────────────────────
  Future<bool> initialize() async {
    try {
      _interpreter =
          await Interpreter.fromAsset('assets/tflite/vad_model.tflite');
      return true;
    } catch (_) {
      // Model missing or placeholder — graceful degradation
      return false;
    }
  }

  // ─── Request mic permission ───────────────────────────────────────────
  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  // ─── Start listening (Layer 1) ────────────────────────────────────────
  Future<void> startListening() async {
    if (_isListening) return;

    final hasPermission = await requestPermission();
    if (!hasPermission) {
      onError?.call('Microphone permission denied');
      return;
    }

    if (_interpreter == null) {
      await initialize();
    }

    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
        ),
      );

      _isListening = true;
      _audioBuffer.clear();

      _audioSub = stream.listen(
        _processAudioFrame,
        onError: (e) => onError?.call('Audio stream error: $e'),
      );
    } catch (e) {
      onError?.call('Failed to start microphone: $e');
    }
  }

  // ─── Stop listening ───────────────────────────────────────────────────
  Future<void> stopListening() async {
    _isListening = false;
    _speechActive = false;
    await _audioSub?.cancel();
    _audioSub = null;
    await _recorder.stop();
    _audioBuffer.clear();
  }

  // ─── Process each audio frame through VAD model ───────────────────────
  void _processAudioFrame(Uint8List rawBytes) {
    if (!_isListening) return;

    final samples = _bytesToInt16(rawBytes);
    _audioBuffer.addAll(samples);

    while (_audioBuffer.length >= _frameSize) {
      final frame = _audioBuffer.sublist(0, _frameSize);
      _audioBuffer = _audioBuffer.sublist(_frameSize);

      final confidence = _interpreter != null ? _runVAD(frame) : 0.0;

      if (confidence >= _vadThreshold) {
        if (!_speechActive) {
          _speechActive = true;
          _speechStart = DateTime.now();
          onSpeechStart?.call();
        }
      } else {
        if (_speechActive) {
          final elapsed =
              DateTime.now().difference(_speechStart!).inMilliseconds;
          if (elapsed > 300) {
            final clip = _collectClip();
            onSpeechDetected?.call(clip);
            onSpeechEnd?.call();
          }
          _speechActive = false;
          _speechStart = null;
        }
      }
    }
  }

  // ─── Run TFLite VAD inference ─────────────────────────────────────────
  double _runVAD(List<int> frame) {
    try {
      final input = Float32List(frame.length);
      for (int i = 0; i < frame.length; i++) {
        input[i] = frame[i] / 32768.0;
      }

      final inputTensor = [
        input.reshape([1, _frameSize, 1])
      ];
      final outputTensor = [Float32List(1)];

      _interpreter!.runForMultipleInputs(inputTensor, {0: outputTensor});
      return outputTensor[0][0];
    } catch (_) {
      return 0.0;
    }
  }

  // ─── Collect buffered clip for Layer 2 ───────────────────────────────
  List<int> _collectClip() {
    final maxSamples = (_sampleRate * _clipDurationMs / 1000).round();
    if (_audioBuffer.length > maxSamples) {
      return _audioBuffer.sublist(_audioBuffer.length - maxSamples);
    }
    return List.from(_audioBuffer);
  }

  // ─── Utility: raw bytes → int16 samples ──────────────────────────────
  List<int> _bytesToInt16(Uint8List bytes) {
    final samples = <int>[];
    for (int i = 0; i < bytes.length - 1; i += 2) {
      int sample = bytes[i] | (bytes[i + 1] << 8);
      if (sample > 32767) sample -= 65536;
      samples.add(sample);
    }
    return samples;
  }

  void dispose() {
    stopListening();
    _interpreter?.close();
    _interpreter = null;
  }
}
