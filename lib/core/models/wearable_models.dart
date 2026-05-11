import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Wearable Data Models — Phase 3
//
// Privacy-first design:
//   - Raw continuous streams are NEVER stored
//   - Only delta signals (deviation from personal baseline) are stored
//   - No GPS coordinates — only anonymized zone proximity flags
//   - Journal text stays on device — only NLP scores transmitted
// ─────────────────────────────────────────────────────────────────────────────

// ─── Supported Device Types ───────────────────────────────────────────────
enum WearableDevice {
  appleWatch,
  fitbit,
  ouraRing,
  androidWear,
  none;

  String get displayName {
    switch (this) {
      case WearableDevice.appleWatch:  return 'Apple Watch';
      case WearableDevice.fitbit:      return 'Fitbit';
      case WearableDevice.ouraRing:    return 'Oura Ring';
      case WearableDevice.androidWear: return 'Android Wearable';
      case WearableDevice.none:        return 'No Device';
    }
  }

  String get icon {
    switch (this) {
      case WearableDevice.appleWatch:  return '⌚';
      case WearableDevice.fitbit:      return '📊';
      case WearableDevice.ouraRing:    return '💍';
      case WearableDevice.androidWear: return '⌚';
      case WearableDevice.none:        return '—';
    }
  }
}

// ─── Signal Types ─────────────────────────────────────────────────────────
enum SignalType {
  hrv,               // Heart rate variability (ms)
  heartRate,         // BPM
  sleepScore,        // 0–100
  sleepDuration,     // Hours
  readinessScore,    // 0–100 (Oura)
  stressScore,       // 0–100 (Fitbit)
  activityLevel,     // Steps / active minutes
  bodyTemperature,   // Delta from baseline (°C)
  spO2,              // Blood oxygen %
  respiratoryRate,   // Breaths/min
  sessionEngagement, // App session frequency delta
  sessionDuration;   // App session length delta

  String get displayName {
    switch (this) {
      case SignalType.hrv:               return 'HRV';
      case SignalType.heartRate:         return 'Heart Rate';
      case SignalType.sleepScore:        return 'Sleep Score';
      case SignalType.sleepDuration:     return 'Sleep Duration';
      case SignalType.readinessScore:    return 'Readiness';
      case SignalType.stressScore:       return 'Stress';
      case SignalType.activityLevel:     return 'Activity';
      case SignalType.bodyTemperature:   return 'Temperature';
      case SignalType.spO2:              return 'SpO₂';
      case SignalType.respiratoryRate:   return 'Respiratory Rate';
      case SignalType.sessionEngagement: return 'App Engagement';
      case SignalType.sessionDuration:   return 'Session Duration';
    }
  }

  String get unit {
    switch (this) {
      case SignalType.hrv:               return 'ms';
      case SignalType.heartRate:         return 'bpm';
      case SignalType.sleepScore:        return '/100';
      case SignalType.sleepDuration:     return 'hrs';
      case SignalType.readinessScore:    return '/100';
      case SignalType.stressScore:       return '/100';
      case SignalType.activityLevel:     return 'steps';
      case SignalType.bodyTemperature:   return '°C Δ';
      case SignalType.spO2:              return '%';
      case SignalType.respiratoryRate:   return 'brpm';
      case SignalType.sessionEngagement: return 'Δ%';
      case SignalType.sessionDuration:   return 'Δ%';
    }
  }

  bool get higherIsBetter {
    switch (this) {
      case SignalType.hrv:
      case SignalType.sleepScore:
      case SignalType.sleepDuration:
      case SignalType.readinessScore:
      case SignalType.activityLevel:
      case SignalType.spO2:
        return true;
      case SignalType.heartRate:
      case SignalType.stressScore:
      case SignalType.bodyTemperature:
      case SignalType.respiratoryRate:
      case SignalType.sessionEngagement:
      case SignalType.sessionDuration:
        return false;
    }
  }
}

// ─── Anomaly Severity ─────────────────────────────────────────────────────
enum AnomalySeverity {
  mild,     // 1–1.5 SD from baseline
  moderate, // 1.5–2.5 SD
  severe;   // >2.5 SD

  String get label {
    switch (this) {
      case AnomalySeverity.mild:     return 'Mild';
      case AnomalySeverity.moderate: return 'Moderate';
      case AnomalySeverity.severe:   return 'Significant';
    }
  }

  double get weight {
    switch (this) {
      case AnomalySeverity.mild:     return 1.0;
      case AnomalySeverity.moderate: return 2.5;
      case AnomalySeverity.severe:   return 5.0;
    }
  }
}

// ─── Raw Reading (never stored to cloud) ─────────────────────────────────
class RawReading {
  final SignalType type;
  final double value;
  final DateTime timestamp;
  final WearableDevice source;

  const RawReading({
    required this.type,
    required this.value,
    required this.timestamp,
    required this.source,
  });
}

// ─── User Baseline ─────────────────────────────────────────────────────────
class UserBaseline extends Equatable {
  final String userId;
  final SignalType signalType;
  final double mean;
  final double stdDev;
  final double min;
  final double max;
  final int sampleCount;
  final DateTime lastUpdated;
  final DateTime windowStart;

  const UserBaseline({
    required this.userId,
    required this.signalType,
    required this.mean,
    required this.stdDev,
    required this.min,
    required this.max,
    required this.sampleCount,
    required this.lastUpdated,
    required this.windowStart,
  });

