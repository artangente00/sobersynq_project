// lib/core/services/google_tts_service.dart
//
// GoogleTTSService — GCP Journey Text-to-Speech
//
// Key resolution order (no key ever lives in source code):
//   1. Firebase Remote Config  (fetched at runtime — set once in Firebase Console)
//   2. FlutterSecureStorage    (cached from Remote Config for offline / fast startup)
//   3. dart-define GCP_API_KEY (build-time fallback for local dev without Remote Config)
//
// To set the key: Firebase Console → Remote Config → Add parameter "GCP_API_KEY"

import 'dart:convert';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../models/celion_models.dart';

class GoogleTTSService extends GetxService {
  static const _gcpTtsUrl =
      'https://texttospeech.googleapis.com/v1/text:synthesize';
  static const _secureKey = 'gcp_api_key';
  static const _storage = FlutterSecureStorage();

  String? _apiKey;

  @override
  void onInit() {
    super.onInit();
    _warmUpKey();
  }

  // Pre-fetch key on startup so the first TTS call is fast.
  void _warmUpKey() => _resolveApiKey().catchError((_) => null);

  Future<String?> _resolveApiKey() async {
    if (_apiKey != null && _apiKey!.isNotEmpty) return _apiKey;

    // 1. Firebase Remote Config — authoritative source for all platforms.
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 12),
      ));
      await rc.fetchAndActivate();
      final rcKey = rc.getString('GCP_API_KEY');
      if (rcKey.isNotEmpty) {
        _apiKey = rcKey;
        await _storage.write(key: _secureKey, value: rcKey);
        debugPrint('[GoogleTTS] key source: Remote Config');
        return _apiKey;
      }
    } catch (e) {
      debugPrint('[GoogleTTS] Remote Config fetch failed: $e');
    }

    // 2. Secure storage — cached from a previous Remote Config fetch.
    try {
      final stored = await _storage.read(key: _secureKey);
      if (stored != null && stored.isNotEmpty) {
        _apiKey = stored;
        debugPrint('[GoogleTTS] key source: secure storage (cached)');
        return _apiKey;
      }
    } catch (_) {}

    // 3. Dart-define — local dev fallback when Remote Config is not yet set up.
    const envKey = String.fromEnvironment('GCP_API_KEY');
    if (envKey.isNotEmpty) {
      _apiKey = envKey;
      await _storage.write(key: _secureKey, value: envKey);
      debugPrint('[GoogleTTS] key source: dart-define');
      return _apiKey;
    }

    return null;
  }

  // ─── Synthesize text to WAV ───────────────────────────────────────────
  Future<TTSResult?> synthesize({
    required String text,
    required CelionMode mode,
    String voiceName = 'en-US-Journey-D',
  }) async {
    if (text.trim().isEmpty) return null;

    final apiKey = await _resolveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      debugPrint('[GoogleTTS] No API key available');
      return null;
    }

    // Journey voices handle prosody internally — rate is the only lever.
    final speakingRate = mode == CelionMode.direct ? 1.08 : 0.90;

    final payload = <String, dynamic>{
      'input': {'text': text.trim()},
      'voice': {
        'languageCode': 'en-US',
        'name': voiceName,
      },
      'audioConfig': {
        'audioEncoding': 'LINEAR16',
        'sampleRateHertz': 24000,
        'speakingRate': speakingRate,
        'effectsProfileId': ['headphone-class-device'],
      },
    };

    try {
      final response = await http.post(
        Uri.parse('$_gcpTtsUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        debugPrint(
            '[GoogleTTS] error ${response.statusCode}: ${response.body}');
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final audioContent = data['audioContent']?.toString() ?? '';
      if (audioContent.isEmpty) return null;

      return TTSResult(
          wavBytes: base64Decode(audioContent), wordTimings: const []);
    } catch (e) {
      debugPrint('[GoogleTTS] synthesize error: $e');
      return null;
    }
  }
}
