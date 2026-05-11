import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';

import 'realtime_token_service.dart';
import '../../../../core/services/grok_service.dart';

/// Minimal client for xAI (Grok) Realtime API (text-in / text-out).
/// We keep a single WebSocket alive and send response.create messages.
class RealtimeOracleService extends GetxService {
  final RealtimeTokenService _tokenService = Get.find<RealtimeTokenService>();

  WebSocketChannel? _channel;
  Completer<void>? _connectCompleter;
  Object? _lastConnectError;
  Stream<dynamic>? _broadcastStream;

  bool get isConnected => _channel != null;

  /// Fully closes the realtime websocket so the next `ensureConnected()` creates
  /// a fresh server-side conversation context (important when starting a new chat
  /// session in-app).
  Future<void> resetConnection() async {
    final ch = _channel;
    _broadcastStream = null;
    _channel = null;
    if (ch == null) return;
    try {
      await ch.sink.close();
    } catch (_) {}
  }

  Future<void> ensureConnected() async {
    if (_channel != null) return;
    if (_connectCompleter != null) {
      // Another call is already in progress — wait for it to finish, then
      // check whether it succeeded. Using completeError() on the completer
      // would cause an unhandled-exception report if nobody else is listening,
      // so we complete normally and propagate the error here instead.
      await _connectCompleter!.future;
      if (_channel == null) {
        throw _lastConnectError ?? Exception('Realtime connection failed');
      }
      return;
    }
    _connectCompleter = Completer<void>();
    _lastConnectError = null;
    try {
      // Fetch ephemeral token from gateway — no client-side API key.
      final creds = await _tokenService.fetchCredentials();
      final endpoint = _normalizeRealtimeEndpoint(creds.endpoint);
      final ch = IOWebSocketChannel.connect(
        endpoint,
        headers: creds.headers,
      );
      await ch.ready;
      _channel = ch;
      _touchBroadcastStream();
      _connectCompleter!.complete();
    } catch (e) {
      _lastConnectError = e;
      final ch = _channel;
      _channel = null;
      _broadcastStream = null;
      try {
        await ch?.sink.close();
      } catch (_) {}
      // Complete normally so the future never errors — concurrent callers
      // will see _channel == null and throw _lastConnectError above.
      _connectCompleter!.complete();
      rethrow;
    } finally {
      _connectCompleter = null;
    }
  }

  /// Streams assistant text deltas for a single user message.
  Stream<String> streamResponse(String userText) async* {
    await ensureConnected();
    final events = stream;
    final startedResponseIds = <String>{};

    // Send request
    _channel!.sink.add(
      jsonEncode({
        'type': 'response.create',
        'response': {
          'model': Get.find<GrokService>().chatModel,
          'messages': [
            {
              'role': 'user',
              'content': [
                {'type': 'input_text', 'text': userText},
              ],
            },
          ],
        },
      }),
    );

    await for (final raw in events) {
      final data = _tryDecode(raw);
      if (data == null) continue;
      final type = data['type']?.toString() ?? '';
      if (type == 'response.created') {
        final id = data['response']?['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          startedResponseIds.add(id);
        }
      } else if (type == 'response.output_text.delta') {
        final id = data['response_id']?.toString() ?? '';
        if (startedResponseIds.isNotEmpty &&
            id.isNotEmpty &&
            !startedResponseIds.contains(id)) {
          continue;
        }
        final delta = data['delta']?.toString() ?? '';
        if (delta.isNotEmpty) yield delta;
      } else if (type == 'response.output_text.done') {
        // Optional marker event; final completion is handled by response.done.
        continue;
      } else if (type == 'response.done' || type == 'response.completed') {
        final id =
            data['response']?['id']?.toString() ??
            data['response_id']?.toString() ??
            '';
        if (id.isEmpty ||
            startedResponseIds.isEmpty ||
            startedResponseIds.contains(id)) {
          break;
        }
      } else if (type == 'error' || type == 'response.error') {
        final msg =
            data['error']?['message']?.toString() ??
            data['message']?.toString() ??
            'Realtime error';
        throw Exception(msg);
      }
    }
  }

  Map<String, dynamic>? _tryDecode(dynamic raw) {
    return tryDecode(raw);
  }

  Map<String, dynamic>? tryDecode(dynamic raw) {
    try {
      if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
      if (raw is List<int>) {
        return jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  @override
  void onClose() {
    _broadcastStream = null;
    _channel?.sink.close();
    super.onClose();
  }

  void send(Map<String, dynamic> msg) {
    if (_channel == null) return;
    _channel!.sink.add(jsonEncode(msg));
  }

  Stream<dynamic> get stream => _broadcastStream ?? const Stream.empty();

  void _touchBroadcastStream() {
    final base = _channel?.stream;
    if (base == null) return;
    _broadcastStream = base.asBroadcastStream(onCancel: (_) {});
  }


  Uri _normalizeRealtimeEndpoint(String endpoint) {
    final raw = endpoint.trim();
    final uri = Uri.parse(raw);
    if (uri.scheme == 'wss' || uri.scheme == 'ws') return uri;
    if (uri.scheme == 'https') {
      return uri.replace(scheme: 'wss', fragment: '');
    }
    if (uri.scheme == 'http') {
      return uri.replace(scheme: 'ws', fragment: '');
    }
    return uri.replace(fragment: '');
  }
}