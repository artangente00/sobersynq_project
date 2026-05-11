import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:sound_stream/sound_stream.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Lightweight audio engine for GPT Voice–style realtime flow.
/// - Captures microphone PCM16 chunks via [RecorderStream].
/// - Plays arbitrary PCM16 chunks via [PlayerStream].
/// - Provides broadcast streams for wiring to OpenAI Realtime.
class AudioService {
  final RecorderStream _recorder = RecorderStream();
  final PlayerStream _player = PlayerStream();

  final StreamController<Uint8List> _micStreamController =
      StreamController<Uint8List>.broadcast();
  final StreamController<Uint8List> _speakerController =
      StreamController<Uint8List>();

  bool _isRecording = false;
  bool _isPlaying = false;

  /// Stream of mic frames (pcm16) that can be sent to OpenAI.
  Stream<Uint8List> get micStream => _micStreamController.stream;

  /// Sink that the realtime engine writes PCM frames into for playback.
  StreamSink<Uint8List> get speakerSink => _speakerController.sink;

  Future<void> init() async {
    await _recorder.initialize(sampleRate: 16000);
    await _player.initialize(sampleRate: 16000);

    _speakerController.stream.listen((chunk) {
      if (!_isPlaying) {
        _isPlaying = true;
        _player.start();
      }
      _player.writeChunk(chunk);
    });
  }

  Future<void> startMic() async {
    if (_isRecording) return;
    await _recorder.start();
    _isRecording = true;
    _recorder.audioStream.listen((pcm) {
      if (pcm.isEmpty) return;
      _micStreamController.add(pcm);
    });
  }

  Future<void> stopMic() async {
    if (!_isRecording) return;
    await _recorder.stop();
    _isRecording = false;
  }

  Future<void> stopPlayback() async {
    if (!_isPlaying) return;
    await _player.stop();
    _isPlaying = false;
  }

  Future<void> dispose() async {
    await _recorder.stop();
    await _player.stop();
    _recorder.dispose();
    _player.dispose();
    await _micStreamController.close();
    await _speakerController.close();
  }
}

/// Helper that wires the [AudioService] to OpenAI Realtime.
/// Streams mic PCM → websocket and routes incoming audio tokens to the speaker.
class RealtimeVoiceEngine {
  final AudioService audioService;
  final WebSocketChannel Function() connect;
  final void Function(String transcription)? onPartialTranscript;

  WebSocketChannel? _channel;
  StreamSubscription<Uint8List>? _micSubscription;
  StreamSubscription<dynamic>? _websocketSubscription;

  RealtimeVoiceEngine({
    required this.audioService,
    required this.connect,
    this.onPartialTranscript,
  });

  Future<void> start() async {
    _channel = connect();
    _websocketSubscription = _channel?.stream.listen(_handleMessage);

    _micSubscription = audioService.micStream.listen((pcm) {
      _sendAudioChunk(pcm);
    });
  }

  void stop() {
    _micSubscription?.cancel();
    _websocketSubscription?.cancel();
    _channel?.sink.close();
    _channel = null;
  }

  void _sendAudioChunk(Uint8List pcm) {
    final payload = {
      'type': 'input_audio_buffer.append',
      'audio': base64Encode(pcm),
    };
    _channel?.sink.add(jsonEncode(payload));
  }

  void commitTurn() {
    _channel?.sink.add(jsonEncode({'type': 'input_audio_buffer.commit'}));
    _channel?.sink.add(
      jsonEncode({
        'type': 'response.create',
        'response': {
          'modalities': ['audio', 'text'],
        },
      }),
    );
  }

  void _handleMessage(dynamic message) {
    final data = _decode(message);
    if (data == null) return;
    final type = data['type']?.toString() ?? '';

    if (type == 'response.audio.delta') {
      final audio = data['delta']?.toString();
      if (audio != null) {
        final bytes = base64Decode(audio);
        audioService.speakerSink.add(bytes);
      }
    } else if (type == 'response.output_text.delta') {
      final text = data['delta']?.toString();
      if (text != null && text.isNotEmpty) {
        onPartialTranscript?.call(text);
      }
    }
  }

  Map<String, dynamic>? _decode(dynamic message) {
    try {
      if (message is String) return jsonDecode(message) as Map<String, dynamic>;
      if (message is List<int>) {
        return jsonDecode(utf8.decode(message)) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }
}
