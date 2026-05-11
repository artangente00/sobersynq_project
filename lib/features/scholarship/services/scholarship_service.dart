import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/scholarship_video.dart';
import '../models/user_credits.dart';

class ScholarshipHomeData {
  final List<ScholarshipVideo> videos;
  final UserCredits credits;
  final int remainingToday;

  const ScholarshipHomeData({
    required this.videos,
    required this.credits,
    required this.remainingToday,
  });
}

class StartVideoResponse {
  final String sessionId;
  final ScholarshipVideo video;

  const StartVideoResponse({required this.sessionId, required this.video});
}

class SubmitVerificationResponse {
  final bool passed;
  final int attemptsUsed;
  final int maxAttempts;
  final UserCredits? updatedCredits;
  final int? hoursAwarded;

  const SubmitVerificationResponse({
    required this.passed,
    required this.attemptsUsed,
    required this.maxAttempts,
    required this.updatedCredits,
    required this.hoursAwarded,
  });
}

class ScholarshipService {
  ScholarshipService({
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _functions = functions ?? FirebaseFunctions.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFunctions _functions;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<ScholarshipHomeData> getHome() async {
    final idToken = await _ensureSignedInAndGetIdToken();
    try {
      final callable = _functions.httpsCallable('scholarshipGetHome');
      final resp = await callable.call(<String, dynamic>{'idToken': idToken});
      final data = Map<String, dynamic>.from(resp.data as Map);

      final videosRaw = data['videos'];
      final videos = videosRaw is List
          ? videosRaw
                .whereType<Map>()
                .map(
                  (e) =>
                      ScholarshipVideo.fromJson(Map<String, dynamic>.from(e)),
                )
                .where((v) => v.id.trim().isNotEmpty && v.videoUrl.isNotEmpty)
                .toList(growable: false)
          : const <ScholarshipVideo>[];

      final credits = UserCredits.fromJson(
        Map<String, dynamic>.from(data['credits'] as Map),
      );
      final remainingToday = (data['remainingToday'] as num?)?.toInt() ?? 0;

      return ScholarshipHomeData(
        videos: videos,
        credits: credits,
        remainingToday: remainingToday,
      );
    } on FirebaseFunctionsException catch (e) {
      // If Cloud Functions aren't deployed yet (or you're pointed at a project
      // that doesn't have them), allow the UI to load using Firestore reads.
      if (e.code == 'not-found' || e.code == 'unimplemented') {
        return _getHomeFallbackFromFirestore();
      }
      // If App Check enforcement is enabled and the device can't fetch an App
      // Check token yet, callable requests may fail. Still allow the home UI to
      // load from Firestore so videos can be listed in the meantime.
      if (e.code == 'unauthenticated' || e.code == 'permission-denied') {
        return _getHomeFallbackFromFirestore();
      }
      rethrow;
    }
  }

  Future<StartVideoResponse> startVideo(String videoId) async {
    final idToken = await _ensureSignedInAndGetIdToken();
    final callable = _functions.httpsCallable('scholarshipStartVideo');
    final resp = await callable.call(<String, dynamic>{
      'idToken': idToken,
      'videoId': videoId,
    });
    final data = Map<String, dynamic>.from(resp.data as Map);

    final sessionId = (data['sessionId'] ?? '').toString();
    final video = ScholarshipVideo.fromJson(
      Map<String, dynamic>.from(data['video'] as Map),
    );
    return StartVideoResponse(sessionId: sessionId, video: video);
  }

  Future<void> markWatchedComplete(String sessionId) async {
    final idToken = await _ensureSignedInAndGetIdToken();
    final callable = _functions.httpsCallable('scholarshipMarkWatchedComplete');
    await callable.call(<String, dynamic>{
      'idToken': idToken,
      'sessionId': sessionId,
    });
  }

  Future<SubmitVerificationResponse> submitVerification({
    required String sessionId,
    required Map<String, int> answersByQuestionId,
  }) async {
    final idToken = await _ensureSignedInAndGetIdToken();
    final callable = _functions.httpsCallable('scholarshipSubmitVerification');
    final resp = await callable.call(<String, dynamic>{
      'idToken': idToken,
      'sessionId': sessionId,
      'answers': answersByQuestionId,
    });

    final data = Map<String, dynamic>.from(resp.data as Map);
    final passed = data['passed'] == true;
    final attemptsUsed = (data['attemptsUsed'] as num?)?.toInt() ?? 0;
    final maxAttempts = (data['maxAttempts'] as num?)?.toInt() ?? 2;
    final hoursAwarded = (data['hoursAwarded'] as num?)?.toInt();
    final creditsRaw = data['credits'];
    final credits = creditsRaw is Map
        ? UserCredits.fromJson(Map<String, dynamic>.from(creditsRaw))
        : null;

    return SubmitVerificationResponse(
      passed: passed,
      attemptsUsed: attemptsUsed,
      maxAttempts: maxAttempts,
      updatedCredits: credits,
      hoursAwarded: hoursAwarded,
    );
  }

  Future<ScholarshipHomeData> _getHomeFallbackFromFirestore() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Not signed in.');
    }

    final dayId = _todayKeyUtc();

    final dailySnap = await _firestore
        .collection('users')
        .doc(uid)
        .collection('scholarship_daily')
        .doc(dayId)
        .get();

    final startedCount =
        (dailySnap.data()?['startedCount'] as num?)?.toInt() ?? 0;
    final remainingToday = (4 - startedCount).clamp(0, 4);

    final videosSnap = await _firestore
        .collection('scholarship_videos')
        .where('active', isEqualTo: true)
        .limit(25)
        .get();

    final videos = videosSnap.docs
        .map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          return ScholarshipVideo.fromJson(data);
        })
        .where((v) => v.id.trim().isNotEmpty && v.videoUrl.isNotEmpty)
        .toList(growable: false);

    final creditsSnap = await _firestore
        .collection('users')
        .doc(uid)
        .collection('scholarship_credits')
        .where('isActive', isEqualTo: true)
        // Don't add orderBy here; it requires a composite index in Firestore.
        // We compute max expiration client-side instead.
        .limit(200)
        .get();

    final now = DateTime.now();
    int activeHours = 0;
    DateTime? maxExpiresAt;

    for (final doc in creditsSnap.docs) {
      final data = doc.data();
      final expiresAt = (data['expiresAt'] as Timestamp?)?.toDate();
      if (expiresAt == null || !expiresAt.isAfter(now)) continue;

      activeHours += (data['hoursGranted'] as num?)?.toInt() ?? 0;
      if (maxExpiresAt == null || expiresAt.isAfter(maxExpiresAt)) {
        maxExpiresAt = expiresAt;
      }
    }

    final credits = UserCredits(
      isActive: maxExpiresAt != null,
      expiresAt: maxExpiresAt,
      activeHours: activeHours,
    );

    return ScholarshipHomeData(
      videos: videos,
      credits: credits,
      remainingToday: remainingToday,
    );
  }

  String _todayKeyUtc() {
    final now = DateTime.now().toUtc();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  Future<String> _ensureSignedInAndGetIdToken() async {
    // The UI may navigate to Scholarship immediately after app start; give auth
    // a brief moment to restore the session before calling Functions.
    var user = _auth.currentUser;
    if (user == null) {
      try {
        user = await _auth
            .authStateChanges()
            .firstWhere((u) => u != null)
            .timeout(const Duration(seconds: 3));
      } catch (_) {
        // ignore
      }
    }

    if (user == null) {
      throw StateError('Not signed in.');
    }

    // Force refresh token so callable requests carry a valid auth context.
    String token = '';
    try {
      token = (await user.getIdToken(true)) ?? '';
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('[Scholarship] getIdToken refresh failed: $e');
      }
      token = (await user.getIdToken()) ?? '';
    }

    if (token.trim().isEmpty) {
      if (kDebugMode) {
        // ignore: avoid_print
        print(
          '[Scholarship] Empty ID token (uid: ${user.uid}, email: ${user.email})',
        );
      }
      throw StateError('Could not fetch ID token.');
    }
    return token;
  }

  // Debugging callable removed (deploy IAM blocked in some environments).
}
