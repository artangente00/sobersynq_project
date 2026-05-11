import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sober_synq/core/models/wearable_models.dart';
import 'package:sober_synq/core/services/baseline_calculator.dart';
import 'package:sober_synq/core/services/health_kit_service.dart';
import 'package:sober_synq/core/services/fitbit_service.dart';
import 'package:sober_synq/core/services/oura_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// SignalVaultService — central data coordinator for Phase 3.
// Orchestrates: data collection → baseline → anomaly detection → vault storage
// ─────────────────────────────────────────────────────────────────────────────

class SignalVaultService {
  final FirebaseFirestore _db;
  final HealthKitService _healthKit;
  final FitbitService? _fitbit;
  final OuraService? _oura;

  SignalVaultService({
    required HealthKitService healthKit,
    FitbitService? fitbit,
    OuraService? oura,
    FirebaseFirestore? db,
  })  : _healthKit = healthKit,
        _fitbit = fitbit,
        _oura = oura,
        _db = db ?? FirebaseFirestore.instance;

  // ─── Full sync: collect → baseline → anomalies → store ───────────────
  Future<SyncResult> performSync(String userId) async {
    final allReadings = <RawReading>[];

    try {
      if (await _healthKit.hasPermissions()) {
        final hkReadings = await _healthKit.fetchLast24Hours();
        allReadings.addAll(hkReadings);
      }
    } catch (_) {}

    try {
      if (_fitbit != null && await _fitbit!.isConnected()) {
        allReadings.addAll(await _fitbit!.fetchToday());
      }
    } catch (_) {}

    try {
      if (_oura != null && await _oura!.isConnected()) {
        allReadings.addAll(await _oura!.fetchLastNDays(1));
      }
    } catch (_) {}

    if (allReadings.isEmpty) {
      return SyncResult(eventsStored: 0, riskScore: 0, baselines: {});
    }

    final baselines = await _loadBaselines(userId);

    final newEvents = BaselineCalculator.processReadings(
      userId: userId,
      readings: allReadings,
      baselines: baselines,
    );

    if (newEvents.isNotEmpty) {
      await _storeSignalEvents(userId, newEvents);
    }

    final updatedBaselines = await _updateBaselines(
      userId: userId,
      newReadings: allReadings,
      existing: baselines,
    );

    final recentEvents = await _loadRecentEvents(userId, days: 7);
    final riskScore =
        BaselineCalculator.calculatePreRelapseRisk(recentEvents: recentEvents);

    await _storeDailyRiskScore(userId, riskScore);

    await _db
        .collection('users')
        .doc(userId)
        .update({'lastSignalSync': Timestamp.now()});

    return SyncResult(
      eventsStored: newEvents.length,
      riskScore: riskScore,
      baselines: updatedBaselines,
    );
  }

  Future<Map<SignalType, UserBaseline>> _loadBaselines(String userId) async {
    final snap = await _db
        .collection('users')
        .doc(userId)
        .collection('baselines')
        .get();

    final baselines = <SignalType, UserBaseline>{};
    for (final doc in snap.docs) {
      final baseline = UserBaseline.fromFirestore(userId, doc.data());
      baselines[baseline.signalType] = baseline;
    }
    return baselines;
  }

  Future<Map<SignalType, UserBaseline>> _updateBaselines({
    required String userId,
    required List<RawReading> newReadings,
    required Map<SignalType, UserBaseline> existing,
  }) async {
    final allHistory = <RawReading>[];

    try {
      if (await _healthKit.hasPermissions()) {
        allHistory.addAll(await _healthKit.fetchLastNDays(14));
      }
    } catch (_) {}

    try {
      if (_fitbit != null && await _fitbit!.isConnected()) {
        allHistory.addAll(await _fitbit!.fetchLastNDays(14));
      }
    } catch (_) {}

    try {
      if (_oura != null && await _oura!.isConnected()) {
        allHistory.addAll(await _oura!.fetchLastNDays(14));
      }
    } catch (_) {}

    final newBaselines = BaselineCalculator.calculateAll(
      userId: userId,
      readings: allHistory.isNotEmpty ? allHistory : newReadings,
    );

    final batch = _db.batch();
    for (final entry in newBaselines.entries) {
      final ref = _db
          .collection('users')
          .doc(userId)
          .collection('baselines')
          .doc(entry.key.name);
      batch.set(ref, entry.value.toFirestore(), SetOptions(merge: true));
    }
    await batch.commit();

    return newBaselines;
  }

