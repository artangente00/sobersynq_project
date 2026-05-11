import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/safeguard_activity.dart';
import '../models/safeguard_config.dart';
import '../models/safeguard_override_request.dart';

class SafeGuardService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<User?>? _authSub;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _configs =>
      _firestore.collection('safeguard_configs');
  CollectionReference<Map<String, dynamic>> get _overrides =>
      _firestore.collection('safeguard_override_requests');
  CollectionReference<Map<String, dynamic>> get _activity =>
      _firestore.collection('safeguard_activity');
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection('notifications');
  CollectionReference<Map<String, dynamic>> get _partnerRequests =>
      _firestore.collection('safeguard_partner_requests');
  CollectionReference<Map<String, dynamic>> get _devices =>
      _firestore.collection('safeguard_devices');

  Future<SafeGuardService> init() async {
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) return;
      registerCurrentDevice(uid: user.uid);
    });
    return this;
  }

  @override
  void onClose() {
    _authSub?.cancel();
    super.onClose();
  }

  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> configDoc(String userId) =>
      _configs.doc(userId);

  Stream<SafeGuardConfig?> watchConfig(String userId) {
    return configDoc(userId).snapshots().map((snap) {
      if (!snap.exists) return null;
      final data = snap.data() ?? const {};
      return SafeGuardConfig.fromMap(userId, data);
    });
  }

  Future<SafeGuardConfig> ensureConfig(String userId) async {
    final snap = await configDoc(userId).get();
    if (snap.exists) {
      return SafeGuardConfig.fromMap(userId, snap.data() ?? const {});
    }
    final defaults = SafeGuardConfig.defaults(userId);
    await configDoc(userId).set(defaults.toMap(), SetOptions(merge: true));
    await logActivity(
      userId: userId,
      type: 'config_change',
      action: 'SafeGuard config initialized',
      severity: 'low',
    );
    return defaults;
  }

  Future<void> patchConfig(String userId, Map<String, dynamic> patch) async {
    await configDoc(userId).set({
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setEnabled(
    String userId,
    bool enabled, {
    String? actorUid,
  }) async {
    final actor = (actorUid ?? currentUid ?? '').trim();
    if (actor.isEmpty) {
      throw StateError('Sign in required.');
    }

    final cfg = await ensureConfig(userId);
    final actorIsOwner = actor == userId;
    final actorIsSponsor =
        (cfg.partnerUid ?? '').isNotEmpty &&
        cfg.partnerVerified &&
        cfg.partnerUid == actor;

    if (actorIsSponsor) {
      if (enabled) {
        await patchConfig(userId, {
          'enabled': true,
          'enabledLock': true,
          'blockAdultContent': true,
          'blockDatingApps': true,
          'blockSocialMedia': true,
          'preventAppInstall': true,
        });
      } else {
        await patchConfig(userId, {'enabled': false, 'enabledLock': true});
      }
    } else {
      final hasVerifiedSponsor =
          (cfg.partnerUid ?? '').isNotEmpty && cfg.partnerVerified;

      if (!actorIsOwner) {
        throw StateError('Only the assigned sponsor can change this setting.');
      }
      if (hasVerifiedSponsor) {
        throw StateError('Only your sponsor can turn SafeGuard on/off.');
      }

      if (!enabled) {
        throw StateError(
          'SafeGuard is locked ON. Only your sponsor can turn it off.',
        );
      }

      // User can enable SafeGuard, then sponsor controls disabling.
      await patchConfig(userId, {
        'enabled': true,
        'enabledLock': true,
        'blockAdultContent': true,
        'blockDatingApps': true,
        'blockSocialMedia': true,
        'preventAppInstall': true,
      });
    }

    await logActivity(
      userId: userId,
      type: enabled ? 'restrict' : 'allow',
      action: enabled ? 'SafeGuard enabled' : 'SafeGuard disabled',
      severity: enabled ? 'medium' : 'low',
      metadata: {'changedBy': actor, 'changedBySponsor': actorIsSponsor},
    );
  }

  Stream<List<SafeGuardActivity>> watchRecentActivity(
    String userId, {
    int limit = 50,
  }) {
    return _activity
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(SafeGuardActivity.fromDoc).toList());
  }

  Future<void> logActivity({
    required String userId,
    required String type,
    required String action,
    required String severity,
    Map<String, dynamic>? metadata,
  }) async {
    await _activity.add({
      'userId': userId,
      'timestamp': FieldValue.serverTimestamp(),
      'type': type,
      'action': action,
      'severity': severity,
      'metadata': metadata ?? const {},
    });
  }

  Stream<List<SafeGuardOverrideRequest>> watchOverrideRequestsForUser(
    String userId, {
    int limit = 20,
  }) {
    return _overrides
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs.map(SafeGuardOverrideRequest.fromDoc).toList(),
        );
  }

  Stream<List<SafeGuardOverrideRequest>> watchPendingOverrideRequestsForPartner(
    String partnerUid, {
    int limit = 20,
  }) {
    return _overrides
        .where('partnerUid', isEqualTo: partnerUid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs.map(SafeGuardOverrideRequest.fromDoc).toList(),
        );
  }

  Future<String> requestEmergencyOverride({
    required String userId,
    required String reason,
    int waitMinutes = 30,
  }) async {
    final cfg = await ensureConfig(userId);
    final now = DateTime.now();
    final waitUntil = now.add(Duration(minutes: waitMinutes));

    final ref = await _overrides.add(
      SafeGuardOverrideRequest(
        id: '',
        userId: userId,
        partnerUid: cfg.partnerUid,
        reason: reason,
        waitMinutes: waitMinutes,
        createdAt: now,
        waitUntil: waitUntil,
        status: 'pending',
      ).toCreateMap(),
    );

    await logActivity(
      userId: userId,
      type: 'override_request',
      action: 'Emergency override requested',
      severity: 'high',
      metadata: {'overrideRequestId': ref.id, 'waitMinutes': waitMinutes},
    );

    if (cfg.partnerUid != null && cfg.partnerUid!.isNotEmpty) {
      await _notifications.add({
        'recipientUid': cfg.partnerUid,
        'type': 'safeguard_override_request',
        'title': 'SafeGuard: Override Request',
        'body': 'A user requested emergency access (wait ${waitMinutes}m).',
        'data': {'userId': userId, 'overrideRequestId': ref.id},
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return ref.id;
  }

  Future<void> decideOverrideRequest({
    required String requestId,
    required bool approve,
    required String decidedByUid,
  }) async {
    final snap = await _overrides.doc(requestId).get();
    if (!snap.exists) return;
    final req = SafeGuardOverrideRequest.fromDoc(snap);

    final status = approve ? 'approved' : 'denied';
    await _overrides.doc(requestId).set({
      'status': status,
      'approvedBy': decidedByUid,
      'decisionAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await logActivity(
      userId: req.userId,
      type: approve ? 'override_approved' : 'override_denied',
      action: approve
          ? 'Override approved by partner'
          : 'Override denied by partner',
      severity: approve ? 'medium' : 'high',
      metadata: {'overrideRequestId': requestId},
    );

    await _notifications.add({
      'recipientUid': req.userId,
      'type': approve
          ? 'safeguard_override_approved'
          : 'safeguard_override_denied',
      'title': approve
          ? 'SafeGuard: Override Approved'
          : 'SafeGuard: Override Denied',
      'body': approve
          ? 'Your emergency access request was approved.'
          : 'Your emergency access request was denied.',
      'data': {'overrideRequestId': requestId},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelOverrideRequest({
    required String requestId,
    required String canceledByUid,
  }) async {
    final snap = await _overrides.doc(requestId).get();
    if (!snap.exists) return;
    final req = SafeGuardOverrideRequest.fromDoc(snap);

    if (req.status != 'pending') return;

    await _overrides.doc(requestId).set({
      'status': 'canceled',
      'canceledBy': canceledByUid,
      'decisionAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await logActivity(
      userId: req.userId,
      type: 'override_canceled',
      action: 'Override request canceled',
      severity: 'low',
      metadata: {'overrideRequestId': requestId},
    );

    if (req.partnerUid != null && req.partnerUid!.isNotEmpty) {
      await _notifications.add({
        'recipientUid': req.partnerUid,
        'type': 'safeguard_override_canceled',
        'title': 'SafeGuard: Override Canceled',
        'body': 'The override request was canceled.',
        'data': {'userId': req.userId, 'overrideRequestId': requestId},
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> expireOverrideRequestIfNeeded(String requestId) async {
    final snap = await _overrides.doc(requestId).get();
    if (!snap.exists) return;
    final req = SafeGuardOverrideRequest.fromDoc(snap);

    if (req.status != 'pending') return;
    if (DateTime.now().isBefore(req.waitUntil)) return;

    await _overrides.doc(requestId).set({
      'status': 'expired',
      'decisionAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await logActivity(
      userId: req.userId,
      type: 'override_expired',
      action: 'Override request expired',
      severity: 'low',
      metadata: {'overrideRequestId': requestId},
    );
  }

  Future<List<String>> getPartnerLinkedUserIds(String partnerUid) async {
    final snap = await _configs
        .where('partnerUid', isEqualTo: partnerUid)
        .get();
    return snap.docs.map((d) => d.id).toList();
  }

  Future<String?> lookupUserIdByEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final q = await _users.where('email', isEqualTo: normalized).limit(1).get();
    if (q.docs.isEmpty) return null;
    return q.docs.first.id;
  }

  Future<List<Map<String, dynamic>>> searchPartnerCandidates(
    String query, {
    String? excludeUid,
    int limit = 20,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.length < 2) return const [];

    final seen = <String>{};
    final out = <Map<String, dynamic>>[];

    Future<void> collect(QuerySnapshot<Map<String, dynamic>> snap) async {
      for (final d in snap.docs) {
        final uid = d.id;
        if (uid.isEmpty || uid == excludeUid || seen.contains(uid)) continue;
        final data = d.data();
        final email = (data['email'] ?? '').toString().trim().toLowerCase();
        final fullName = (data['fullName'] ?? '').toString().trim();
        final fullNameLower = fullName.toLowerCase();
        final matches =
            email.contains(q) ||
            fullNameLower.contains(q) ||
            uid.toLowerCase().contains(q);
        if (!matches) continue;

        seen.add(uid);
        out.add({'uid': uid, 'email': email, 'fullName': fullName});
        if (out.length >= limit) return;
      }
    }

    try {
      final byEmail = await _users
          .where('email', isGreaterThanOrEqualTo: q)
          .where('email', isLessThanOrEqualTo: '$q\uf8ff')
          .limit(limit)
          .get();
      await collect(byEmail);
    } catch (_) {}

    if (out.length < limit) {
      try {
        final byName = await _users
            .where('fullNameLower', isGreaterThanOrEqualTo: q)
            .where('fullNameLower', isLessThanOrEqualTo: '$q\uf8ff')
            .limit(limit)
            .get();
        await collect(byName);
      } catch (_) {}
    }

    if (out.isEmpty) {
      // Last-resort fallback for users missing lowercase/search fields.
      try {
        final fallback = await _users.limit(limit * 3).get();
        await collect(fallback);
      } catch (_) {}
    }

    return out.take(limit).toList(growable: false);
  }

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final snap = await _users.doc(uid).get();
    return snap.data();
  }

  Future<void> linkPartner({
    required String userId,
    required String partnerUid,
    required String partnerEmail,
    required String partnerName,
  }) async {
    if (userId == partnerUid) {
      throw StateError('You cannot link yourself as a partner.');
    }

    final meProfile = await getUserProfile(userId);
    final requesterName = (meProfile?['fullName'] as String?)?.trim();

    final existingPending = await _partnerRequests
        .where('requesterUid', isEqualTo: userId)
        .where('partnerUid', isEqualTo: partnerUid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();
    if (existingPending.docs.isNotEmpty) {
      throw StateError('A partner request is already pending.');
    }

    final now = DateTime.now();
    final reqRef = await _partnerRequests.add({
      'requesterUid': userId,
      'partnerUid': partnerUid,
      'partnerEmail': partnerEmail,
      'partnerName': partnerName,
      'requesterName': (requesterName == null || requesterName.isEmpty)
          ? userId
          : requesterName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'decisionAt': null,
    });

    await patchConfig(userId, {
      'partnerUid': partnerUid,
      'partnerEmail': partnerEmail,
      'partnerName': partnerName,
      'partnerVerified': false,
      'partnerRequestStatus': 'pending',
      'partnerRequestId': reqRef.id,
      'partnerRequestedAt': now.toIso8601String(),
    });

    await logActivity(
      userId: userId,
      type: 'config_change',
      action: 'Accountability partner request sent',
      severity: 'low',
      metadata: {'partnerUid': partnerUid, 'partnerRequestId': reqRef.id},
    );

    await _notifications.add({
      'recipientUid': partnerUid,
      'type': 'safeguard_partner_request',
      'title': 'SafeGuard: Partner Request',
      'body': 'You have a new accountability partner request.',
      'data': {'userId': userId, 'partnerRequestId': reqRef.id},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchIncomingPartnerRequests(
    String partnerUid, {
    int limit = 20,
  }) {
    return _partnerRequests
        .where('partnerUid', isEqualTo: partnerUid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, ...d.data()})
              .toList(growable: false),
        );
  }

  Stream<List<Map<String, dynamic>>> watchOutgoingPartnerRequests(
    String requesterUid, {
    int limit = 20,
  }) {
    return _partnerRequests
        .where('requesterUid', isEqualTo: requesterUid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, ...d.data()})
              .toList(growable: false),
        );
  }

  Future<void> decidePartnerRequest({
    required String requestId,
    required bool approve,
    required String decidedByUid,
  }) async {
    final snap = await _partnerRequests.doc(requestId).get();
    if (!snap.exists) return;
    final data = snap.data() ?? const {};
    if (data['status']?.toString() != 'pending') return;

    final requesterUid = data['requesterUid']?.toString() ?? '';
    final partnerUid = data['partnerUid']?.toString() ?? '';
    if (requesterUid.isEmpty || partnerUid.isEmpty) return;
    if (partnerUid != decidedByUid) {
      throw StateError('Only the requested partner can approve/deny.');
    }

    final status = approve ? 'accepted' : 'denied';
    await _partnerRequests.doc(requestId).set({
      'status': status,
      'decisionAt': FieldValue.serverTimestamp(),
      'decidedBy': decidedByUid,
    }, SetOptions(merge: true));

    if (approve) {
      await patchConfig(requesterUid, {
        'partnerUid': partnerUid,
        'partnerEmail': data['partnerEmail'],
        'partnerName': data['partnerName'],
        'partnerVerified': true,
        'partnerRequestStatus': 'accepted',
        'partnerRequestId': requestId,
      });
      await logActivity(
        userId: requesterUid,
        type: 'config_change',
        action: 'Accountability partner request accepted',
        severity: 'low',
        metadata: {'partnerUid': partnerUid, 'partnerRequestId': requestId},
      );
    } else {
      await patchConfig(requesterUid, {
        'partnerUid': FieldValue.delete(),
        'partnerEmail': FieldValue.delete(),
        'partnerName': FieldValue.delete(),
        'partnerVerified': false,
        'partnerRequestStatus': 'denied',
        'partnerRequestId': requestId,
      });
      await logActivity(
        userId: requesterUid,
        type: 'config_change',
        action: 'Accountability partner request denied',
        severity: 'low',
        metadata: {'partnerUid': partnerUid, 'partnerRequestId': requestId},
      );
    }

    await _notifications.add({
      'recipientUid': requesterUid,
      'type': approve
          ? 'safeguard_partner_request_accepted'
          : 'safeguard_partner_request_denied',
      'title': approve
          ? 'SafeGuard: Partner Request Accepted'
          : 'SafeGuard: Partner Request Denied',
      'body': approve
          ? 'Your accountability partner request was accepted.'
          : 'Your accountability partner request was denied.',
      'data': {'partnerRequestId': requestId},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unlinkPartner(String userId) async {
    await patchConfig(userId, {
      'partnerUid': FieldValue.delete(),
      'partnerEmail': FieldValue.delete(),
      'partnerName': FieldValue.delete(),
      'partnerVerified': false,
    });
    await logActivity(
      userId: userId,
      type: 'config_change',
      action: 'Accountability partner removed',
      severity: 'low',
    );
  }

  Future<void> registerCurrentDevice({required String uid}) async {
    final deviceId = await _getOrCreateDeviceId();
    await _devices.doc(uid).collection('devices').doc(deviceId).set({
      'deviceId': deviceId,
      'platform': GetPlatform.isIOS
          ? 'ios'
          : GetPlatform.isAndroid
          ? 'android'
          : 'other',
      'lastSeenAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString('safeguard_device_id');
    if (existing != null && existing.isNotEmpty) return existing;
    final id = _randomId();
    await prefs.setString('safeguard_device_id', id);
    return id;
  }

  String _randomId() {
    final r = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final b = StringBuffer('d_');
    for (var i = 0; i < 20; i++) {
      b.write(chars[r.nextInt(chars.length)]);
    }
    return b.toString();
  }
}
