import 'dart:math';
import '../models/wearable_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// BaselineCalculator
//
// Builds and maintains a personal baseline for each signal type using a
// rolling 14-day window of the user's own historical data.
// ─────────────────────────────────────────────────────────────────────────────

class BaselineCalculator {
  static const int _windowDays = 14;
  static const int _minSamplesRequired = 5;

  static UserBaseline? calculate({
    required String userId,
    required SignalType signalType,
    required List<RawReading> readings,
  }) {
    final windowStart =
        DateTime.now().subtract(const Duration(days: _windowDays));

    final relevant = readings
        .where((r) => r.type == signalType && r.timestamp.isAfter(windowStart))
        .map((r) => r.value)
        .toList();

    if (relevant.length < _minSamplesRequired) return null;

    final mean = _mean(relevant);
    final stdDev = _stdDev(relevant, mean);
    final min = relevant.reduce((a, b) => a < b ? a : b);
    final max = relevant.reduce((a, b) => a > b ? a : b);

    return UserBaseline(
      userId: userId,
      signalType: signalType,
      mean: mean,
      stdDev: stdDev,
      min: min,
      max: max,
      sampleCount: relevant.length,
      lastUpdated: DateTime.now(),
      windowStart: windowStart,
    );
  }

  static Map<SignalType, UserBaseline> calculateAll({
    required String userId,
    required List<RawReading> readings,
  }) {
    final baselines = <SignalType, UserBaseline>{};
    for (final type in SignalType.values) {
      final baseline =
          calculate(userId: userId, signalType: type, readings: readings);
      if (baseline != null) baselines[type] = baseline;
    }
    return baselines;
  }

  static UserBaseline? updateBaseline({
    required UserBaseline existing,
    required List<double> newValues,
  }) {
    if (newValues.isEmpty) return existing;

    double mean = existing.mean;
    double m2 = pow(existing.stdDev, 2) * (existing.sampleCount - 1);
    int count = existing.sampleCount;

    for (final value in newValues) {
      count++;
      final delta = value - mean;
      mean += delta / count;
      final delta2 = value - mean;
      m2 += delta * delta2;
    }

    final variance = count > 1 ? m2 / (count - 1) : 0.0;
    final stdDev = sqrt(variance);

    return UserBaseline(
      userId: existing.userId,
      signalType: existing.signalType,
      mean: mean,
      stdDev: stdDev,
      min: existing.min,
      max: existing.max,
      sampleCount: count,
      lastUpdated: DateTime.now(),
      windowStart: existing.windowStart,
    );
  }

  static List<SignalEvent> processReadings({
    required String userId,
    required List<RawReading> readings,
    required Map<SignalType, UserBaseline> baselines,
  }) {
    final events = <SignalEvent>[];

    for (final reading in readings) {
      final baseline = baselines[reading.type];
      if (baseline == null) continue;

      final delta = baseline.deviationFrom(reading.value);
      final severity = baseline.severityFor(reading.value);

      if (severity != null) {
        events.add(SignalEvent(
          id: _generateId(userId, reading),
          userId: userId,
          type: reading.type,
          rawValue: reading.value,
          deltaFromBaseline: delta,
          severity: severity,
          source: reading.source,
          timestamp: reading.timestamp,
        ));
      }
    }

    return events;
  }

  static double calculatePreRelapseRisk({
    required List<SignalEvent> recentEvents,
    int windowDays = 7,
  }) {
    if (recentEvents.isEmpty) return 0.0;

    final cutoff = DateTime.now().subtract(Duration(days: windowDays));
    final window =
        recentEvents.where((e) => e.timestamp.isAfter(cutoff)).toList();

    if (window.isEmpty) return 0.0;

    double score = 0.0;

    for (final event in window) {
      final baseWeight = event.severity?.weight ?? 0.0;
      final signalWeight = _signalWeight(event.type);
      score += baseWeight * signalWeight;
    }

    final uniqueTypes = window.map((e) => e.type).toSet().length;
    if (uniqueTypes >= 3) score *= 1.3;
    if (uniqueTypes >= 5) score *= 1.5;

    final consecutiveDays = _countConsecutiveDays(window);
    if (consecutiveDays >= 3) score *= 1.2;
    if (consecutiveDays >= 5) score *= 1.4;

    return score.clamp(0.0, 10.0);
  }

  static double _signalWeight(SignalType type) {
    switch (type) {
      case SignalType.hrv:               return 2.0;
      case SignalType.sleepScore:        return 1.8;
      case SignalType.sleepDuration:     return 1.6;
      case SignalType.readinessScore:    return 1.7;
      case SignalType.heartRate:         return 1.3;
      case SignalType.stressScore:       return 1.4;
      case SignalType.bodyTemperature:   return 1.5;
      case SignalType.activityLevel:     return 1.2;
      case SignalType.sessionEngagement: return 1.5;
      case SignalType.sessionDuration:   return 1.3;
      case SignalType.spO2:              return 1.1;
      case SignalType.respiratoryRate:   return 1.0;
    }
  }

  static int _countConsecutiveDays(List<SignalEvent> events) {
    if (events.isEmpty) return 0;

    final days = events
        .map((e) =>
            DateTime(e.timestamp.year, e.timestamp.month, e.timestamp.day))
        .toSet()
        .toList()
      ..sort();

    int maxStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < days.length; i++) {
      if (days[i].difference(days[i - 1]).inDays == 1) {
        currentStreak++;
        if (currentStreak > maxStreak) maxStreak = currentStreak;
      } else {
        currentStreak = 1;
      }
    }

    return maxStreak;
  }

  static double _mean(List<double> values) =>
      values.reduce((a, b) => a + b) / values.length;

  static double _stdDev(List<double> values, double mean) {
    if (values.length < 2) return 0.0;
    final variance = values
            .map((v) => pow(v - mean, 2))
            .reduce((a, b) => a + b) /
        (values.length - 1);
    return sqrt(variance);
  }

  static String _generateId(String userId, RawReading reading) =>
      '${userId}_${reading.type.name}_${reading.timestamp.millisecondsSinceEpoch}';
}
