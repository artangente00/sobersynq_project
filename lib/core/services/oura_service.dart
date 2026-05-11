import 'dart:convert';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../models/wearable_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// OuraService — Oura Ring v2 API
//
// Registration: https://cloud.ouraring.com/oauth/applications
//   Redirect URI: sobersynq://oura-callback
//   Scopes:       daily heartrate spo2 sleep personal
//
// Key resolution order:
//   1. Firebase Remote Config  (set OURA_CLIENT_ID / OURA_CLIENT_SECRET)
//   2. FlutterSecureStorage    (cached from Remote Config for offline use)
//   3. dart-define fallback    (local dev: --dart-define=OURA_CLIENT_ID=xxx)
// ─────────────────────────────────────────────────────────────────────────────

class OuraService {
  static const _redirectUri = 'sobersynq://callback';
  static const _baseUrl     = 'https://api.ouraring.com';

  static const _keyAccess    = 'oura_access_token';
  static const _keyRefresh   = 'oura_refresh_token';
  static const _keyExpiry    = 'oura_token_expiry';
  static const _secureId     = 'oura_client_id';
  static const _secureSecret = 'oura_client_secret';

  static const _storage = FlutterSecureStorage();

  String? _clientId;
  String? _clientSecret;

  // ─── Key resolution ────────────────────────────────────────────────────────

