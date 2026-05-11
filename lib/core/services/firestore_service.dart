// firestore_service.dart
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/recipient_contact.dart';
import '../../features/subscription/models/subscription_models.dart';

class FirestoreService extends GetxService {
  final Random _random = Random();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // ────────────────────────────────────────────────────────────────────────────
  // Collections
  // ────────────────────────────────────────────────────────────────────────────
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _gratitudePostsCollection =>
      _firestore.collection('gratitude_posts');

  CollectionReference<Map<String, dynamic>> get _oracleMessagesCollection =>
      _firestore.collection('oracle_messages');

  CollectionReference<Map<String, dynamic>> get _oracleSessionsCollection =>
      _firestore.collection('oracle_sessions');

  CollectionReference get _sobrietyJourneyCollection =>
      _firestore.collection('sobriety_journey');

  CollectionReference get _stepsProgressCollection =>
      _firestore.collection('steps_progress');

  CollectionReference get _memoryTimelinesCollection =>
      _firestore.collection('memory_timelines');

  CollectionReference get _memoryJournalCollection =>
      _firestore.collection('memory_journal');

  CollectionReference get _frequencyPracticesCollection =>
      _firestore.collection('frequency_practices');

  CollectionReference get _milestoneVaultCollection =>
      _firestore.collection('milestone_vault');

  CollectionReference<Map<String, dynamic>> get _lineageRequestsCollection =>
      _firestore.collection('lineage_requests');

  CollectionReference<Map<String, dynamic>> get _notificationsCollection =>
      _firestore.collection('notifications');

  CollectionReference<Map<String, dynamic>> get _dmThreadsCollection =>
      _firestore.collection('dm_threads');

  CollectionReference get _meetingsCollection =>
      _firestore.collection('meetings');

  /// Recipients subcollection under each user
  CollectionReference<Map<String, dynamic>> _recipientsCol(String uid) =>
      _usersCollection.doc(uid).collection('recipients');

  // ────────────────────────────────────────────────────────────────────────────
  // ✅ SUBSCRIPTION METHODS
  // ────────────────────────────────────────────────────────────────────────────