  double deviationFrom(double value) {
    if (stdDev == 0) return 0;
    return (value - mean) / stdDev;
  }

  bool isAnomalous(double value) => deviationFrom(value).abs() > 1.0;

  AnomalySeverity? severityFor(double value) {
    final sd = deviationFrom(value).abs();
    if (sd < 1.0) return null;
    if (sd < 1.5) return AnomalySeverity.mild;
    if (sd < 2.5) return AnomalySeverity.moderate;
    return AnomalySeverity.severe;
  }

  Map<String, dynamic> toFirestore() => {
    'signalType': signalType.name,
    'mean': mean,
    'stdDev': stdDev,
    'min': min,
    'max': max,
    'sampleCount': sampleCount,
    'lastUpdated': Timestamp.fromDate(lastUpdated),
    'windowStart': Timestamp.fromDate(windowStart),
  };

  static DateTime _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    return DateTime.parse(raw as String);
  }

  factory UserBaseline.fromFirestore(String userId, Map<String, dynamic> data) {
    return UserBaseline(
      userId: userId,
      signalType: SignalType.values.firstWhere(
        (s) => s.name == data['signalType'],
        orElse: () => SignalType.hrv,
      ),
      mean: (data['mean'] as num).toDouble(),
      stdDev: (data['stdDev'] as num).toDouble(),
      min: (data['min'] as num).toDouble(),
      max: (data['max'] as num).toDouble(),
      sampleCount: data['sampleCount'] as int,
      lastUpdated: UserBaseline._parseDate(data['lastUpdated']),
      windowStart: UserBaseline._parseDate(data['windowStart']),
    );
  }

  @override
  List<Object?> get props => [userId, signalType, mean, stdDev, lastUpdated];
}

// ─── Signal Event (what IS stored to Firestore) ───────────────────────────
class SignalEvent extends Equatable {
  final String id;
  final String userId;
  final SignalType type;
  final double rawValue;
  final double deltaFromBaseline;
  final AnomalySeverity? severity;
  final WearableDevice source;
  final DateTime timestamp;
  final bool flaggedForPattern;

  const SignalEvent({
    required this.id,
    required this.userId,
    required this.type,
    required this.rawValue,
    required this.deltaFromBaseline,
    required this.source,
    required this.timestamp,
    this.severity,
    this.flaggedForPattern = false,
  });

  bool get isAnomalous => severity != null;

  Map<String, dynamic> toFirestore() => {
    'type': type.name,
    'rawValue': rawValue,
    'deltaFromBaseline': deltaFromBaseline,
    'severity': severity?.name,
    'source': source.name,
    'timestamp': Timestamp.fromDate(timestamp),
    'flaggedForPattern': flaggedForPattern,
  };

  factory SignalEvent.fromFirestore(
      String id, String userId, Map<String, dynamic> data) {
    // Handle both Firestore Timestamp and legacy ISO-8601 strings.
    final raw = data['timestamp'];
    final ts = raw is Timestamp
        ? raw.toDate()
        : DateTime.parse(raw as String);

    return SignalEvent(
      id: id,
      userId: userId,
      type: SignalType.values.firstWhere(
        (s) => s.name == data['type'],
        orElse: () => SignalType.hrv,
      ),
      rawValue: (data['rawValue'] as num).toDouble(),
      deltaFromBaseline: (data['deltaFromBaseline'] as num).toDouble(),
      severity: data['severity'] != null
          ? AnomalySeverity.values.firstWhere(
              (s) => s.name == data['severity'],
              orElse: () => AnomalySeverity.mild,
            )
          : null,
      source: WearableDevice.values.firstWhere(
        (d) => d.name == data['source'],
        orElse: () => WearableDevice.none,
      ),
      timestamp: ts,
      flaggedForPattern: data['flaggedForPattern'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [id, userId, type, timestamp];
}

// ─── Daily Signal Summary ─────────────────────────────────────────────────
class DailySignalSummary {
  final DateTime date;
  final Map<SignalType, double> values;
  final Map<SignalType, AnomalySeverity?> severities;
  final double preRelapseRiskScore;
  final String? primaryConcern;

  const DailySignalSummary({
    required this.date,
    required this.values,
    required this.severities,
    required this.preRelapseRiskScore,
    this.primaryConcern,
  });

  bool get hasAnomaly => severities.values.any((s) => s != null);
  bool get isHighRisk => preRelapseRiskScore >= 6.0;
  bool get isModerateRisk =>
      preRelapseRiskScore >= 3.5 && preRelapseRiskScore < 6.0;
}

// ─── Wearable Connection Status ───────────────────────────────────────────
class WearableConnection {
  final WearableDevice device;
  final bool isConnected;
  final DateTime? lastSync;
  final String? errorMessage;
  final List<SignalType> availableSignals;

  const WearableConnection({
    required this.device,
    required this.isConnected,
    this.lastSync,
    this.errorMessage,
    this.availableSignals = const [],
  });

  WearableConnection copyWith({
    bool? isConnected,
    DateTime? lastSync,
    String? errorMessage,
    List<SignalType>? availableSignals,
  }) {
    return WearableConnection(
      device: device,
      isConnected: isConnected ?? this.isConnected,
      lastSync: lastSync ?? this.lastSync,
      errorMessage: errorMessage ?? this.errorMessage,
      availableSignals: availableSignals ?? this.availableSignals,
    );
  }
}