  Future<void> _resolveCredentials() async {
    if (_clientId != null && _clientId!.isNotEmpty) return;

    // 1. Firebase Remote Config
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 12),
      ));
      await rc.fetchAndActivate();
      final id     = rc.getString('OURA_CLIENT_ID');
      final secret = rc.getString('OURA_CLIENT_SECRET');
      if (id.isNotEmpty && secret.isNotEmpty) {
        _clientId     = id;
        _clientSecret = secret;
        await _storage.write(key: _secureId,     value: id);
        await _storage.write(key: _secureSecret, value: secret);
        debugPrint('[Oura] credentials source: Remote Config');
        return;
      }
    } catch (e) {
      debugPrint('[Oura] Remote Config fetch failed: $e');
    }

    // 2. Secure storage (cached from a previous Remote Config fetch)
    try {
      final id     = await _storage.read(key: _secureId);
      final secret = await _storage.read(key: _secureSecret);
      if (id != null && id.isNotEmpty && secret != null && secret.isNotEmpty) {
        _clientId     = id;
        _clientSecret = secret;
        debugPrint('[Oura] credentials source: secure storage (cached)');
        return;
      }
    } catch (_) {}

    // 3. dart-define fallback for local dev
    const envId     = String.fromEnvironment('OURA_CLIENT_ID');
    const envSecret = String.fromEnvironment('OURA_CLIENT_SECRET');
    if (envId.isNotEmpty && envSecret.isNotEmpty) {
      _clientId     = envId;
      _clientSecret = envSecret;
      await _storage.write(key: _secureId,     value: envId);
      await _storage.write(key: _secureSecret, value: envSecret);
      debugPrint('[Oura] credentials source: dart-define');
    }
  }

  Future<bool> get _isConfigured async {
    await _resolveCredentials();
    return (_clientId ?? '').isNotEmpty && (_clientSecret ?? '').isNotEmpty;
  }

  bool get isConfigured {
    // Synchronous check for UI — returns true if credentials already resolved.
    return (_clientId ?? '').isNotEmpty && (_clientSecret ?? '').isNotEmpty;
  }

  // ─── Warm up on service creation ──────────────────────────────────────────
  OuraService({FlutterSecureStorage? storage}) {
    _resolveCredentials().catchError((_) => null);
  }

  // ─── Check if connected ────────────────────────────────────────────────────
  Future<bool> isConnected() async {
    if (!await _isConfigured) return false;
    final token = await _storage.read(key: _keyAccess);
    return token != null && token.isNotEmpty;
  }

  // ─── Launch Oura OAuth flow ────────────────────────────────────────────────
  Future<void> connect() async {
    if (!await _isConfigured) {
      debugPrint('[Oura] Not configured — set OURA_CLIENT_ID in Remote Config');
      return;
    }

    final authUrl = Uri.https('cloud.ouraring.com', '/oauth/authorize', {
      'response_type': 'code',
      'client_id': _clientId!,
      'redirect_uri': _redirectUri,
      'scope': 'daily heartrate spo2 sleep personal',
      'state': 'oura',
    });

    if (await canLaunchUrl(authUrl)) {
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);
    }
  }

  // ─── Handle OAuth callback ─────────────────────────────────────────────────
  Future<bool> handleCallback(String callbackUrl) async {
    try {
      final uri  = Uri.parse(callbackUrl);
      final code = uri.queryParameters['code'];
      if (code == null) return false;

      await _resolveCredentials();
      final id     = _clientId     ?? '';
      final secret = _clientSecret ?? '';
      if (id.isEmpty || secret.isEmpty) return false;

      final response = await http.post(
        Uri.parse('https://api.ouraring.com/oauth/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type':    'authorization_code',
          'code':          code,
          'redirect_uri':  _redirectUri,
          'client_id':     id,
          'client_secret': secret,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        await _saveTokens(data);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[Oura] OAuth callback error: $e');
      return false;
    }
  }

  Future<void> disconnect() async {
    await _storage.delete(key: _keyAccess);
    await _storage.delete(key: _keyRefresh);
    await _storage.delete(key: _keyExpiry);
  }

  // ─── Fetch last N days ─────────────────────────────────────────────────────
  Future<List<RawReading>> fetchLastNDays(int days) async {
    if (!await isConnected()) return [];

    final token = await _getValidToken();
    if (token == null) return [];

    final end      = DateTime.now();
    final start    = end.subtract(Duration(days: days));
    final startStr = _fmt(start);
    final endStr   = _fmt(end);

    final readings = <RawReading>[];

    try {
      final data = await _get(
          '/v2/usercollection/daily_readiness?start_date=$startStr&end_date=$endStr',
          token);
      readings.addAll(_parseReadiness(data));
    } catch (_) {}

    try {
      final data = await _get(
          '/v2/usercollection/daily_sleep?start_date=$startStr&end_date=$endStr',
          token);
      readings.addAll(_parseSleep(data));
    } catch (_) {}

    try {
      final data = await _get(
          '/v2/usercollection/heartrate?start_datetime=${startStr}T00:00:00&end_datetime=${endStr}T23:59:59',
          token);
      readings.addAll(_parseHeartRate(data));
    } catch (_) {}

    try {
      final data = await _get(
          '/v2/usercollection/spo2?start_date=$startStr&end_date=$endStr',
          token);
      readings.addAll(_parseSpo2(data));
    } catch (_) {}

    return readings;
  }

  // ─── HTTP helper ───────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> _get(String path, String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl$path'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 401) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        final newToken = await _storage.read(key: _keyAccess) ?? '';
        final retry = await http.get(
          Uri.parse('$_baseUrl$path'),
          headers: {'Authorization': 'Bearer $newToken'},
        );
        if (retry.statusCode == 200) {
          return jsonDecode(retry.body) as Map<String, dynamic>;
        }
      }
      throw Exception('Oura auth expired');
    }

    if (response.statusCode != 200) {
      throw Exception('Oura API error ${response.statusCode}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ─── Token management ──────────────────────────────────────────────────────
  Future<String?> _getValidToken() async {
    final expiry = await _storage.read(key: _keyExpiry);
    if (expiry != null) {
      final expiryTime = DateTime.parse(expiry);
      if (DateTime.now()
          .isAfter(expiryTime.subtract(const Duration(minutes: 5)))) {
        final refreshed = await _refreshToken();
        if (!refreshed) return null;
      }
    }
    return _storage.read(key: _keyAccess);
  }

  Future<bool> _refreshToken() async {
    final refresh = await _storage.read(key: _keyRefresh);
    if (refresh == null) return false;

    await _resolveCredentials();
    final id     = _clientId     ?? '';
    final secret = _clientSecret ?? '';
    if (id.isEmpty || secret.isEmpty) return false;

    try {
      final response = await http.post(
        Uri.parse('https://api.ouraring.com/oauth/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type':    'refresh_token',
          'refresh_token': refresh,
          'client_id':     id,
          'client_secret': secret,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        await _saveTokens(data);
        return true;
      }
    } catch (e) {
      debugPrint('[Oura] Token refresh failed: $e');
    }
    return false;
  }

  Future<void> _saveTokens(Map<String, dynamic> data) async {
    await _storage.write(
        key: _keyAccess, value: data['access_token'] as String);
    if (data['refresh_token'] != null) {
      await _storage.write(
          key: _keyRefresh, value: data['refresh_token'] as String);
    }
    final expiry = DateTime.now()
        .add(Duration(seconds: (data['expires_in'] as int? ?? 86400)));
    await _storage.write(key: _keyExpiry, value: expiry.toIso8601String());
  }

  // ─── Response parsers ──────────────────────────────────────────────────────
  List<RawReading> _parseReadiness(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final items    = data['data'] as List? ?? [];
    for (final item in items) {
      final dateStr = item['day'] as String?;
      final score   = item['score'] as int?;
      if (dateStr == null || score == null) continue;
      readings.add(RawReading(
        type: SignalType.readinessScore,
        value: score.toDouble(),
        timestamp: DateTime.tryParse(dateStr) ?? DateTime.now(),
        source: WearableDevice.ouraRing,
      ));
      final contributors = item['contributors'] as Map<String, dynamic>?;
      final hrv          = contributors?['hrv_balance'] as int?;
      if (hrv != null) {
        readings.add(RawReading(
          type: SignalType.hrv,
          value: hrv.toDouble(),
          timestamp: DateTime.tryParse(dateStr) ?? DateTime.now(),
          source: WearableDevice.ouraRing,
        ));
      }
    }
    return readings;
  }

  List<RawReading> _parseSleep(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final items    = data['data'] as List? ?? [];
    for (final item in items) {
      final dateStr = item['day'] as String?;
      if (dateStr == null) continue;
      final date = DateTime.tryParse(dateStr) ?? DateTime.now();

      final score = item['score'] as int?;
      if (score != null) {
        readings.add(RawReading(
          type: SignalType.sleepScore,
          value: score.toDouble(),
          timestamp: date,
          source: WearableDevice.ouraRing,
        ));
      }

      final totalSleepSec = item['contributors']?['total_sleep'] as int?;
      if (totalSleepSec != null) {
        readings.add(RawReading(
          type: SignalType.sleepDuration,
          value: totalSleepSec / 3600.0,
          timestamp: date,
          source: WearableDevice.ouraRing,
        ));
      }
    }
    return readings;
  }

  List<RawReading> _parseHeartRate(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final items    = data['data'] as List? ?? [];
    for (final item in items) {
      final tsStr = item['timestamp'] as String?;
      final bpm   = item['bpm'] as int?;
      if (tsStr == null || bpm == null) continue;
      readings.add(RawReading(
        type: SignalType.heartRate,
        value: bpm.toDouble(),
        timestamp: DateTime.tryParse(tsStr) ?? DateTime.now(),
        source: WearableDevice.ouraRing,
      ));
    }
    return readings;
  }

  List<RawReading> _parseSpo2(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final items    = data['data'] as List? ?? [];
    for (final item in items) {
      final dateStr = item['day'] as String?;
      final avg     = item['spo2_percentage']?['average'] as num?;
      if (dateStr == null || avg == null) continue;
      readings.add(RawReading(
        type: SignalType.spO2,
        value: avg.toDouble(),
        timestamp: DateTime.tryParse(dateStr) ?? DateTime.now(),
        source: WearableDevice.ouraRing,
      ));
    }
    return readings;
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
