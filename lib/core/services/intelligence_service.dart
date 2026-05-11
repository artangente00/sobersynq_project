// lib/core/services/intelligence_service.dart
//
// IntelligenceService — Phase 4 Intelligence Layer (Flutter client)
//
// Calls Cloud Functions:
//   getEnhancedRiskScore  → risk score + active pattern count
//   checkNearbyHotZones   → hot zone proximity flag
//
// Writes to Firestore:
//   users/{uid}/relapseReports/{id} → triggers onRelapseReported Cloud Function

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'firebase_auth_service.dart';

class IntelligenceService extends GetxService {
  final _functions = FirebaseFunctions.instance;
  final _firestore = FirebaseFirestore.instance;

  final riskScore = 0.0.obs;
  final modelVersion = ''.obs;
  final activePatternCount = 0.obs;
  final inHotZone = false.obs;
  final isLoading = false.obs;

  // ─── Fetch enhanced risk score from learned model ─────────────────────
  Future<void> fetchEnhancedRiskScore() async {
    try {
      isLoading.value = true;
      final result = await _functions
          .httpsCallable('getEnhancedRiskScore')
          .call();
      final data = result.data as Map<String, dynamic>;
      riskScore.value = (data['riskScore'] as num?)?.toDouble() ?? 0.0;
      modelVersion.value = data['modelVersion'] as String? ?? '';
      activePatternCount.value = (data['activePatternCount'] as num?)?.toInt() ?? 0;
    } catch (e) {
      if (kDebugMode) debugPrint('[Intelligence] fetchEnhancedRiskScore failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Check hot zone proximity ─────────────────────────────────────────
  Future<void> checkHotZone(double lat, double lng) async {
    try {
      final result = await _functions
          .httpsCallable('checkNearbyHotZones')
          .call({'lat': lat, 'lng': lng});
      final data = result.data as Map<String, dynamic>;
      inHotZone.value = data['inHotZone'] as bool? ?? false;
    } catch (e) {
      if (kDebugMode) debugPrint('[Intelligence] checkHotZone failed: $e');
    }
  }

  // ─── Report a relapse ─────────────────────────────────────────────────
  // Writes to Firestore → triggers onRelapseReported Cloud Function
  Future<void> reportRelapse({
    required String userId,
    required DateTime timestamp,
    double? lat,
    double? lng,
  }) async {
    final Map<String, dynamic> data = {
      'timestamp': timestamp.toIso8601String(),
      'reportedAt': FieldValue.serverTimestamp(),
    };
    if (lat != null) data['lat'] = lat;
    if (lng != null) data['lng'] = lng;

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('relapseReports')
        .add(data);
  }

  // ─── Convenience getter for current user's uid ────────────────────────
  String? get _currentUid =>
      Get.find<FirebaseAuthService>().currentUser?.uid;

  // ─── Called at session start — non-blocking ───────────────────────────
  void refreshInBackground() {
    if (_currentUid == null) return;
    fetchEnhancedRiskScore();
  }
}
