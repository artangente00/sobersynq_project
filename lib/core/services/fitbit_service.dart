import 'dart:convert';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../models/wearable_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FitbitService — Fitbit OAuth 2.0 + REST API
//
// Registration: https://dev.fitbit.com/apps/new
//   App type:   Personal
//   Callback:   sobersynq://callback
//   Scopes:     heartrate sleep activity profile
//
// Key resolution order:
//   1. Firebase Remote Config  (set FITBIT_CLIENT_ID / FITBIT_CLIENT_SECRET)
//   2. FlutterSecureStorage    (cached from Remote Config for offline use)
//   3. dart-define fallback    (local dev: --dart-define=FITBIT_CLIENT_ID=xxx)
// ─────────────────────────────────────────────────────────────────────────────

class FitbitService {
  static const _redirectUri = 'sobersynq://callback';
  static const _baseUrl     = 'https://api.fitbit.com';

  static const _keyAccess    = 'fitbit_access_token';
  static const _keyRefresh   = 'fitbit_refresh_token';
  static const _keyExpiry    = 'fitbit_token_expiry';
  static const _secureId     = 'fitbit_client_id';
  static const _secureSecret = 'fitbit_client_secret';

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
      final id     = rc.getString('FITBIT_CLIENT_ID');
      final secret = rc.getString('FITBIT_CLIENT_SECRET');
      if (id.isNotEmpty && secret.isNotEmpty) {
        _clientId     = id;
        _clientSecret = secret;
        await _storage.write(key: _secureId,     value: id);
        await _storage.write(key: _secureSecret, value: secret);
        debugPrint('[Fitbit] credentials source: Remote Config');
        return;
      }
    } catch (e) {
      debugPrint('[Fitbit] Remote Config fetch failed: $e');
    }

    // 2. Secure storage (cached from a previous Remote Config fetch)
    try {
      final id     = await _storage.read(key: _secureId);
      final secret = await _storage.read(key: _secureSecret);
      if (id != null && id.isNotEmpty && secret != null && secret.isNotEmpty) {
        _clientId     = id;
        _clientSecret = secret;
        debugPrint('[Fitbit] credentials source: secure storage (cached)');
        return;
      }
    } catch (_) {}

    // 3. dart-define fallback for local dev
    const envId     = String.fromEnvironment('FITBIT_CLIENT_ID');
    const envSecret = String.fromEnvironment('FITBIT_CLIENT_SECRET');
    if (envId.isNotEmpty && envSecret.isNotEmpty) {
      _clientId     = envId;
      _clientSecret = envSecret;
      await _storage.write(key: _secureId,     value: envId);
      await _storage.write(key: _secureSecret, value: envSecret);
      debugPrint('[Fitbit] credentials source: dart-define');
    }
  }

  Future<bool> get _isConfigured async {
    await _resolveCredentials();
    return (_clientId ?? '').isNotEmpty && (_clientSecret ?? '').isNotEmpty;
  }

  bool get isConfigured {
    // Synchronous check for UI — returns true if credentials were already resolved.
    return (_clientId ?? '').isNotEmpty && (_clientSecret ?? '').isNotEmpty;
  }

  // ─── Warm up on service creation ──────────────────────────────────────────
  FitbitService({FlutterSecureStorage? storage}) {
    _resolveCredentials().catchError((_) => null);
  }

  // ─── Check if connected (has stored tokens) ───────────────────────────────
  Future<bool> isConnected() async {
    if (!await _isConfigured) return false;
    final token = await _storage.read(key: _keyAccess);
    return token != null && token.isNotEmpty;
  }

  // ─── Launch Fitbit OAuth flow ─────────────────────────────────────────────
  Future<void> connect() async {
    if (!await _isConfigured) {
      debugPrint('[Fitbit] Not configured — set FITBIT_CLIENT_ID in Remote Config');
      return;
    }

    final authUrl = Uri.https('www.fitbit.com', '/oauth2/authorize', {
      'response_type': 'code',
      'client_id': _clientId!,
      'redirect_uri': _redirectUri,
      'scope': 'heartrate sleep activity profile',
      'expires_in': '604800',
      'state': 'fitbit',
    });

    if (await canLaunchUrl(authUrl)) {
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);
    }
  }

  // ─── Handle OAuth callback ────────────────────────────────────────────────
  Future<bool> handleCallback(String callbackUrl) async {
    try {
      final uri = Uri.parse(callbackUrl);
      final code = uri.queryParameters['code'];
      if (code == null) return false;

      await _resolveCredentials();
      final id     = _clientId     ?? '';
      final secret = _clientSecret ?? '';
      if (id.isEmpty || secret.isEmpty) return false;

      final credentials = base64.encode(utf8.encode('$id:$secret'));

      final response = await http.post(
        Uri.parse('https://api.fitbit.com/oauth2/token'),
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'client_id': id,
          'grant_type': 'authorization_code',
          'redirect_uri': _redirectUri,
          'code': code,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        await _saveTokens(data);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[Fitbit] OAuth callback error: $e');
      return false;
    }
  }

  Future<void> disconnect() async {
    await _storage.delete(key: _keyAccess);
    await _storage.delete(key: _keyRefresh);
    await _storage.delete(key: _keyExpiry);
  }

  // ─── Fetch last N days ────────────────────────────────────────────────────
  Future<List<RawReading>> fetchToday() => fetchLastNDays(1);

  Future<List<RawReading>> fetchLastNDays(int days) async {
    if (!await isConnected()) return [];

    final token = await _getValidToken();
    if (token == null) return [];

    final readings  = <RawReading>[];
    final endDate   = DateTime.now();
    final startDate = endDate.subtract(Duration(days: days));
    final dateRange = '${_fmt(startDate)}/${_fmt(endDate)}';

    try {
      final hr = await _get('/1/user/-/activities/heart/date/$dateRange.json', token);
      readings.addAll(_parseHeartRate(hr));
    } catch (_) {}

    try {
      final sleep = await _get(
          '/1.2/user/-/sleep/date/${_fmt(startDate)}/${_fmt(endDate)}.json', token);
      readings.addAll(_parseSleep(sleep));
    } catch (_) {}

    try {
      final steps = await _get('/1/user/-/activities/steps/date/$dateRange.json', token);
      readings.addAll(_parseSteps(steps));
    } catch (_) {}

    try {
      final temp = await _get('/1/user/-/body/temp/skin/date/$dateRange.json', token);
      readings.addAll(_parseSkinTemp(temp));
    } catch (_) {}

    return readings;
  }

  // ─── HTTP helper ──────────────────────────────────────────────────────────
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
      throw Exception('Fitbit auth expired');
    }

    if (response.statusCode != 200) {
      throw Exception('Fitbit API error ${response.statusCode}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ─── Token management ─────────────────────────────────────────────────────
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
      final credentials = base64.encode(utf8.encode('$id:$secret'));

      final response = await http.post(
        Uri.parse('https://api.fitbit.com/oauth2/token'),
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refresh,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        await _saveTokens(data);
        return true;
      }
    } catch (e) {
      debugPrint('[Fitbit] Token refresh failed: $e');
    }
    return false;
  }

  Future<void> _saveTokens(Map<String, dynamic> data) async {
    await _storage.write(
        key: _keyAccess, value: data['access_token'] as String);
    await _storage.write(
        key: _keyRefresh, value: data['refresh_token'] as String);
    final expiry = DateTime.now()
        .add(Duration(seconds: (data['expires_in'] as int? ?? 28800)));
    await _storage.write(key: _keyExpiry, value: expiry.toIso8601String());
  }

  // ─── Response parsers ─────────────────────────────────────────────────────
  List<RawReading> _parseHeartRate(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final days = data['activities-heart'] as List? ?? [];
    for (final day in days) {
      final dateStr  = day['dateTime'] as String?;
      if (dateStr == null) continue;
      final date     = DateTime.tryParse(dateStr) ?? DateTime.now();
      final hrValue  = day['value']?['restingHeartRate'];
      if (hrValue != null) {
        readings.add(RawReading(
          type: SignalType.heartRate,
          value: (hrValue as num).toDouble(),
          timestamp: date,
          source: WearableDevice.fitbit,
        ));
      }
    }
    return readings;
  }

  List<RawReading> _parseSleep(Map<String, dynamic> data) {
    final readings  = <RawReading>[];
    final sleepLogs = data['sleep'] as List? ?? [];
    for (final log in sleepLogs) {
      final dateStr   = log['dateOfSleep'] as String?;
      if (dateStr == null) continue;
      final date      = DateTime.tryParse(dateStr) ?? DateTime.now();
      final minutes   = log['minutesAsleep'] as int?;
      final efficiency = log['efficiency'] as int?;
      if (minutes != null) {
        readings.add(RawReading(
          type: SignalType.sleepDuration,
          value: minutes / 60.0,
          timestamp: date,
          source: WearableDevice.fitbit,
        ));
      }
      if (efficiency != null) {
        readings.add(RawReading(
          type: SignalType.sleepScore,
          value: efficiency.toDouble(),
          timestamp: date,
          source: WearableDevice.fitbit,
        ));
      }
    }
    return readings;
  }

  List<RawReading> _parseSteps(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final days     = data['activities-steps'] as List? ?? [];
    for (final day in days) {
      final dateStr  = day['dateTime'] as String?;
      final stepsStr = day['value'] as String?;
      if (dateStr == null || stepsStr == null) continue;
      final steps = double.tryParse(stepsStr);
      if (steps == null) continue;
      readings.add(RawReading(
        type: SignalType.activityLevel,
        value: steps,
        timestamp: DateTime.tryParse(dateStr) ?? DateTime.now(),
        source: WearableDevice.fitbit,
      ));
    }
    return readings;
  }

  List<RawReading> _parseSkinTemp(Map<String, dynamic> data) {
    final readings = <RawReading>[];
    final days     = data['tempSkin'] as List? ?? [];
    for (final day in days) {
      final dateStr = day['dateTime'] as String?;
      final delta   = day['value']?['nightlyRelative'] as num?;
      if (dateStr == null || delta == null) continue;
      readings.add(RawReading(
        type: SignalType.bodyTemperature,
        value: delta.toDouble(),
        timestamp: DateTime.tryParse(dateStr) ?? DateTime.now(),
        source: WearableDevice.fitbit,
      ));
    }
    return readings;
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
