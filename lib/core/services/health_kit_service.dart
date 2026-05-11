import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import '../models/wearable_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HealthKitService
//
// Reads biometric data from Apple HealthKit (iOS) and
// Google Health Connect (Android) via the `health` Flutter package.
// ─────────────────────────────────────────────────────────────────────────────

class HealthKitService {
  static final Health _health = Health();
  bool _permissionsGranted = false;

  static const List<HealthDataType> _types = [
    HealthDataType.HEART_RATE,
    HealthDataType.HEART_RATE_VARIABILITY_SDNN,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_IN_BED,
    HealthDataType.STEPS,
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.RESPIRATORY_RATE,
    HealthDataType.BODY_TEMPERATURE,
  ];

  // ─── Request permissions ───────────────────────────────────────────────
  Future<bool> requestPermissions() async {
    try {
      await _health.configure();
      final permissions = _types.map((_) => HealthDataAccess.READ).toList();
      _permissionsGranted =
          await _health.requestAuthorization(_types, permissions: permissions);
      return _permissionsGranted;
    } catch (e) {
      debugPrint('[HealthKit] Permission request failed: $e');
      return false;
    }
  }

  Future<bool> hasPermissions() async {
    try {
      final result =
          await _health.hasPermissions(_types) ?? false;
      _permissionsGranted = result;
      return result;
    } catch (_) {
      return false;
    }
  }

  // ─── Fetch last 24 hours ───────────────────────────────────────────────
  Future<List<RawReading>> fetchLast24Hours() =>
      fetchLastNDays(1);

  // ─── Fetch last N days ─────────────────────────────────────────────────
  Future<List<RawReading>> fetchLastNDays(int days) async {
    if (!_permissionsGranted) {
      _permissionsGranted = await hasPermissions();
      if (!_permissionsGranted) return [];
    }

    final now = DateTime.now();
    final start = now.subtract(Duration(days: days));

    try {
      final dataPoints = await _health.getHealthDataFromTypes(
        startTime: start,
        endTime: now,
        types: _types,
      );

      return dataPoints
          .map(_toRawReading)
          .whereType<RawReading>()
          .toList();
    } catch (e) {
      debugPrint('[HealthKit] Fetch failed: $e');
      return [];
    }
  }

  // ─── Map HealthDataPoint → RawReading ─────────────────────────────────
  RawReading? _toRawReading(HealthDataPoint point) {
    final signal = _signalType(point.type);
    if (signal == null) return null;

    double value;
    final numValue = point.value;
    if (numValue is NumericHealthValue) {
      value = numValue.numericValue.toDouble();
    } else {
      return null;
    }

    // Sleep: convert minutes → hours
    if (signal == SignalType.sleepDuration) {
      value = value / 60.0;
    }

    return RawReading(
      type: signal,
      value: value,
      timestamp: point.dateFrom,
      source: _sourceDevice(point.sourceName),
    );
  }

  SignalType? _signalType(HealthDataType type) {
    switch (type) {
      case HealthDataType.HEART_RATE:
        return SignalType.heartRate;
      case HealthDataType.HEART_RATE_VARIABILITY_SDNN:
        return SignalType.hrv;
      case HealthDataType.SLEEP_ASLEEP:
      case HealthDataType.SLEEP_IN_BED:
        return SignalType.sleepDuration;
      case HealthDataType.STEPS:
        return SignalType.activityLevel;
      case HealthDataType.BLOOD_OXYGEN:
        return SignalType.spO2;
      case HealthDataType.RESPIRATORY_RATE:
        return SignalType.respiratoryRate;
      case HealthDataType.BODY_TEMPERATURE:
        return SignalType.bodyTemperature;
      default:
        return null;
    }
  }

  WearableDevice _sourceDevice(String sourceName) {
    final lower = sourceName.toLowerCase();
    if (lower.contains('watch') || lower.contains('apple')) {
      return WearableDevice.appleWatch;
    }
    if (lower.contains('fitbit')) return WearableDevice.fitbit;
    if (lower.contains('oura')) return WearableDevice.ouraRing;
    if (lower.contains('android') || lower.contains('wear')) {
      return WearableDevice.androidWear;
    }
    // On Android, unknown sources come from Health Connect — use androidWear
    if (defaultTargetPlatform == TargetPlatform.android) {
      return WearableDevice.androidWear;
    }
    return WearableDevice.appleWatch; // default for HealthKit (iOS)
  }

  Future<bool> isHealthConnectAvailable() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _health.isHealthConnectAvailable();
    } catch (_) {
      return false;
    }
  }
}