  Future<void> _storeSignalEvents(
      String userId, List<SignalEvent> events) async {
    final batch = _db.batch();
    for (final event in events) {
      final ref = _db
          .collection('users')
          .doc(userId)
          .collection('signals')
          .doc(event.id);
      batch.set(ref, event.toFirestore());
    }
    await batch.commit();
  }

  Future<List<SignalEvent>> _loadRecentEvents(String userId,
      {required int days}) async {
    final cutoff = Timestamp.fromDate(
        DateTime.now().subtract(Duration(days: days)));
    final snap = await _db
        .collection('users')
        .doc(userId)
        .collection('signals')
        .where('timestamp', isGreaterThan: cutoff)
        .orderBy('timestamp', descending: true)
        .limit(200)
        .get();

    return snap.docs
        .map((doc) => SignalEvent.fromFirestore(doc.id, userId, doc.data()))
        .toList();
  }

  Future<void> _storeDailyRiskScore(String userId, double score) async {
    final today = DateTime.now();
    final key =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    await _db
        .collection('users')
        .doc(userId)
        .collection('riskScores')
        .doc(key)
        .set({
      'score': score,
      'date': key,
      'timestamp': Timestamp.fromDate(today),
      'level': score >= 6.0
          ? 'high'
          : score >= 3.5
              ? 'moderate'
              : 'low',
    }, SetOptions(merge: true));
  }

  // ─── Public API ───────────────────────────────────────────────────────

  Future<double> getCurrentRiskScore(String userId) async {
    final events = await _loadRecentEvents(userId, days: 7);
    return BaselineCalculator.calculatePreRelapseRisk(recentEvents: events);
  }

  Future<List<DailySignalSummary>> getDailySummaries(
      String userId, int days) async {
    final cutoff = Timestamp.fromDate(
        DateTime.now().subtract(Duration(days: days)));

    final snap = await _db
        .collection('users')
        .doc(userId)
        .collection('signals')
        .where('timestamp', isGreaterThan: cutoff)
        .orderBy('timestamp', descending: false)
        .get();

    final events = snap.docs
        .map((doc) => SignalEvent.fromFirestore(doc.id, userId, doc.data()))
        .toList();

    final dayMap = <String, List<SignalEvent>>{};
    for (final event in events) {
      final day =
          '${event.timestamp.year}-${event.timestamp.month}-${event.timestamp.day}';
      dayMap.putIfAbsent(day, () => []).add(event);
    }

    return dayMap.entries.map((entry) {
      final dayEvents = entry.value;
      final riskScore = BaselineCalculator.calculatePreRelapseRisk(
          recentEvents: dayEvents, windowDays: 1);

      final values = <SignalType, double>{};
      final severities = <SignalType, AnomalySeverity?>{};

      for (final event in dayEvents) {
        values[event.type] = event.rawValue;
        severities[event.type] = event.severity;
      }

      return DailySignalSummary(
        date: dayEvents.first.timestamp,
        values: values,
        severities: severities,
        preRelapseRiskScore: riskScore,
        primaryConcern: _primaryConcern(dayEvents),
      );
    }).toList();
  }

  String? _primaryConcern(List<SignalEvent> events) {
    if (events.isEmpty) return null;
    final severe =
        events.where((e) => e.severity == AnomalySeverity.severe).toList();
    if (severe.isNotEmpty) return severe.first.type.displayName;
    final moderate =
        events.where((e) => e.severity == AnomalySeverity.moderate).toList();
    if (moderate.isNotEmpty) return moderate.first.type.displayName;
    return events.first.type.displayName;
  }

  Stream<List<SignalEvent>> watchRecentSignals(String userId) {
    final cutoff = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 7)));

    return _db
        .collection('users')
        .doc(userId)
        .collection('signals')
        .where('timestamp', isGreaterThan: cutoff)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SignalEvent.fromFirestore(doc.id, userId, doc.data()))
            .toList());
  }
}

// ─── Sync Result ─────────────────────────────────────────────────────────
class SyncResult {
  final int eventsStored;
  final double riskScore;
  final Map<SignalType, UserBaseline> baselines;

  const SyncResult({
    required this.eventsStored,
    required this.riskScore,
    required this.baselines,
  });

  bool get hasRisk => riskScore >= 3.5;
  bool get isHighRisk => riskScore >= 6.0;

  @override
  String toString() =>
      'SyncResult(events: $eventsStored, risk: ${riskScore.toStringAsFixed(1)})';
}
