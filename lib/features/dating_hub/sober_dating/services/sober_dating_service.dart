import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SoberDatingService {
  SoberDatingService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _waitlist =>
      _firestore.collection('dating_waitlist_sober_dating');

  CollectionReference<Map<String, dynamic>> get _threads =>
      _firestore.collection('dating_messages');

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) throw Exception('User not authenticated');
    return uid;
  }

  // ── Current user data ──────────────────────────────────────────────

  Future<Map<String, dynamic>?> getCurrentUserData() async {
    final snap = await _waitlist.doc(_requireUid()).get();
    return snap.data();
  }

  // ── Profiles / Compatibility ───────────────────────────────────────

  /// Returns users in same state+city excluding dismissed, blocked, and self.
  Future<List<Map<String, dynamic>>> getLocalProfiles() async {
    final uid = _requireUid();
    final mySnap = await _waitlist.doc(uid).get();
    final myData = mySnap.data();
    if (myData == null) return [];

    final state = myData['state']?.toString() ?? '';
    final city = myData['city']?.toString() ?? '';
    if (state.isEmpty || city.isEmpty) return [];

    final dismissed = _toStringList(myData['dismissed_users']);
    final blocked = _toStringList(myData['blocked_users']);
    final myLiked = _toStringList(myData['liked_users']);
    final excludeSet = {...dismissed, ...blocked, uid};

    // Also exclude mutual matches (both liked each other)
    for (final likedUid in myLiked) {
      final theirSnap = await _waitlist.doc(likedUid).get();
      final theirData = theirSnap.data();
      if (theirData == null) continue;
      final theirLiked = _toStringList(theirData['liked_users']);
      if (theirLiked.contains(uid)) {
        excludeSet.add(likedUid);
      }
    }

    final query = await _waitlist
        .where('state', isEqualTo: state)
        .where('city', isEqualTo: city)
        .get();

    final myAnswers = _answersMap(myData['answers']);
    final profiles = <Map<String, dynamic>>[];

    for (final doc in query.docs) {
      if (excludeSet.contains(doc.id)) continue;
      final data = doc.data();
      final theirAnswers = _answersMap(data['answers']);
      final result = _computeCompatibilityWithKeys(myAnswers, theirAnswers);

      profiles.add({
        'userId': doc.id,
        'fullName': data['fullName'] ?? '',
        'tagLine': data['tagLine'] ?? '',
        'profilePhotoUrl': data['profilePhotoUrl'] ?? '',
        'answers': data['answers'] ?? [],
        'compatibility': result['percent'] as int,
        'matchingKeys': result['matchingKeys'] as List<String>,
        'state': state,
        'city': city,
      });
    }

    profiles.sort((a, b) =>
        (b['compatibility'] as int).compareTo(a['compatibility'] as int));
    return profiles;
  }

  Map<String, String> _answersMap(dynamic rawAnswers) {
    final map = <String, String>{};
    if (rawAnswers is! List) return map;
    for (final item in rawAnswers) {
      if (item is! Map) continue;
      final qid = item['questionId']?.toString() ?? '';
      final vals =
          (item['questionAnswers'] as List<dynamic>? ?? []).join(', ');
      if (qid.isNotEmpty && vals.isNotEmpty) map[qid] = vals;
    }
    return map;
  }

  int _computeCompatibility(
      Map<String, String> a, Map<String, String> b) {
    return _computeCompatibilityWithKeys(a, b)['percent'] as int;
  }

  Map<String, dynamic> _computeCompatibilityWithKeys(
      Map<String, String> a, Map<String, String> b) {
    const skip = {'full_name', 'tagline', 'date_of_birth', 'profile_photo'};
    final keysA = a.keys.where((k) => !skip.contains(k)).toSet();
    final keysB = b.keys.where((k) => !skip.contains(k)).toSet();
    final allKeys = keysA.union(keysB);
    if (allKeys.isEmpty) return {'percent': 0, 'matchingKeys': <String>[]};

    int matches = 0;
    final matchingKeys = <String>[];
    for (final key in allKeys) {
      if (a[key] != null && b[key] != null && a[key] == b[key]) {
        matches++;
        matchingKeys.add(key);
      }
    }
    return {
      'percent': ((matches / allKeys.length) * 100).round(),
      'matchingKeys': matchingKeys,
    };
  }

  // ── Like / Dismiss ─────────────────────────────────────────────────

  Future<void> dismissUser(String targetUid) async {
    await _waitlist.doc(_requireUid()).set({
      'dismissed_users': FieldValue.arrayUnion([targetUid]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> likeUser(String targetUid) async {
    final uid = _requireUid();
    final batch = _firestore.batch();

    // Add to my liked_users
    batch.set(
        _waitlist.doc(uid),
        {
          'liked_users': FieldValue.arrayUnion([targetUid]),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));

    // Add me to their pending_likes
    batch.set(
        _waitlist.doc(targetUid),
        {
          'pending_likes': FieldValue.arrayUnion([uid]),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));

    await batch.commit();
  }

  // ── Matches ────────────────────────────────────────────────────────

  /// Returns mutual matches (I liked them AND they liked me).
  Future<List<Map<String, dynamic>>> getMutualMatches() async {
    final uid = _requireUid();
    final mySnap = await _waitlist.doc(uid).get();
    final myData = mySnap.data() ?? {};
    final myLiked = _toStringList(myData['liked_users']);
    if (myLiked.isEmpty) return [];

    final matches = <Map<String, dynamic>>[];
    // Check each person I liked to see if they liked me back
    for (final likedUid in myLiked) {
      final theirSnap = await _waitlist.doc(likedUid).get();
      final theirData = theirSnap.data();
      if (theirData == null) continue;
      final theirLiked = _toStringList(theirData['liked_users']);
      if (theirLiked.contains(uid)) {
        matches.add({
          'userId': likedUid,
          'fullName': theirData['fullName'] ?? '',
          'profilePhotoUrl': theirData['profilePhotoUrl'] ?? '',
          'tagLine': theirData['tagLine'] ?? '',
          'answers': theirData['answers'] ?? [],
        });
      }
    }
    return matches;
  }

  /// Returns users who liked me but I haven't liked back.
  Future<List<Map<String, dynamic>>> getPendingLikes() async {
    final uid = _requireUid();
    final mySnap = await _waitlist.doc(uid).get();
    final myData = mySnap.data() ?? {};
    final pendingUids = _toStringList(myData['pending_likes']);
    final myLiked = _toStringList(myData['liked_users']);

    final pending = <Map<String, dynamic>>[];
    for (final pUid in pendingUids) {
      if (myLiked.contains(pUid)) continue; // already mutual
      final snap = await _waitlist.doc(pUid).get();
      final data = snap.data();
      if (data == null) continue;
      pending.add({
        'userId': pUid,
        'fullName': data['fullName'] ?? '',
        'profilePhotoUrl': data['profilePhotoUrl'] ?? '',
      });
    }
    return pending;
  }

  // ── Prompts ────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getUserPrompts() async {
    final snap = await _waitlist.doc(_requireUid()).get();
    final data = snap.data() ?? {};
    final raw = data['sober_dating_prompts'];
    if (raw is! List) return [];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Ensures the user has at least one prompt assigned for today's date.
  /// If not, fetches random prompt(s) from sober_dating_prompts collection
  /// (1 for free, 3 for premium) and appends to user doc.
  /// Returns the full list of user prompts after ensuring today's prompt.
  Future<List<Map<String, dynamic>>> ensureTodayPrompt({bool isPremium = false}) async {
    final uid = _requireUid();
    final snap = await _waitlist.doc(uid).get();
    final data = snap.data() ?? {};
    final promptCount = isPremium ? 3 : 1;

    final existing = (data['sober_dating_prompts'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // Check if there's already a prompt assigned today
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final hasTodayPrompt = existing.any((p) {
      final assigned = p['assignedAt']?.toString() ?? '';
      return assigned.startsWith(todayStr);
    });

    if (hasTodayPrompt) return existing;

    // Fetch random prompt(s) from sober_dating_prompts collection
    final allPromptsSnap =
        await _firestore.collection('sober_dating_prompts').get();
    if (allPromptsSnap.docs.isEmpty) return existing;

    final existingIds = existing.map((p) => p['id']?.toString()).toSet();
    final available = allPromptsSnap.docs
        .map((d) => d.data())
        .where((p) => !existingIds.contains(p['id']?.toString()))
        .toList();

    if (available.isEmpty) return existing;

    available.shuffle();
    final picked =
        available.take(promptCount < available.length ? promptCount : available.length).toList();

    final newPrompts = picked.map((p) => {
          'id': p['id'] ?? '',
          'category': p['category'] ?? '',
          'question': p['question'] ?? '',
          'answer': '',
          'assignedAt': DateTime.now().toIso8601String(),
        }).toList();

    final merged = [...existing, ...newPrompts];
    await _waitlist.doc(uid).set({
      'sober_dating_prompts': merged,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return merged;
  }

  Future<void> savePromptAnswer(String promptId, String answer) async {
    final uid = _requireUid();
    final snap = await _waitlist.doc(uid).get();
    final data = snap.data() ?? {};
    final prompts = (data['sober_dating_prompts'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    for (int i = 0; i < prompts.length; i++) {
      if (prompts[i]['id'] == promptId) {
        prompts[i]['answer'] = answer;
        prompts[i]['answeredAt'] = Timestamp.now();
        break;
      }
    }

    await _waitlist.doc(uid).set({
      'sober_dating_prompts': prompts,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Messages ───────────────────────────────────────────────────────

  String buildThreadId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted.first}_${sorted.last}';
  }

  Stream<List<Map<String, dynamic>>> streamThreads() {
    final uid = _requireUid();
    return _threads
        .where('participants', arrayContains: uid)
        .where('message_type', isEqualTo: 'sober_dating')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) {
              final data = doc.data();
              final participants =
                  (data['participants'] as List<dynamic>? ?? [])
                      .map((e) => e.toString())
                      .toList();
              final otherUid =
                  participants.firstWhere((p) => p != uid, orElse: () => '');
              return {
                'threadId': doc.id,
                'otherUid': otherUid,
                'lastText': data['lastText'] ?? '',
                'lastFromUid': data['lastFromUid'] ?? '',
                'updatedAt': data['updatedAt'],
              };
            }).toList());
  }

  Stream<List<Map<String, dynamic>>> streamMessages(String threadId) {
    return _threads
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map((doc) {
              final data = doc.data();
              return {
                'id': doc.id,
                'fromUid': data['fromUid'] ?? '',
                'toUid': data['toUid'] ?? '',
                'text': data['text'] ?? '',
                'type': data['type'] ?? 'text',
                'createdAt': data['createdAt'],
                'readAt': data['readAt'],
              };
            }).toList());
  }

  Future<void> sendMessage({
    required String toUid,
    required String text,
    String type = 'text',
  }) async {
    final fromUid = _requireUid();
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final threadId = buildThreadId(fromUid, toUid);
    final threadRef = _threads.doc(threadId);
    final messageRef = threadRef.collection('messages').doc();
    final now = FieldValue.serverTimestamp();

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(threadRef);
      final threadData = {
        'participants': [fromUid, toUid],
        'updatedAt': now,
        'lastText': trimmed.length > 140
            ? '${trimmed.substring(0, 140)}...'
            : trimmed,
        'lastFromUid': fromUid,
      };

      if (!snap.exists) {
        tx.set(threadRef, {...threadData, 'createdAt': now, 'message_type': 'sober_dating'});
      } else {
        tx.set(threadRef, threadData, SetOptions(merge: true));
      }

      tx.set(messageRef, {
        'fromUid': fromUid,
        'toUid': toUid,
        'text': trimmed,
        'type': type,
        'createdAt': now,
      });
    });
  }

  Future<void> markMessagesRead(String threadId) async {
    final uid = _requireUid();
    final unread = await _threads
        .doc(threadId)
        .collection('messages')
        .where('toUid', isEqualTo: uid)
        .where('readAt', isNull: true)
        .get();

    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'readAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
  }

  // ── Block / Report ─────────────────────────────────────────────────

  Future<void> blockUser(String targetUid) async {
    final uid = _requireUid();
    final batch = _firestore.batch();

    // Add to blocked list
    batch.set(
        _waitlist.doc(uid),
        {
          'blocked_users': FieldValue.arrayUnion([targetUid]),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));

    // Delete the thread
    final threadId = buildThreadId(uid, targetUid);
    batch.delete(_threads.doc(threadId));

    await batch.commit();
  }

  Future<void> reportConversation({
    required String reportedUid,
    required String reportedName,
    required String reason,
  }) async {
    final uid = _requireUid();
    await _firestore.collection('reports').add({
      'reporterUid': uid,
      'reportedUid': reportedUid,
      'reportedName': reportedName,
      'reason': reason,
      'type': 'sober_dating_conversation',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Helpers ────────────────────────────────────────────────────────

  List<String> _toStringList(dynamic value) {
    if (value is! List) return [];
    return value.map((e) => e.toString()).toList();
  }
}
