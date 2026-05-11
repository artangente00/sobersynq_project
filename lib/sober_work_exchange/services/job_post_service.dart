import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/work_exchange_model.dart';

/// Service for managing work/service exchange posts in Firestore
/// Handles CRUD operations and real-time updates for job listings
class JobPostService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'work_service_exchange';

  /// Get reference to the work exchange collection
  CollectionReference get _collection =>
      _firestore.collection(_collectionName);

  /// Create a new job post
  /// Returns the document ID of the created post
  Future<String> createPost(WorkExchangePost post) async {
    try {
      final docRef = await _collection.add(post.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create job post: $e');
    }
  }

  /// Update an existing job post
  Future<void> updatePost(WorkExchangePost post) async {
    try {
      final updatedPost = post.copyWith(
        updatedAt: DateTime.now(),
      );
      await _collection.doc(post.id).update(updatedPost.toFirestore());
    } catch (e) {
      throw Exception('Failed to update job post: $e');
    }
  }

  /// Delete a job post (soft delete by marking inactive)
  Future<void> deletePost(String postId) async {
    try {
      await _collection.doc(postId).update({
        'isActive': false,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to delete job post: $e');
    }
  }

  /// Hard delete a job post (permanent removal)
  Future<void> permanentlyDeletePost(String postId) async {
    try {
      await _collection.doc(postId).delete();
    } catch (e) {
      throw Exception('Failed to permanently delete job post: $e');
    }
  }

  /// Get a single job post by ID
  Future<WorkExchangePost?> getPostById(String postId) async {
    try {
      final doc = await _collection.doc(postId).get();
      if (!doc.exists) return null;
      return WorkExchangePost.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get job post: $e');
    }
  }

  /// Stream a single job post (real-time updates)
  Stream<WorkExchangePost?> streamPostById(String postId) {
    return _collection.doc(postId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return WorkExchangePost.fromFirestore(doc);
    });
  }

  /// Get all active posts by a specific user
  Future<List<WorkExchangePost>> getUserPosts(String userId) async {
    try {
      final snapshot = await _collection
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get user posts: $e');
    }
  }

  /// Get all active job posts (no filtering)
  /// Limited to 50 results for performance
  Future<List<WorkExchangePost>> getAllActivePosts({int limit = 50}) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get active posts: $e');
    }
  }

  /// Stream all active posts (real-time updates)
  Stream<List<WorkExchangePost>> streamActivePosts({int limit = 50}) {
    return _collection
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WorkExchangePost.fromFirestore(doc))
            .toList());
  }

  /// Filter posts by post type (seeking vs offering)
  Future<List<WorkExchangePost>> getPostsByType(
    PostType postType, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .where('postType', isEqualTo: postType.name)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get posts by type: $e');
    }
  }

  /// Filter posts by job type
  Future<List<WorkExchangePost>> getPostsByJobType(
    JobType jobType, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .where('jobType', isEqualTo: jobType.name)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get posts by job type: $e');
    }
  }

  /// Filter posts by category
  Future<List<WorkExchangePost>> getPostsByCategory(
    JobCategory category, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .where('category', isEqualTo: category.name)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get posts by category: $e');
    }
  }

  /// Filter posts by pay type (volunteer vs paid)
  Future<List<WorkExchangePost>> getPostsByPayType(
    PayType payType, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .where('payType', isEqualTo: payType.name)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get posts by pay type: $e');
    }
  }

  /// Get posts starting after a specific date
  Future<List<WorkExchangePost>> getPostsStartingAfter(
    DateTime date, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .where('startDate', isGreaterThanOrEqualTo: Timestamp.fromDate(date))
          .orderBy('startDate', descending: false)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get posts by start date: $e');
    }
  }

  /// Increment view count for a post
  Future<void> incrementViewCount(String postId) async {
    try {
      await _collection.doc(postId).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      // Silently fail - view count is not critical
      print('Failed to increment view count: $e');
    }
  }

  /// Add a user to the interested users list
  Future<void> expressInterest(String postId, String userId) async {
    try {
      await _collection.doc(postId).update({
        'interestedUserIds': FieldValue.arrayUnion([userId]),
      });
    } catch (e) {
      throw Exception('Failed to express interest: $e');
    }
  }

  /// Remove a user from the interested users list
  Future<void> removeInterest(String postId, String userId) async {
    try {
      await _collection.doc(postId).update({
        'interestedUserIds': FieldValue.arrayRemove([userId]),
      });
    } catch (e) {
      throw Exception('Failed to remove interest: $e');
    }
  }

  /// Check if a user has expressed interest in a post
  Future<bool> hasExpressedInterest(String postId, String userId) async {
    try {
      final post = await getPostById(postId);
      return post?.interestedUserIds.contains(userId) ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Get posts that a user has expressed interest in
  Future<List<WorkExchangePost>> getInterestedPosts(String userId) async {
    try {
      final snapshot = await _collection
          .where('isActive', isEqualTo: true)
          .where('interestedUserIds', arrayContains: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get interested posts: $e');
    }
  }

  /// Setup required Firestore indexes
  /// Add these to your firestore.indexes.json file:
  /// {
  ///   "collectionGroup": "work_service_exchange",
  ///   "queryScope": "COLLECTION",
  ///   "fields": [
  ///     { "fieldPath": "isActive", "order": "ASCENDING" },
  ///     { "fieldPath": "createdAt", "order": "DESCENDING" }
  ///   ]
  /// }
  /// Additional indexes for filtering by postType, jobType, category, payType
}