  /// Stream subscription data in real-time
  Stream<UserSubscription> subscriptionStream(String userId) {
    return _usersCollection.doc(userId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return UserSubscription(
          tier: SubscriptionTier.free,
          isActive: false,
          lastResetDate: DateTime.now(),
          celionUsesRemaining: -1,
        );
      }

      final data = snapshot.data()!;
      return _parseUserSubscription(data);
    });
  }

  /// Get user subscription (one-time fetch)
  Future<UserSubscription> getUserSubscription(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();

      if (!doc.exists) {
        return UserSubscription(
          tier: SubscriptionTier.free,
          isActive: false,
          lastResetDate: DateTime.now(),
          celionUsesRemaining: -1,
        );
      }

      final data = doc.data()!;
      return _parseUserSubscription(data);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting user subscription: $e');
      }
      rethrow;
    }
  }

  /// Update user subscription data
  Future<void> updateUserSubscription(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _usersCollection.doc(userId).set(updates, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) {
        print('Error updating subscription: $e');
      }
      rethrow;
    }
  }

  /// Helper method to parse Firestore data into UserSubscription
  UserSubscription _parseUserSubscription(Map<String, dynamic> data) {
    // Parse tier
    final tierString = data['tier'] as String? ?? 'free';
    SubscriptionTier tier;
    switch (tierString) {
      case 'premium':
        tier = SubscriptionTier.premium;
        break;
      case 'wearables':
        tier = SubscriptionTier.wearables;
        break;
      default:
        tier = SubscriptionTier.free;
    }

    // Parse dates
    final lastResetTimestamp = data['lastResetDate'] as Timestamp?;
    final lastResetDate = lastResetTimestamp?.toDate() ?? DateTime.now();

    final resetAtTimestamp = data['celionUsesResetAt'] as Timestamp?;
    final celionUsesResetAt = resetAtTimestamp?.toDate();

    final expiryTimestamp = data['expiryDate'] as Timestamp?;
    final expiryDate = expiryTimestamp?.toDate();

    // Parse other fields
    final celionUsesRemaining = data['celionUsesRemaining'] as int? ?? -1;
    final productId = data['productId'] as String?;
    final isActive =
        data['isActive'] as bool? ?? (tier != SubscriptionTier.free);

    return UserSubscription(
      tier: tier,
      productId: productId,
      expiryDate: expiryDate,
      isActive: isActive,
      celionUsesRemaining: celionUsesRemaining,
      celionUsesResetAt: celionUsesResetAt,
      lastResetDate: lastResetDate,
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Attendance / Meeting events
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> addMeetingAttendanceEvent({
    required String userId,
    required String meetingId,
    required Map<String, dynamic> data,
  }) async {
    await _meetingsCollection.doc(meetingId).collection('attendance').add({
      'userId': userId,
      'at': FieldValue.serverTimestamp(),
      ...data,
    });
  }

  Future<void> recordCheckIn({
    required String userId,
    required String meetingId,
    required double lat,
    required double lng,
    required double accuracyMeters,
    String source = 'geofence',
  }) {
    return addMeetingAttendanceEvent(
      userId: userId,
      meetingId: meetingId,
      data: {
        'type': 'check_in',
        'source': source,
        'location': {'lat': lat, 'lng': lng, 'accuracy': accuracyMeters},
      },
    );
  }

  Future<void> recordCheckOut({
    required String userId,
    required String meetingId,
    required double lat,
    required double lng,
    required double accuracyMeters,
    String source = 'geofence',
  }) {
    return addMeetingAttendanceEvent(
      userId: userId,
      meetingId: meetingId,
      data: {
        'type': 'check_out',
        'source': source,
        'location': {'lat': lat, 'lng': lng, 'accuracy': accuracyMeters},
      },
    );
  }

  Future<void> recordZoomJoin({
    required String userId,
    required String meetingId,
    required String zoomMeetingId,
  }) {
    return addMeetingAttendanceEvent(
      userId: userId,
      meetingId: meetingId,
      data: {
        'type': 'zoom_join',
        'source': 'zoom_webhook',
        'zoomMeetingId': zoomMeetingId,
      },
    );
  }

  Future<void> recordZoomLeave({
    required String userId,
    required String meetingId,
    required String zoomMeetingId,
  }) {
    return addMeetingAttendanceEvent(
      userId: userId,
      meetingId: meetingId,
      data: {
        'type': 'zoom_leave',
        'source': 'zoom_webhook',
        'zoomMeetingId': zoomMeetingId,
      },
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // User Management
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> createUserProfile({
    required String uid,
    required String email,
    required String fullName,
    DateTime? sobrietyStartDate,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final linkCode = await _createUniqueLineageLinkCode();
      final normalizedFullName = fullName.trim();
      final searchKeywords = _buildSearchKeywords(normalizedFullName, email);

      final initialSobrietyDate = sobrietyStartDate ?? DateTime.now();
      final baseData = {
        'uid': uid,
        'email': email,
        'fullName': normalizedFullName,
        'fullNameLower': normalizedFullName.toLowerCase(),
        'searchKeywords': searchKeywords,
        'sobrietyStartDate': initialSobrietyDate,
        'originalSobrietyDate': initialSobrietyDate,
        'showWholeJourney': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'lineageLinkCode': linkCode,
        'sponsorId': null,
        'sponseeIds': <String>[],
        'lineageTagIds': <String>[],
        // Default subscription fields
        'tier': 'free',
        'celionUsesRemaining': -1,
        'celionUsesResetAt': Timestamp.fromDate(
          DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day + 1,
          ),
        ),
        'lastResetDate': FieldValue.serverTimestamp(),
      };

      final userData = additionalData != null
          ? {...baseData, ...additionalData}
          : baseData;

      await _usersCollection.doc(uid).set(userData);
    } catch (e) {
      throw Exception('Failed to create user profile: $e');
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      if (!doc.exists) return null;
      final data = doc.data();
      if (data == null) return null;
      return {'uid': doc.id, ...data};
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    if (data.isEmpty) return;
    try {
      final Map<String, dynamic> updates = {...data};

      if (data.containsKey('fullName') || data.containsKey('email')) {
        final doc = await _usersCollection.doc(uid).get();
        final existing = doc.data() ?? <String, dynamic>{};
        final fullName = (data['fullName'] ?? existing['fullName'] ?? '')
            .toString()
            .trim();
        final email = (data['email'] ?? existing['email'] ?? '')
            .toString()
            .trim();

        if (fullName.isNotEmpty) {
          updates['fullNameLower'] = fullName.toLowerCase();
        }

        if (fullName.isNotEmpty || email.isNotEmpty) {
          final resolvedEmail = email.isNotEmpty
              ? email
              : (existing['email'] ?? '').toString();
          updates['searchKeywords'] = _buildSearchKeywords(
            fullName,
            resolvedEmail,
          );
        }
      }

      updates['updatedAt'] = FieldValue.serverTimestamp();

      await _usersCollection.doc(uid).set(updates, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update user profile: $e');
    }
  }

  /// Batch-updates `authorPhotoUrl` on every gratitude post by [uid].
  /// Called after the user uploads a new profile photo so their avatar
  /// appears correctly on all existing posts for every viewer.
  Future<void> updateAuthorPhotoOnPosts({
    required String uid,
    required String newPhotoUrl,
  }) async {
    try {
      final snap = await _gratitudePostsCollection
          .where('uid', isEqualTo: uid)
          .get();
      if (snap.docs.isEmpty) return;

      // Firestore batches are capped at 500 operations.
      const batchSize = 500;
      for (var i = 0; i < snap.docs.length; i += batchSize) {
        final batch = _firestore.batch();
        final end = (i + batchSize).clamp(0, snap.docs.length);
        for (final doc in snap.docs.sublist(i, end)) {
          batch.update(doc.reference, {'authorPhotoUrl': newPhotoUrl});
        }
        await batch.commit();
      }
    } catch (e) {
      // Non-fatal — the user doc and Auth are already updated.
      debugPrint('[Firestore] updateAuthorPhotoOnPosts error: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Recovery Lineage
  // ────────────────────────────────────────────────────────────────────────────

  Stream<Map<String, dynamic>?> streamUserProfile(String uid) {
    return _usersCollection.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data();
      if (data == null) return null;
      return {'uid': snapshot.id, ...data};
    });
  }

  Future<List<Map<String, dynamic>>> searchUsers(
    String query, {
    int limit = 10,
  }) async {
    final normalized = _normalizeSearchTerm(query);
    if (normalized.isEmpty) return [];

    try {
      final snapshot = await _usersCollection
          .where('searchKeywords', arrayContains: normalized)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {'uid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      throw Exception('Failed to search users: $e');
    }
  }

  Future<Map<String, dynamic>?> getUserByLinkCode(String linkCode) async {
    final normalized = linkCode.trim().toUpperCase();
    if (normalized.isEmpty) return null;

    try {
      final snapshot = await _usersCollection
          .where('lineageLinkCode', isEqualTo: normalized)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      return {'uid': doc.id, ...doc.data()};
    } catch (e) {
      throw Exception('Failed to fetch user by link code: $e');
    }
  }

  Future<String> ensureLineageLinkCode(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      if (!doc.exists) {
        throw Exception('User not found');
      }

      final data = doc.data() ?? <String, dynamic>{};
      final existing = (data['lineageLinkCode'] ?? '').toString().trim();

      if (existing.isNotEmpty) {
        return existing;
      }

      final newCode = await _createUniqueLineageLinkCode();
      await _usersCollection.doc(userId).update({
        'lineageLinkCode': newCode,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return newCode;
    } catch (e) {
      throw Exception('Failed to ensure lineage link code: $e');
    }
  }

  Future<String> sendLineageRequest({
    required String requesterId,
    required String targetId,
    required String type,
    Map<String, dynamic>? payload,
  }) async {
    try {
      final existing = await _lineageRequestsCollection
          .where('requesterId', isEqualTo: requesterId)
          .where('targetId', isEqualTo: targetId)
          .where('type', isEqualTo: type)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return existing.docs.first.id;
      }

      final docRef = await _lineageRequestsCollection.add({
        'requesterId': requesterId,
        'targetId': targetId,
        'type': type,
        'status': 'pending',
        'payload': payload ?? <String, dynamic>{},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to send lineage request: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> streamPendingLineageRequests(
    String userId,
  ) {
    return _lineageRequestsCollection
        .where('targetId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  Stream<List<Map<String, dynamic>>> streamOutgoingLineageRequests(
    String requesterId,
  ) {
    return _lineageRequestsCollection
        .where('requesterId', isEqualTo: requesterId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  Future<void> respondToLineageRequest({
    required String requestId,
    required bool accept,
  }) async {
    try {
      final docRef = _lineageRequestsCollection.doc(requestId);
      final snapshot = await docRef.get();
      if (!snapshot.exists) {
        throw Exception('Lineage request not found');
      }

      final data = snapshot.data() ?? <String, dynamic>{};
      final currentStatus = (data['status'] ?? 'pending').toString();
      if (currentStatus != 'pending') {
        return;
      }

      await docRef.update({
        'status': accept ? 'accepted' : 'declined',
        'resolvedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!accept) return;

      final type = (data['type'] ?? '').toString();
      if (type == 'sponsor_link') {
        final sponseeId = (data['requesterId'] ?? '').toString();
        final sponsorId = (data['targetId'] ?? '').toString();

        if (sponseeId.isNotEmpty && sponsorId.isNotEmpty) {
          await setSponsorRelationship(
            sponseeId: sponseeId,
            sponsorId: sponsorId,
          );
        }
      } else if (type == 'lineage_tag') {
        final requesterId = (data['requesterId'] ?? '').toString();
        final targetId = (data['targetId'] ?? '').toString();

        if (requesterId.isNotEmpty && targetId.isNotEmpty) {
          await _firestore.runTransaction((transaction) async {
            final requesterRef = _usersCollection.doc(requesterId);
            final targetRef = _usersCollection.doc(targetId);

            transaction.set(requesterRef, {
              'lineageTagIds': FieldValue.arrayUnion([targetId]),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));

            transaction.set(targetRef, {
              'lineageTagIds': FieldValue.arrayUnion([requesterId]),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          });
        }
      }
    } catch (e) {
      throw Exception('Failed to respond to lineage request: $e');
    }
  }

  Future<void> cancelLineageRequest(String requestId) async {
    try {
      await _lineageRequestsCollection.doc(requestId).update({
        'status': 'cancelled',
        'resolvedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to cancel lineage request: $e');
    }
  }

  Future<void> setSponsorRelationship({
    required String sponseeId,
    required String sponsorId,
  }) async {
    if (sponseeId == sponsorId) {
      throw Exception('A user cannot sponsor themselves');
    }

    try {
      await _firestore.runTransaction((transaction) async {
        final sponseeRef = _usersCollection.doc(sponseeId);
        final sponsorRef = _usersCollection.doc(sponsorId);

        final sponseeSnapshot = await transaction.get(sponseeRef);
        if (!sponseeSnapshot.exists) {
          throw Exception('Sponsee not found');
        }

        final sponsorSnapshot = await transaction.get(sponsorRef);
        if (!sponsorSnapshot.exists) {
          throw Exception('Sponsor not found');
        }

        final sponseeData = sponseeSnapshot.data() ?? <String, dynamic>{};
        final oldSponsorId = (sponseeData['sponsorId'] ?? '').toString();

        transaction.update(sponseeRef, {
          'sponsorId': sponsorId,
          'sponsorConnectedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(sponsorRef, {
          'sponseeIds': FieldValue.arrayUnion([sponseeId]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (oldSponsorId.isNotEmpty && oldSponsorId != sponsorId) {
          final oldSponsorRef = _usersCollection.doc(oldSponsorId);
          transaction.set(oldSponsorRef, {
            'sponseeIds': FieldValue.arrayRemove([sponseeId]),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });
    } catch (e) {
      throw Exception('Failed to update sponsor relationship: $e');
    }
  }

  Future<void> removeSponsorRelationship(String sponseeId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final sponseeRef = _usersCollection.doc(sponseeId);
        final sponseeSnapshot = await transaction.get(sponseeRef);
        if (!sponseeSnapshot.exists) {
          return;
        }

        final data = sponseeSnapshot.data() ?? <String, dynamic>{};
        final sponsorId = (data['sponsorId'] ?? '').toString();

        if (sponsorId.isEmpty) {
          return;
        }

        final sponsorRef = _usersCollection.doc(sponsorId);

        transaction.update(sponseeRef, {
          'sponsorId': null,
          'sponsorConnectedAt': null,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(sponsorRef, {
          'sponseeIds': FieldValue.arrayRemove([sponseeId]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (e) {
      throw Exception('Failed to remove sponsor relationship: $e');
    }
  }

  Future<void> removeLineageTag({
    required String userId,
    required String taggedUserId,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final userRef = _usersCollection.doc(userId);
        final taggedRef = _usersCollection.doc(taggedUserId);

        transaction.set(userRef, {
          'lineageTagIds': FieldValue.arrayRemove([taggedUserId]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        transaction.set(taggedRef, {
          'lineageTagIds': FieldValue.arrayRemove([userId]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (e) {
      throw Exception('Failed to remove lineage tag: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchUsersByIds(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    const chunkSize = 10;

    for (var i = 0; i < userIds.length; i += chunkSize) {
      final chunk = userIds.sublist(i, min(i + chunkSize, userIds.length));

      final snapshot = await _usersCollection
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final doc in snapshot.docs) {
        results.add({'uid': doc.id, ...doc.data()});
      }
    }

    return results;
  }

  Future<List<Map<String, dynamic>>> fetchSponsees(String sponsorId) async {
    try {
      final doc = await _usersCollection.doc(sponsorId).get();
      if (!doc.exists) return [];

      final data = doc.data() ?? <String, dynamic>{};
      final ids = (data['sponseeIds'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .where((id) => id.isNotEmpty)
          .toList();

      return fetchUsersByIds(ids);
    } catch (e) {
      throw Exception('Failed to fetch sponsees: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchLineageTags(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      if (!doc.exists) return [];

      final data = doc.data() ?? <String, dynamic>{};
      final ids = (data['lineageTagIds'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .where((id) => id.isNotEmpty)
          .toList();

      return fetchUsersByIds(ids);
    } catch (e) {
      throw Exception('Failed to fetch lineage tags: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Sobriety Journey
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> updateSobrietyStartDate(String uid, DateTime startDate) async {
    try {
      await _usersCollection.doc(uid).update({
        'sobrietyStartDate': startDate,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update sobriety start date: $e');
    }
  }

  Future<void> addSobrietyMilestone(
    String uid,
    Map<String, dynamic> milestone,
  ) async {
    try {
      await _sobrietyJourneyCollection.add({
        'uid': uid,
        ...milestone,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add sobriety milestone: $e');
    }
  }

  Stream<QuerySnapshot> getSobrietyMilestones(String uid) {
    return _sobrietyJourneyCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Gratitude Posts
  // ────────────────────────────────────────────────────────────────────────────

  Future<String> addGratitudePost(String uid, Map<String, dynamic> post) async {
    try {
      final docRef = await _gratitudePostsCollection.add({
        'uid': uid,
        ...post,
        'createdAt': FieldValue.serverTimestamp(),
        'likes': 0,
        'isPublic': post['isPublic'] ?? false,
        'commentsCount': 0,
      });
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add gratitude post: $e');
    }
  }

  Future<void> updateGratitudePostAIReply(String postId, String aiReply) async {
    try {
      await _gratitudePostsCollection.doc(postId).update({
        'aiReply': aiReply,
        'aiReplyUpdatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update gratitude post AI reply: $e');
    }
  }

  Stream<QuerySnapshot> getUserGratitudePosts(String uid) {
    return _gratitudePostsCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> fetchRecentUserGratitudePosts(
    String uid, {
    int limit = 200,
  }) {
    return _gratitudePostsCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
  }

  Stream<QuerySnapshot> getPublicGratitudePosts() {
    return _gratitudePostsCollection
        .where('isPublic', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  Stream<QuerySnapshot> getUserGratitudePostsWithPrivate(String uid) {
    return _gratitudePostsCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> likeGratitudePost(String postId, String userId) async {
    try {
      await _gratitudePostsCollection.doc(postId).update({
        'likes': FieldValue.increment(1),
        'likedBy': FieldValue.arrayUnion([userId]),
      });
    } catch (e) {
      throw Exception('Failed to like gratitude post: $e');
    }
  }

  Future<void> unlikeGratitudePost(String postId, String userId) async {
    try {
      await _gratitudePostsCollection.doc(postId).update({
        'likes': FieldValue.increment(-1),
        'likedBy': FieldValue.arrayRemove([userId]),
      });
    } catch (e) {
      throw Exception('Failed to unlike gratitude post: $e');
    }
  }

  Future<String> addGratitudeComment(
    String postId,
    Map<String, dynamic> comment,
  ) async {
    final postRef = _gratitudePostsCollection.doc(postId);
    final commentRef = postRef.collection('comments').doc();

    try {
      await _firestore.runTransaction((transaction) async {
        final postSnapshot = await transaction.get(postRef);
        if (!postSnapshot.exists) {
          throw Exception('Gratitude post not found');
        }

        transaction.set(commentRef, {
          ...comment,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.update(postRef, {
          'commentsCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      return commentRef.id;
    } catch (e) {
      throw Exception('Failed to add gratitude comment: $e');
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getGratitudeComments(
    String postId, {
    int limit = 50,
  }) {
    return _gratitudePostsCollection
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .limit(limit)
        .snapshots();
  }

  Future<void> deleteGratitudePost(String postId) async {
    try {
      final commentsRef = _gratitudePostsCollection
          .doc(postId)
          .collection('comments');
      final commentsSnapshot = await commentsRef.get();

      if (commentsSnapshot.docs.isNotEmpty) {
        WriteBatch batch = _firestore.batch();
        int batchCount = 0;

        for (final doc in commentsSnapshot.docs) {
          batch.delete(doc.reference);
          batchCount++;

          if (batchCount >= 400) {
            await batch.commit();
            batch = _firestore.batch();
            batchCount = 0;
          }
        }

        if (batchCount > 0) {
          await batch.commit();
        }
      }

      await _gratitudePostsCollection.doc(postId).delete();
    } catch (e) {
      throw Exception('Failed to delete gratitude post: $e');
    }
  }

  Future<void> deleteGratitudeComment({
    required String postId,
    required String commentId,
    required String requesterUid,
  }) async {
    final postRef = _gratitudePostsCollection.doc(postId);
    final commentRef = postRef.collection('comments').doc(commentId);

    await _firestore.runTransaction((txn) async {
      final commentSnap = await txn.get(commentRef);
      if (!commentSnap.exists) return;
      final data = commentSnap.data() ?? {};
      final ownerUid = (data['uid'] ?? '').toString();
      if (ownerUid.isNotEmpty && ownerUid != requesterUid) {
        throw Exception('Not allowed to delete this comment');
      }

      txn.delete(commentRef);
      txn.update(postRef, {
        'commentsCount': FieldValue.increment(-1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamGratitudePost(
    String postId,
  ) {
    return _gratitudePostsCollection.doc(postId).snapshots();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Notifications
  // ────────────────────────────────────────────────────────────────────────────

  Future<String> addNotification({
    required String recipientUid,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final doc = await _notificationsCollection.add({
        'recipientUid': recipientUid,
        'type': type,
        'title': title,
        'body': body,
        'data': data ?? <String, dynamic>{},
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return doc.id;
    } catch (e) {
      throw Exception('Failed to add notification: $e');
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamUserNotifications(
    String uid, {
    int limit = 50,
  }) {
    final query = _notificationsCollection.where(
      'recipientUid',
      isEqualTo: uid,
    );
    return (limit > 0 ? query.limit(limit) : query).snapshots();
  }

  Future<void> markNotificationsRead(String uid, {List<String>? ids}) async {
    try {
      bool isReadValueTrue(dynamic value) {
        if (value == true) return true;
        if (value is String) return value.toLowerCase().trim() == 'true';
        return false;
      }

      if (ids != null && ids.isNotEmpty) {
        final batch = _firestore.batch();
        for (final id in ids) {
          final ref = _notificationsCollection.doc(id);
          batch.update(ref, {'read': true});
        }
        await batch.commit();
        return;
      }

      const pageSize = 500;
      QueryDocumentSnapshot<Map<String, dynamic>>? lastDoc;

      while (true) {
        Query<Map<String, dynamic>> query = _notificationsCollection
            .where('recipientUid', isEqualTo: uid)
            .orderBy(FieldPath.documentId)
            .limit(pageSize);
        if (lastDoc != null) {
          query = query.startAfterDocument(lastDoc);
        }

        final snapshot = await query.get();
        if (snapshot.docs.isEmpty) return;

        final batch = _firestore.batch();
        var writes = 0;

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final readValue = data['read'];
          if (!isReadValueTrue(readValue)) {
            batch.update(doc.reference, {'read': true});
            writes++;
          }
        }

        if (writes > 0) {
          await batch.commit();
        }

        if (snapshot.docs.length < pageSize) return;
        lastDoc = snapshot.docs.last;
      }
    } catch (e) {
      throw Exception('Failed to mark notifications read: $e');
    }
  }

  Future<void> deleteNotification(String id) async {
    try {
      await _notificationsCollection.doc(id).delete();
    } catch (e) {
      throw Exception('Failed to delete notification: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Lineage Placements
  // ────────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchLineagePlacements(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      final data = doc.data();
      if (data == null) return <Map<String, dynamic>>[];
      final placements = data['lineagePlacements'] as List<dynamic>? ?? [];
      return placements
          .whereType<Map>()
          .map((m) => m.cast<String, dynamic>())
          .toList();
    } catch (e) {
      throw Exception('Failed to load lineage placements: $e');
    }
  }

  Future<void> saveLineagePlacements(
    String uid,
    List<Map<String, dynamic>> placements,
  ) async {
    try {
      await _usersCollection.doc(uid).set({
        'lineagePlacements': placements,
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to save lineage placements: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Direct Messages
  // ────────────────────────────────────────────────────────────────────────────

  String buildDmThreadId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  Future<void> sendDirectMessage({
    required String threadId,
    required String fromUid,
    required String toUid,
    required String text,
    String? fromName,
    String? fromPhotoUrl,
    String? toName,
    String? toPhotoUrl,
  }) async {
    final threadRef = _dmThreadsCollection.doc(threadId);
    final messagesRef = threadRef.collection('messages');

    final now = FieldValue.serverTimestamp();
    final lastText = text.length > 140 ? '${text.substring(0, 140)}…' : text;
    final participantInfo = _buildDmParticipantInfo(
      fromUid: fromUid,
      fromName: fromName,
      fromPhotoUrl: fromPhotoUrl,
      toUid: toUid,
      toName: toName,
      toPhotoUrl: toPhotoUrl,
    );
    final threadData = <String, dynamic>{
      'participants': [fromUid, toUid],
      'updatedAt': now,
      'lastText': lastText,
      'lastFromUid': fromUid,
      if (participantInfo.isNotEmpty) 'participantInfo': participantInfo,
    };

    // Use a batch instead of a transaction. The transaction read on a
    // non-existent thread fails the security rule (resource == null).
    // set(merge: true) creates or updates without needing to read first.
    final batch = _firestore.batch();
    batch.set(
      threadRef,
      {...threadData, 'createdAt': now},
      SetOptions(merge: true),
    );

    final msgRef = messagesRef.doc();
    final messageData = <String, dynamic>{
      'fromUid': fromUid,
      'toUid': toUid,
      'text': text,
      'createdAt': now,
    };
    final trimmedFromName = (fromName ?? '').trim();
    final trimmedFromPhoto = (fromPhotoUrl ?? '').trim();
    if (trimmedFromName.isNotEmpty) messageData['fromName'] = trimmedFromName;
    if (trimmedFromPhoto.isNotEmpty) messageData['fromPhotoUrl'] = trimmedFromPhoto;
    batch.set(msgRef, messageData);

    await batch.commit();
  }

  Map<String, dynamic> _buildDmParticipantInfo({
    required String fromUid,
    required String toUid,
    String? fromName,
    String? fromPhotoUrl,
    String? toName,
    String? toPhotoUrl,
  }) {
    final info = <String, dynamic>{};

    void addParticipant(String uid, String? name, String? photoUrl) {
      final trimmedUid = uid.trim();
      if (trimmedUid.isEmpty) return;

      final participant = <String, dynamic>{};
      final trimmedName = (name ?? '').trim();
      final trimmedPhoto = (photoUrl ?? '').trim();

      if (trimmedName.isNotEmpty && trimmedName != trimmedUid) {
        participant['name'] = trimmedName;
      }
      if (trimmedPhoto.isNotEmpty) {
        participant['photoUrl'] = trimmedPhoto;
      }

      if (participant.isNotEmpty) {
        info[trimmedUid] = participant;
      }
    }

    addParticipant(fromUid, fromName, fromPhotoUrl);
    addParticipant(toUid, toName, toPhotoUrl);
    return info;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamDirectMessages(
    String threadId, {
    int limit = 200,
  }) {
    return _dmThreadsCollection
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamUserDmThreads(
    String uid, {
    int limit = 50,
  }) {
    return _dmThreadsCollection
        .where('participants', arrayContains: uid)
        .limit(limit)
        .snapshots();
  }

  /// Pushes a user's updated name / photo into every dm_thread they belong to
  /// so the conversation list always shows current info.
  Future<void> propagateProfileToThreads(
    String uid, {
    String? name,
    String? photoUrl,
  }) async {
    if (name == null && photoUrl == null) return;
    try {
      final threads = await _dmThreadsCollection
          .where('participants', arrayContains: uid)
          .get();
      if (threads.docs.isEmpty) return;

      const batchLimit = 500;
      var batch = _firestore.batch();
      var count = 0;

      for (final doc in threads.docs) {
        final updates = <String, dynamic>{};
        if (name != null) updates['participantInfo.$uid.name'] = name;
        if (photoUrl != null) {
          updates['participantInfo.$uid.photoUrl'] = photoUrl;
        }
        batch.update(doc.reference, updates);
        count++;
        if (count == batchLimit) {
          await batch.commit();
          batch = _firestore.batch();
          count = 0;
        }
      }
      if (count > 0) await batch.commit();
    } catch (_) {}
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Milestone Vault
  // ────────────────────────────────────────────────────────────────────────────

  String _milestoneVaultDocIdForSource({
    required String uid,
    required String sourceType,
    required String sourceId,
  }) {
    String sanitize(String value) {
      return value
          .trim()
          .replaceAll('/', '_')
          .replaceAll('\\', '_')
          .replaceAll('#', '_')
          .replaceAll('?', '_');
    }

    final safeUid = sanitize(uid);
    final safeType = sanitize(sourceType);
    final safeSourceId = sanitize(sourceId);
    return '${safeUid}_${safeType}_$safeSourceId';
  }

  Future<void> deleteMilestoneVaultEntriesForSource(
    String uid,
    String sourceId,
  ) async {
    try {
      final snapshot = await _milestoneVaultCollection
          .where('sourceId', isEqualTo: sourceId)
          .where('uid', isEqualTo: uid)
          .get();

      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete milestone entries: $e');
    }
  }

  Future<String> archiveMilestoneVaultEntry({
    required String uid,
    required Map<String, dynamic> entry,
  }) async {
    try {
      final docRef = await _milestoneVaultCollection.add({
        ...entry,
        'uid': uid,
        'capturedAt': entry['capturedAt'] ?? FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to archive milestone entry: $e');
    }
  }

  Future<String> upsertMilestoneVaultEntryForSource({
    required String uid,
    required String sourceType,
    required String sourceId,
    required Map<String, dynamic> entry,
  }) async {
    final docId = _milestoneVaultDocIdForSource(
      uid: uid,
      sourceType: sourceType,
      sourceId: sourceId,
    );
    final docRef = _milestoneVaultCollection.doc(docId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) {
          transaction.set(docRef, {
            ...entry,
            'uid': uid,
            'sourceType': sourceType,
            'sourceId': sourceId,
            'capturedAt': entry['capturedAt'] ?? FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return;
        }

        transaction.set(docRef, {
          ...entry,
          'uid': uid,
          'sourceType': sourceType,
          'sourceId': sourceId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      return docId;
    } catch (e) {
      throw Exception('Failed to upsert milestone entry: $e');
    }
  }

  Future<void> updateMilestoneVaultEntry(
    String entryId,
    Map<String, dynamic> data,
  ) async {
    if (data.isEmpty) return;

    try {
      await _milestoneVaultCollection.doc(entryId).set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update milestone entry: $e');
    }
  }

  Stream<QuerySnapshot> getMilestoneVaultEntries(
    String uid, {
    int limit = 200,
  }) {
    return _milestoneVaultCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Oracle
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> addOracleMessage(
    String uid,
    String sessionId,
    Map<String, dynamic> message,
  ) async {
    try {
      await _oracleMessagesCollection.add({
        'uid': uid,
        ...message,
        'sessionId': sessionId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add oracle message: $e');
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getSessionOracleMessages(
    String uid,
    String sessionId,
  ) {
    return _oracleMessagesCollection
        .where('uid', isEqualTo: uid)
        .where('sessionId', isEqualTo: sessionId)
        .snapshots();
  }

  Future<String> createOracleSession(String uid, {String? title}) async {
    try {
      final docRef = _oracleSessionsCollection.doc();
      await docRef.set({
        'uid': uid,
        'title': title ?? 'New chat',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessagePreview': '',
      });
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create oracle session: $e');
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserOracleSessions(
    String uid,
  ) {
    return _oracleSessionsCollection
        .where('uid', isEqualTo: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Future<void> updateOracleSession(
    String uid,
    String sessionId,
    Map<String, dynamic> data,
  ) async {
    if (data.isEmpty) return;

    try {
      final payload = <String, dynamic>{
        ...data,
        'uid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _oracleSessionsCollection.doc(sessionId).update(payload);
    } catch (e) {
      throw Exception('Failed to update oracle session: $e');
    }
  }

  Future<void> deleteOracleSession(String uid, String sessionId) async {
    try {
      final batch = _firestore.batch();
      final sessionRef = _oracleSessionsCollection.doc(sessionId);
      batch.delete(sessionRef);

      final messageSnapshot = await _oracleMessagesCollection
          .where('uid', isEqualTo: uid)
          .where('sessionId', isEqualTo: sessionId)
          .get();

      for (final doc in messageSnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete oracle session: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // 12 Steps
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> updateStepProgress(
    String uid,
    int stepNumber,
    Map<String, dynamic> progress,
  ) async {
    try {
      await _stepsProgressCollection.doc('${uid}_step_$stepNumber').set({
        'uid': uid,
        'stepNumber': stepNumber,
        ...progress,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update step progress: $e');
    }
  }

  Future<Map<String, dynamic>?> getStepProgress(
    String uid,
    int stepNumber,
  ) async {
    try {
      final doc = await _stepsProgressCollection
          .doc('${uid}_step_$stepNumber')
          .get();
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      throw Exception('Failed to get step progress: $e');
    }
  }

  Stream<QuerySnapshot> getAllStepsProgress(String uid) {
    return _stepsProgressCollection
        .where('uid', isEqualTo: uid)
        .orderBy('stepNumber')
        .snapshots();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Memory Timeline / Journal
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> addMemoryTimeline(
    String uid,
    Map<String, dynamic> timeline,
  ) async {
    try {
      await _memoryTimelinesCollection.add({
        'uid': uid,
        ...timeline,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add memory timeline: $e');
    }
  }

  Stream<QuerySnapshot> getUserMemoryTimelines(String uid) {
    return _memoryTimelinesCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> saveMemoryJournalEntry(
    String uid,
    Map<String, dynamic> entry,
  ) async {
    try {
      await _memoryJournalCollection.add({
        'uid': uid,
        ...entry,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to save memory journal entry: $e');
    }
  }

  Stream<QuerySnapshot> getUserMemoryJournalEntries(String uid) {
    return _memoryJournalCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Frequency Practices
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> updateFrequencyPractice(
    String uid,
    String practiceId,
    Map<String, dynamic> practice,
  ) async {
    try {
      await _frequencyPracticesCollection.doc('${uid}_$practiceId').set({
        'uid': uid,
        'practiceId': practiceId,
        ...practice,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update frequency practice: $e');
    }
  }

  Stream<QuerySnapshot> getUserFrequencyPractices(String uid) {
    return _frequencyPracticesCollection
        .where('uid', isEqualTo: uid)
        .snapshots();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Emergency Contacts
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> saveEmergencyContacts(
    String uid,
    List<Map<String, dynamic>> contacts,
  ) async {
    try {
      await _usersCollection.doc(uid).update({
        'emergencyContacts': contacts,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to save emergency contacts: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getEmergencyContacts(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      final data = doc.data();
      return List<Map<String, dynamic>>.from(data?['emergencyContacts'] ?? []);
    } catch (e) {
      throw Exception('Failed to get emergency contacts: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Analytics / Export / Delete
  // ────────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getUserStatistics(String uid) async {
    try {
      final userProfile = await getUserProfile(uid);
      if (userProfile == null) throw Exception('User profile not found');

      final sobrietyStartDate = userProfile['sobrietyStartDate'] != null
          ? (userProfile['sobrietyStartDate'] as Timestamp).toDate()
          : DateTime.now();
      final now = DateTime.now();
      final sobrietyDuration = now.difference(sobrietyStartDate);

      final gratitudeSnapshot = await _gratitudePostsCollection
          .where('uid', isEqualTo: uid)
          .get();

      final oracleSnapshot = await _oracleMessagesCollection
          .where('uid', isEqualTo: uid)
          .get();

      final stepsSnapshot = await _stepsProgressCollection
          .where('uid', isEqualTo: uid)
          .where('isCompleted', isEqualTo: true)
          .get();

      return {
        'sobrietyDays': sobrietyDuration.inDays,
        'sobrietyHours': sobrietyDuration.inHours % 24,
        'sobrietyMinutes': sobrietyDuration.inMinutes % 60,
        'gratitudePostsCount': gratitudeSnapshot.docs.length,
        'oracleMessagesCount': oracleSnapshot.docs.length,
        'completedStepsCount': stepsSnapshot.docs.length,
        'totalSteps': 12,
      };
    } catch (e) {
      throw Exception('Failed to get user statistics: $e');
    }
  }

  Future<Map<String, dynamic>> exportUserData(String uid) async {
    try {
      final userProfile = await getUserProfile(uid);
      final gratitudePosts = await _gratitudePostsCollection
          .where('uid', isEqualTo: uid)
          .get();
      final oracleMessages = await _oracleMessagesCollection
          .where('uid', isEqualTo: uid)
          .get();
      final oracleSessions = await _oracleSessionsCollection
          .where('uid', isEqualTo: uid)
          .get();
      final stepsProgress = await _stepsProgressCollection
          .where('uid', isEqualTo: uid)
          .get();
      final memoryTimelines = await _memoryTimelinesCollection
          .where('uid', isEqualTo: uid)
          .get();

      return {
        'userProfile': userProfile,
        'gratitudePosts': gratitudePosts.docs.map((d) => d.data()).toList(),
        'oracleMessages': oracleMessages.docs.map((d) => d.data()).toList(),
        'oracleSessions': oracleSessions.docs.map((d) => d.data()).toList(),
        'stepsProgress': stepsProgress.docs.map((d) => d.data()).toList(),
        'memoryTimelines': memoryTimelines.docs.map((d) => d.data()).toList(),
        'exportedAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      throw Exception('Failed to export user data: $e');
    }
  }

  Future<void> deleteUserData(String uid) async {
    try {
      await _usersCollection.doc(uid).delete();

      final gratitudeBatch = _firestore.batch();
      final gratitudeDocs = await _gratitudePostsCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in gratitudeDocs.docs) {
        gratitudeBatch.delete(doc.reference);
      }
      await gratitudeBatch.commit();

      final oracleBatch = _firestore.batch();
      final oracleDocs = await _oracleMessagesCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in oracleDocs.docs) {
        oracleBatch.delete(doc.reference);
      }
      await oracleBatch.commit();

      final sessionBatch = _firestore.batch();
      final sessionDocs = await _oracleSessionsCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in sessionDocs.docs) {
        sessionBatch.delete(doc.reference);
      }
      await sessionBatch.commit();

      final milestoneBatch = _firestore.batch();
      final milestoneDocs = await _milestoneVaultCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in milestoneDocs.docs) {
        milestoneBatch.delete(doc.reference);
      }
      await milestoneBatch.commit();

      final stepsBatch = _firestore.batch();
      final stepsDocs = await _stepsProgressCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in stepsDocs.docs) {
        stepsBatch.delete(doc.reference);
      }
      await stepsBatch.commit();

      final memoryBatch = _firestore.batch();
      final memoryDocs = await _memoryTimelinesCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in memoryDocs.docs) {
        memoryBatch.delete(doc.reference);
      }
      await memoryBatch.commit();

      final frequencyBatch = _firestore.batch();
      final frequencyDocs = await _frequencyPracticesCollection
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in frequencyDocs.docs) {
        frequencyBatch.delete(doc.reference);
      }
      await frequencyBatch.commit();
    } catch (e) {
      throw Exception('Failed to delete user data: $e');
    }
  }

  Future<void> softDeleteUserAccount(String uid) async {
    await _usersCollection.doc(uid).update({
      'isActive': false,
      'removedAt': FieldValue.serverTimestamp(),
      'deactivatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reactivateUserAccount(String uid) async {
    await _usersCollection.doc(uid).update({
      'isActive': true,
      'removedAt': FieldValue.delete(),
      'deactivatedAt': FieldValue.delete(),
    });
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Recipients
  // ────────────────────────────────────────────────────────────────────────────

  Stream<List<RecipientContact>> streamRecipients(String uid) {
    return _recipientsCol(uid)
        .orderBy('role')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RecipientContact.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> upsertRecipient({
    required String uid,
    required String role,
    required String name,
    required String email,
    String phone = '',
  }) async {
    if (!kRecipientRoles.contains(role)) {
      throw ArgumentError('Invalid role: $role');
    }
    await _recipientsCol(uid).doc(role).set({
      'role': role,
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteRecipient({
    required String uid,
    required String role,
  }) async {
    await _recipientsCol(uid).doc(role).delete();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Friends
  // ────────────────────────────────────────────────────────────────────────────

  CollectionReference<Map<String, dynamic>> _friendRequestsCol(String uid) =>
      _usersCollection.doc(uid).collection('friend_requests');

  CollectionReference<Map<String, dynamic>> _friendsCol(String uid) =>
      _usersCollection.doc(uid).collection('friends');

  Future<void> sendFriendRequest({
    required String fromUid,
    required String toUid,
    String? fromName,
    String? fromPhotoUrl,
  }) async {
    final resolvedFromName = await _resolveUserName(
      uid: fromUid,
      displayName: fromName,
    );

    final reqRef = _friendRequestsCol(toUid).doc(fromUid);
    await reqRef.set({
      'fromUid': fromUid,
      'fromName': resolvedFromName,
      'fromPhotoUrl': fromPhotoUrl,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await addNotification(
      recipientUid: toUid,
      type: 'friend_request',
      title: 'New friend request',
      body: '$resolvedFromName wants to connect.',
      data: {'fromUid': fromUid, 'fromName': resolvedFromName},
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamFriendRequests(
    String uid, {
    int limit = 50,
  }) {
    return _friendRequestsCol(uid).limit(limit).snapshots();
  }

  Stream<List<Map<String, String>>> streamFriends(
    String uid, {
    int limit = 50,
  }) {
    return _friendsCol(uid).limit(limit).snapshots().asyncMap((
      snapshot,
    ) async {
      try {
        final sortedDocs = [...snapshot.docs]..sort((a, b) {
            final aTs = a.data()['createdAt'];
            final bTs = b.data()['createdAt'];
            if (aTs is Timestamp && bTs is Timestamp) {
              return bTs.compareTo(aTs);
            }
            return 0;
          });

        final result = <Map<String, String>>[];
        for (final doc in sortedDocs) {
          final data = doc.data();
          final friendUid = (data['uid']?.toString() ?? doc.id).trim();
          if (friendUid.isEmpty) continue;

          // Use the name/photo written into the friend doc at acceptance time.
          // Only fall back to a live user-profile lookup when the name is empty,
          // and cap that lookup with a timeout so a stalled network call on iOS
          // cannot block the entire stream indefinitely.
          String name = (data['name'] ?? '').toString().trim();
          String photo = (data['photoUrl'] ?? '').toString().trim();

          if (name.isEmpty) {
            try {
              final userDoc = await _usersCollection
                  .doc(friendUid)
                  .get()
                  .timeout(const Duration(seconds: 5));
              final userData = userDoc.data();
              if (userData != null) {
                name = [
                  (userData['fullName'] ?? '').toString().trim(),
                  (userData['displayName'] ?? '').toString().trim(),
                  (userData['name'] ?? '').toString().trim(),
                ].firstWhere((v) => v.isNotEmpty, orElse: () => '');
                if (photo.isEmpty) {
                  photo = (userData['profilePhotoUrl'] ?? '').toString().trim();
                }
              }
            } catch (_) {}
          }

          result.add(<String, String>{
            'uid': friendUid,
            'name': name.isNotEmpty ? name : 'Friend',
            'photoUrl': photo,
          });
        }
        return result;
      } catch (e) {
        debugPrint('[streamFriends] asyncMap error: $e');
        return <Map<String, String>>[];
      }
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamFriendRequestNotifications(
    String uid, {
    int limit = 50,
  }) {
    return _notificationsCollection
        .where('recipientUid', isEqualTo: uid)
        .where('type', isEqualTo: 'friend_request')
        .limit(limit)
        .snapshots();
  }

  Future<void> acceptFriendRequest({
    required String currentUid,
    required String fromUid,
    String? fromName,
    String? currentName,
    String? fromPhotoUrl,
    String? currentPhotoUrl,
  }) async {
    final currentFriends = _friendsCol(currentUid).doc(fromUid);
    final otherFriends = _friendsCol(fromUid).doc(currentUid);
    final requestDoc = _friendRequestsCol(currentUid).doc(fromUid);

    await _firestore.runTransaction((txn) async {
      txn.set(currentFriends, {
        'uid': fromUid,
        'name': fromName ?? '',
        'photoUrl': fromPhotoUrl ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      txn.set(otherFriends, {
        'uid': currentUid,
        'name': currentName ?? '',
        'photoUrl': currentPhotoUrl ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      txn.delete(requestDoc);

      txn.update(_usersCollection.doc(currentUid), {
        'friendsCount': FieldValue.increment(1),
      });
      txn.update(_usersCollection.doc(fromUid), {
        'friendsCount': FieldValue.increment(1),
      });
    });

    await addNotification(
      recipientUid: fromUid,
      type: 'friend_request_accept',
      title: 'Friend request accepted',
      body: '${currentName ?? 'Someone'} accepted your request.',
      data: {'fromUid': currentUid, 'fromName': currentName ?? ''},
    );
  }

  Future<void> declineFriendRequest({
    required String currentUid,
    required String fromUid,
  }) async {
    final requestDoc = _friendRequestsCol(currentUid).doc(fromUid);
    await requestDoc.delete();
  }

  Future<void> unfriend({
    required String currentUid,
    required String otherUid,
  }) async {
    final currentFriends = _friendsCol(currentUid).doc(otherUid);
    final otherFriends = _friendsCol(otherUid).doc(currentUid);

    await _firestore.runTransaction((txn) async {
      txn.delete(currentFriends);
      txn.delete(otherFriends);
      txn.update(_usersCollection.doc(currentUid), {
        'friendsCount': FieldValue.increment(-1),
      });
      txn.update(_usersCollection.doc(otherUid), {
        'friendsCount': FieldValue.increment(-1),
      });
    });
  }

  Future<FriendStatus> getFriendStatus({
    required String currentUid,
    required String otherUid,
  }) async {
    final friendSnap = await _friendsCol(currentUid).doc(otherUid).get();
    if (friendSnap.exists) return FriendStatus.friends;

    final incomingReq = await _friendRequestsCol(
      currentUid,
    ).doc(otherUid).get();
    if (incomingReq.exists) return FriendStatus.incomingRequest;

    final outgoingReq = await _friendRequestsCol(
      otherUid,
    ).doc(currentUid).get();
    if (outgoingReq.exists) return FriendStatus.outgoingRequest;

    return FriendStatus.none;
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Helpers
  // ────────────────────────────────────────────────────────────────────────────

  Future<String> _createUniqueLineageLinkCode() async {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

    for (var attempt = 0; attempt < 8; attempt++) {
      final candidate = List.generate(
        6,
        (_) => characters[_random.nextInt(characters.length)],
      ).join();

      final existing = await _usersCollection
          .where('lineageLinkCode', isEqualTo: candidate)
          .limit(1)
          .get();

      if (existing.docs.isEmpty) return candidate;
    }

    final fallback = DateTime.now().millisecondsSinceEpoch
        .toRadixString(36)
        .toUpperCase();
    return fallback.substring(0, min(6, fallback.length));
  }

  List<String> _buildSearchKeywords(String fullName, String email) {
    final keywords = <String>{};
    final lowerName = fullName.toLowerCase().trim();

    if (lowerName.isNotEmpty) {
      keywords.addAll(_generateKeywordPrefixes(lowerName));
      for (final part in lowerName.split(RegExp(r'\s+'))) {
        if (part.isNotEmpty) {
          keywords.addAll(_generateKeywordPrefixes(part));
        }
      }
    }

    final lowerEmail = email.toLowerCase().trim();
    if (lowerEmail.isNotEmpty) {
      keywords.add(lowerEmail);
      keywords.addAll(_generateKeywordPrefixes(lowerEmail));
    }

    return keywords.where((k) => k.isNotEmpty).toSet().toList();
  }

  List<String> _generateKeywordPrefixes(String value) {
    final sanitized = value.replaceAll(RegExp(r'[^a-z0-9]'), '');
    final results = <String>[];
    for (var i = 1; i <= sanitized.length; i++) {
      results.add(sanitized.substring(0, i));
    }
    return results;
  }

  String _normalizeSearchTerm(String value) {
    return value.toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  Future<String> _resolveUserName({
    required String uid,
    String? displayName,
    String fallback = 'Someone',
  }) async {
    final trimmedDisplayName = (displayName ?? '').trim();
    if (trimmedDisplayName.isNotEmpty) return trimmedDisplayName;

    try {
      final profileDoc = await _usersCollection.doc(uid).get();
      final profileName = (profileDoc.data()?['fullName'] ?? '')
          .toString()
          .trim();
      if (profileName.isNotEmpty) return profileName;
    } catch (_) {}

    return fallback;
  }
}

enum FriendStatus { none, outgoingRequest, incomingRequest, friends }
