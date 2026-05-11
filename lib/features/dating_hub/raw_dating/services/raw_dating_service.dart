import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum RawMapVisibility { visible, distanceOnly, invisible }

extension RawMapVisibilityX on RawMapVisibility {
  String get storageValue {
    switch (this) {
      case RawMapVisibility.visible:
        return 'visible';
      case RawMapVisibility.distanceOnly:
        return 'distance_only';
      case RawMapVisibility.invisible:
        return 'invisible';
    }
  }

  static RawMapVisibility fromStorageValue(String? value) {
    switch (value) {
      case 'distance_only':
        return RawMapVisibility.distanceOnly;
      case 'invisible':
        return RawMapVisibility.invisible;
      case 'visible':
      default:
        return RawMapVisibility.visible;
    }
  }
}

class RawDatingConversationPreview {
  const RawDatingConversationPreview({
    required this.threadId,
    required this.otherUid,
    required this.latestMessage,
    required this.updatedAt,
  });

  final String threadId;
  final String otherUid;
  final String latestMessage;
  final DateTime updatedAt;
}

class RawDatingChatMessage {
  const RawDatingChatMessage({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String fromUid;
  final String toUid;
  final String text;
  final DateTime createdAt;
}

class RawDatingService {
  RawDatingService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _waitlistCollection =>
      _firestore.collection('dating_waitlist_raw_dating');

  CollectionReference<Map<String, dynamic>> get _statsCollection =>
      _firestore.collection('dating_waitlist_stats');

  CollectionReference<Map<String, dynamic>> get _threadsCollection =>
      _firestore.collection('raw_dating_threads');

  Future<void> submitWaitlist({
    String? state,
    String? city,
    required List<Map<String, dynamic>> answers,
    required List<Map<String, dynamic>> matchedUsers,
    String? fullName,
    String? profilePhotoUrl,
    String? tagLine,
    String? referredBy,
  }) async {
    final uid = requireUserId();
    final waitlistRef = _waitlistCollection.doc(uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(waitlistRef);
      final payload = <String, dynamic>{
        'userId': uid,
        'answers': answers,
        'matched_users': matchedUsers,
        'map_visibility': RawMapVisibility.visible.storageValue,
        'consent_answers': <String, dynamic>{},
        'public_photos': <dynamic>[],
        'private_photos': <dynamic>[],
        'photo_requests': <dynamic>[],
        'photo_access_granted': <dynamic>[],
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (state != null) payload['state'] = state;
      if (city != null) payload['city'] = city;
      if (fullName != null && fullName.isNotEmpty) {
        payload['fullName'] = fullName;
      }
      if (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty) {
        payload['profilePhotoUrl'] = profilePhotoUrl;
      }
      if (tagLine != null && tagLine.isNotEmpty) {
        payload['tagLine'] = tagLine;
      }
      if (referredBy != null && referredBy.isNotEmpty) {
        payload['referredBy'] = referredBy;
      }

      if (snapshot.exists) {
        transaction.set(waitlistRef, payload, SetOptions(merge: true));
      } else {
        transaction.set(waitlistRef, {
          ...payload,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (state != null && city != null) {
          final statsRef =
              _statsCollection.doc(_buildStatsDocId(state, city));
          transaction.set(statsRef, {
            'state': state,
            'city': city,
            'rawRecoveryCount': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
    });
  }

  Future<void> updateMapVisibility(RawMapVisibility visibility) async {
    await _waitlistCollection.doc(requireUserId()).set({
      'map_visibility': visibility.storageValue,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateCoordinates(GeoPoint coordinates) async {
    await _waitlistCollection.doc(requireUserId()).set({
      'coordinates': coordinates,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveMatchedUsers(List<Map<String, dynamic>> matchedUsers) async {
    await _waitlistCollection.doc(requireUserId()).set({
      'matched_users': matchedUsers,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> addPhoto({
    required String imageUrl,
    required bool isPrivate,
  }) async {
    final field = isPrivate ? 'private_photos' : 'public_photos';
    await _waitlistCollection.doc(requireUserId()).set({
      field: FieldValue.arrayUnion([imageUrl]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> requestPrivatePhotos({
    required String targetUserId,
    required String requesterName,
    required String message,
  }) async {
    await _waitlistCollection.doc(targetUserId).set({
      'photo_requests': FieldValue.arrayUnion([
        {
          'uid': requireUserId(),
          'requesterName': requesterName,
          'message': message,
          'requestedAt': Timestamp.now(),
        },
      ]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> savePhotoRequests(List<Map<String, dynamic>> requests) async {
    await _waitlistCollection.doc(requireUserId()).set({
      'photo_requests': requests,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveGrantedAccess(List<Map<String, dynamic>> granted) async {
    await _waitlistCollection.doc(requireUserId()).set({
      'photo_access_granted': granted,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveConsentAnswers(Map<String, String> answers) async {
    await _waitlistCollection.doc(requireUserId()).set({
      'consent_answers': answers,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<RawDatingConversationPreview>> streamThreads() {
    final uid = requireUserId();
    return _threadsCollection
        .where('participants', arrayContains: uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => RawDatingConversationPreview(
                  threadId: doc.id,
                  otherUid:
                      ((doc.data()['participants'] as List<dynamic>? ??
                                  const <dynamic>[])
                              .map((item) => item.toString())
                              .where((item) => item != uid)
                              .toList())
                          .firstOrNull ??
                      '',
                  latestMessage: doc.data()['lastText']?.toString() ?? '',
                  updatedAt: _toDateTime(doc.data()['updatedAt']),
                ),
              )
              .toList(),
        );
  }

  Stream<List<RawDatingChatMessage>> streamMessages(String threadId) {
    return _threadsCollection
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => RawDatingChatMessage(
                  id: doc.id,
                  fromUid: doc.data()['fromUid']?.toString() ?? '',
                  toUid: doc.data()['toUid']?.toString() ?? '',
                  text: doc.data()['text']?.toString() ?? '',
                  createdAt: _toDateTime(doc.data()['createdAt']),
                ),
              )
              .toList(),
        );
  }

  Future<void> sendChatMessage({
    required String toUid,
    required String text,
  }) async {
    final fromUid = requireUserId();
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final threadId = buildThreadId(fromUid, toUid);
    final threadRef = _threadsCollection.doc(threadId);
    final messageRef = threadRef.collection('messages').doc();
    final now = FieldValue.serverTimestamp();

    await _firestore.runTransaction((transaction) async {
      final threadSnapshot = await transaction.get(threadRef);
      if (!threadSnapshot.exists) {
        transaction.set(threadRef, {
          'participants': [fromUid, toUid],
          'createdAt': now,
          'updatedAt': now,
          'lastText': trimmed,
          'lastFromUid': fromUid,
        });
      } else {
        transaction.set(threadRef, {
          'participants': [fromUid, toUid],
          'updatedAt': now,
          'lastText': trimmed,
          'lastFromUid': fromUid,
        }, SetOptions(merge: true));
      }

      transaction.set(messageRef, {
        'fromUid': fromUid,
        'toUid': toUid,
        'text': trimmed,
        'createdAt': now,
      });
    });
  }

  // ── Block / Report / Grant ─────────────────────────────────────────

  Future<void> blockUser(String targetUid) async {
    final uid = requireUserId();
    final batch = _firestore.batch();

    batch.set(
      _waitlistCollection.doc(uid),
      {
        'blocked_users': FieldValue.arrayUnion([targetUid]),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final threadId = buildThreadId(uid, targetUid);
    batch.delete(_threadsCollection.doc(threadId));

    await batch.commit();
  }

  Future<void> reportConversation({
    required String reportedUid,
    required String reportedName,
    required String reason,
  }) async {
    final uid = requireUserId();
    await _firestore.collection('reports').add({
      'reporterUid': uid,
      'reportedUid': reportedUid,
      'reportedName': reportedName,
      'reason': reason,
      'type': 'raw_dating_conversation',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> grantPrivatePhotoAccess({
    required String targetUserId,
  }) async {
    final uid = requireUserId();
    final now = Timestamp.now();

    // Add to my granted list
    await _waitlistCollection.doc(uid).set({
      'photo_access_granted': FieldValue.arrayUnion([
        {
          'uid': targetUserId,
          'grantedAt': now,
        },
      ]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Add to target's received_photo_access list
    await _waitlistCollection.doc(targetUserId).set({
      'received_photo_access': FieldValue.arrayUnion([
        {
          'uid': uid,
          'grantedAt': now,
        },
      ]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String buildThreadId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted.first}_${sorted.last}';
  }

  String requireUserId() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw Exception('User not authenticated');
    }
    return uid;
  }

  DateTime _toDateTime(dynamic raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _buildStatsDocId(String state, String city) {
    String normalize(String value) {
      return value
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'_+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
    }

    return '${normalize(state)}_${normalize(city)}';
  }
}

extension on List<String> {
  String? get firstOrNull => isEmpty ? null : first;
}
