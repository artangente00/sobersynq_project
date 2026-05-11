import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class RealtimeCredentials {
  final String endpoint;
  final Map<String, String> headers;

  const RealtimeCredentials({required this.endpoint, required this.headers});
}

class RealtimeTokenService extends GetxService {
  static const String _gatewayUrlEnv = String.fromEnvironment(
    'REALTIME_GATEWAY_URL',
    defaultValue: '',
  );
  final RxBool isFetching = false.obs;

  Future<RealtimeCredentials> fetchCredentials() async {
    // Prefer env; fallback to the deployed function URL.
    final raw = _gatewayUrlEnv.isNotEmpty
        ? _gatewayUrlEnv
        : 'https://us-central1-sober-synq.cloudfunctions.net/realtimeToken';

    // Normalize to avoid accidental double-paths (e.g., /realtimeToken/realtime-token).
    var gateway = raw.trim();
    if (gateway.endsWith('/')) gateway = gateway.substring(0, gateway.length - 1);
    gateway = gateway.replaceAll(RegExp(r'/realtime-token$'), '');
    gateway = gateway.replaceAll(RegExp(r'/realtimeToken$'), '');

    final uri = Uri.parse('$gateway/realtimeToken');

    try {
      isFetching.value = true;
      print('[RealtimeTokenService] Fetching credentials from $gateway');
      final response = await http.post(uri);
      if (response.statusCode != 200) {
        print(
          '[RealtimeTokenService] Gateway error ${response.statusCode}: ${response.body}',
        );
        throw Exception(
          'Gateway responded with ${response.statusCode}: ${response.body}',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final endpoint = data['endpoint']?.toString();
      if (endpoint == null || endpoint.isEmpty) {
        throw Exception('Realtime gateway response missing endpoint field.');
      }
      final token = data['token']?.toString();
      final beta = data['beta']?.toString() ?? 'realtime=v1';

      if (token == null || token.isEmpty) {
        throw Exception('Realtime gateway response missing token field.');
      }

      return RealtimeCredentials(
        endpoint: endpoint,
        headers: {
          'Authorization': 'Bearer $token',
          'OpenAI-Beta': beta,
          'Content-Type': 'application/json',
        },
      );
    } catch (e) {
      print('[RealtimeTokenService] Failed to fetch credentials: $e');
      rethrow;
    } finally {
      isFetching.value = false;
    }
  }
}
