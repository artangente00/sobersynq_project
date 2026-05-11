import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../gratitude/presentation/controllers/gratitude_controller.dart';
import '../../../../routes/app_routes.dart';

class PublicProfileController extends GetxController {
  PublicProfileController({
    required this.userId,
    this.initialDisplayName,
    this.initialPhotoUrl,
  });

  final String userId;
  final String? initialDisplayName;
  final String? initialPhotoUrl;
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();
  late final GratitudeController gratitudeController;
  StreamSubscription? _postsSub;
  StreamSubscription? _friendsSub;
  StreamSubscription? _friendStatusSub;

  final RxString displayName = 'Community Member'.obs;
  final RxString bio = ''.obs;
  final RxnString photoUrl = RxnString();
  final RxnString coverPhotoUrl = RxnString();
  final Rx<DateTime?> joinedAt = Rx<DateTime?>(null);
  final RxBool isLoading = true.obs;
  final RxList<GratitudePost> posts = <GratitudePost>[].obs;
  final RxInt friendsCount = 0.obs;
  final RxInt postsCount = 0.obs;
  final RxBool friendRequestSent = false.obs;
  final RxBool isFriend = false.obs;
  final RxBool hasIncomingRequest = false.obs;
  final RxList<FriendSummary> friends = <FriendSummary>[].obs;

  bool get isCurrentUser => _authService.currentUser?.uid == userId;

  @override
  void onInit() {
    super.onInit();
    applySeedData(
      displayNameSeed: initialDisplayName,
      photoUrlSeed: initialPhotoUrl,
    );
    gratitudeController = _resolveGratitudeController();
    _loadProfile();
    _listenToUserPosts();
    _listenToFriends();
    _listenFriendStatus();
  }

  void applySeedData({String? displayNameSeed, String? photoUrlSeed}) {
    final seededName = (displayNameSeed ?? '').trim();
    if (seededName.isNotEmpty &&
        (displayName.value.trim().isEmpty ||
            displayName.value == 'Community Member')) {
      displayName.value = seededName;
    }

    final seededPhoto = (photoUrlSeed ?? '').trim();
    if (seededPhoto.isNotEmpty && (photoUrl.value ?? '').trim().isEmpty) {
      photoUrl.value = seededPhoto;
    }
  }

  GratitudeController _resolveGratitudeController() {
    try {
      return Get.find<GratitudeController>();
    } catch (_) {
      return Get.put(GratitudeController());
    }
  }

  Future<void> _loadProfile() async {
    isLoading.value = true;
    try {
      final currentUser = _authService.currentUser;
      if (isCurrentUser) {
        final authName = (currentUser?.displayName ?? '').trim();
        if (authName.isNotEmpty) {
          displayName.value = authName;
        } else {
          final authEmail = (currentUser?.email ?? '').trim();
          if (authEmail.isNotEmpty) {
            displayName.value = authEmail.split('@').first;
          }
        }

        // Do NOT seed photoUrl from Auth here — Firestore is the source of
        // truth for profile photos. Google sign-in overwrites Auth photoURL
        // with the Google avatar, so using it eagerly causes the wrong photo
        // to flash. Let the Firestore load below set the authoritative photo.

        joinedAt.value = currentUser?.metadata.creationTime;
      }

      final data = await _firestoreService.getUserProfile(userId);
      if (data != null) {
        final name = _resolveDisplayName(data);
        if (name.isNotEmpty) {
          displayName.value = name;
        }
        bio.value = (data['bio'] ?? '').toString().trim();

        final resolvedPhotoUrl = await _resolveStorageImageUrl(
          candidateUrl: (data['profilePhotoUrl'] ?? '').toString(),
          storagePath: (data['profilePhotoPath'] ?? '').toString(),
        );
        if (resolvedPhotoUrl != null && resolvedPhotoUrl.isNotEmpty) {
          photoUrl.value = resolvedPhotoUrl;
        } else if (isCurrentUser) {
          // Fallback to Auth photo only if Firestore has absolutely nothing.
          final authPhoto = (currentUser?.photoURL ?? '').trim();
          if (authPhoto.isNotEmpty) {
            photoUrl.value = authPhoto;
          }
        }

        final resolvedCoverUrl = await _resolveStorageImageUrl(
          candidateUrl: (data['coverPhotoUrl'] ?? '').toString(),
          storagePath: (data['coverPhotoPath'] ?? '').toString(),
        );
        if (resolvedCoverUrl != null && resolvedCoverUrl.isNotEmpty) {
          coverPhotoUrl.value = resolvedCoverUrl;
        }

        // friendsCount is driven by the live friends snapshot listener,
        // not the denormalized counter which can be out of sync.

        final created = data['createdAt'];
        if (created is Timestamp) {
          joinedAt.value = created.toDate();
        } else if (created is DateTime) {
          joinedAt.value = created;
        }
      }
    } catch (e) {
      debugPrint('Failed to load community profile: $e');
    } finally {
      isLoading.value = false;
    }

  }

  String _resolveDisplayName(Map<String, dynamic> data) {
    final candidates = [
      data['fullName'],
      data['displayName'],
      data['name'],
      if (isCurrentUser) _authService.currentUser?.displayName,
      (data['email'] ?? '').toString().contains('@')
          ? data['email'].toString().split('@').first
          : null,
      if (isCurrentUser)
        (_authService.currentUser?.email ?? '').contains('@')
            ? _authService.currentUser?.email?.split('@').first
            : null,
      // Use the seeded name (from navigation args) as last resort so Firestore-
      // empty profiles still show whatever name the caller already had for them
      // rather than falling all the way back to 'Community Member'.
      initialDisplayName,
    ];

    for (final candidate in candidates) {
      final value = (candidate ?? '').toString().trim();
      if (value.isNotEmpty && value != 'Community Member') return value;
    }

    // Return empty so the caller keeps whatever displayName was already set.
    return '';
  }

  Future<String?> _resolveStorageImageUrl({
    required String candidateUrl,
    required String storagePath,
  }) async {
    final trimmedUrl = candidateUrl.trim();
    if (trimmedUrl.isNotEmpty) {
      if (trimmedUrl.startsWith('http://') ||
          trimmedUrl.startsWith('https://')) {
        return trimmedUrl;
      }

      if (trimmedUrl.startsWith('gs://')) {
        try {
          return await FirebaseStorage.instance
              .refFromURL(trimmedUrl)
              .getDownloadURL();
        } catch (_) {}
      }

      final normalizedPath = trimmedUrl.startsWith('/')
          ? trimmedUrl.substring(1)
          : trimmedUrl;
      if (!normalizedPath.contains('://') && normalizedPath.contains('/')) {
        try {
          return await FirebaseStorage.instance
              .ref(normalizedPath)
              .getDownloadURL();
        } catch (_) {}
      }
    }

    final trimmedStoragePath = storagePath.trim();
    if (trimmedStoragePath.isEmpty) return null;

    try {
      return await FirebaseStorage.instance
          .ref(trimmedStoragePath)
          .getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  void _listenFriendStatus() {
    final current = _authService.currentUser;
    if (current == null || current.uid == userId) return;

    final currentUid = current.uid;
    final firestore = FirebaseFirestore.instance;

    // Real-time stream on the friendship document so the button always
    // reflects the current state — even when this controller is reused
    // across navigations (e.g., returning from the friend requests page).
    _friendStatusSub = firestore
        .collection('users')
        .doc(currentUid)
        .collection('friends')
        .doc(userId)
        .snapshots()
        .listen((snap) {
      if (snap.exists) {
        isFriend.value = true;
        friendRequestSent.value = false;
        hasIncomingRequest.value = false;
      } else {
        isFriend.value = false;
        // Only do the one-time check for request states when not friends.
        _refreshRequestStatus(currentUid);
      }
    }, onError: (e) {
      debugPrint('[PublicProfile] _listenFriendStatus error: $e');
    });
  }

  Future<void> _refreshRequestStatus(String currentUid) async {
    try {
      final status = await _firestoreService.getFriendStatus(
        currentUid: currentUid,
        otherUid: userId,
      );
      hasIncomingRequest.value = status == FriendStatus.incomingRequest;
      friendRequestSent.value = status == FriendStatus.outgoingRequest;
    } catch (e) {
      debugPrint('[PublicProfile] _refreshRequestStatus error: $e');
    }
  }

  void _listenToUserPosts() {
    _postsSub = _firestoreService.getUserGratitudePosts(userId).listen((
      snapshot,
    ) {
      final currentUid = _authService.currentUser?.uid;
      final mapped =
          snapshot.docs
              .map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final isPublic = data['isPublic'] ?? true;
                if (!isCurrentUser && !isPublic) return null;

                final likedBy = data['likedBy'] as List<dynamic>? ?? [];
                final isLikedByCurrentUser =
                    currentUid != null && likedBy.contains(currentUid);

                return GratitudePost(
                  id: doc.id,
                  content: (data['content'] ?? '').toString(),
                  author: data['isAnonymous'] == true
                      ? 'Anonymous'
                      : (isCurrentUser
                            ? 'You'
                            : (data['authorName'] ?? 'Community Member')),
                  authorUid: data['uid'] as String?,
                  isAnonymous: data['isAnonymous'] ?? false,
                  isPublic: isPublic,
                  timestamp: data['createdAt'] is Timestamp
                      ? (data['createdAt'] as Timestamp).toDate()
                      : DateTime.now(),
                  hearts: (data['likes'] ?? 0) as int,
                  isLiked: isLikedByCurrentUser,
                  likedByIds: likedBy.map((item) => item.toString()).toList(),
                  commentCount: (data['commentsCount'] ?? 0) as int,
                  aiReply: data['aiReply'] as String?,
                  media: _mapMediaList(data['media']),
                  authorPhotoUrl: data['authorPhotoUrl'] as String?,
                );
              })
              .whereType<GratitudePost>()
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

      posts.assignAll(mapped);
      postsCount.value = mapped.length;
    });
  }

  void _listenToFriends() {
    _friendsSub?.cancel();
    _friendsSub = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('friends')
        .limit(50)
        .snapshots()
        .listen(
      (snapshot) {
        final mapped = snapshot.docs
            .map((doc) {
              final data = doc.data();
              final uid = (data['uid']?.toString() ?? doc.id).trim();
              if (uid.isEmpty) return null;
              final name = (data['name'] ?? '').toString().trim();
              final photo = (data['photoUrl'] ?? '').toString().trim();
              return FriendSummary(
                uid: uid,
                name: name.isNotEmpty ? name : 'Friend',
                photoUrl: photo.isNotEmpty ? photo : null,
              );
            })
            .whereType<FriendSummary>()
            .toList();

        friends.assignAll(mapped);
        friendsCount.value = mapped.length;
      },
      onError: (e) {
        debugPrint('[PublicProfile] _listenToFriends error: $e');
      },
    );
  }

  String joinedLabel() {
    final date = joinedAt.value;
    if (date == null) return 'Joined community';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return 'Member since ${months[date.month - 1]} ${date.year}';
  }

  void onFriendButtonPressed() {
    if (friendRequestSent.value) {
      _cancelFriendRequest();
    } else {
      sendFriendRequest();
    }
  }

  void sendFriendRequest() {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Sign in required',
        'Please sign in to send friend requests.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.accentPurple.withOpacity(0.9),
        colorText: Colors.white,
      );
      return;
    }

    unawaited(
      _firestoreService.sendFriendRequest(
        fromUid: currentUser.uid,
        toUid: userId,
        fromName: currentUser.displayName ?? 'Someone',
        fromPhotoUrl: currentUser.photoURL,
      ),
    );

    friendRequestSent.value = true;

    Get.snackbar(
      'Friend request sent',
      'We\'ll let ${displayName.value} know you want to connect.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppTheme.accentPurple.withOpacity(0.9),
      colorText: Colors.white,
    );
  }

  void _cancelFriendRequest() {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    friendRequestSent.value = false;

    unawaited(
      _firestoreService.addNotification(
        recipientUid: userId,
        type: 'friend_request_cancel',
        title: 'Friend request withdrawn',
        body:
            '${currentUser.displayName ?? 'Someone'} canceled the friend request.',
        data: {'fromUid': currentUser.uid},
      ),
    );

    Get.snackbar(
      'Request canceled',
      'You canceled the friend request.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppTheme.buttonColor.withOpacity(0.9),
      colorText: Colors.white,
    );
  }

  void startMessage() {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Sign in required',
        'Please sign in to send a message.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.accentPurple.withOpacity(0.9),
        colorText: Colors.white,
      );
      return;
    }

    Get.toNamed(
      AppRoutes.directMessage,
      arguments: {
        'peerUid': userId,
        'peerName': displayName.value,
        'peerPhotoUrl': photoUrl.value,
      },
    );
  }

  Future<void> acceptIncomingRequest() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    await _firestoreService.acceptFriendRequest(
      currentUid: currentUser.uid,
      fromUid: userId,
      fromName: displayName.value,
      currentName: currentUser.displayName ?? 'You',
      fromPhotoUrl: photoUrl.value,
      currentPhotoUrl: currentUser.photoURL,
    );
    isFriend.value = true;
    hasIncomingRequest.value = false;
    friendRequestSent.value = false;
  }

  Future<void> declineIncomingRequest() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;
    await _firestoreService.declineFriendRequest(
      currentUid: currentUser.uid,
      fromUid: userId,
    );
    hasIncomingRequest.value = false;
    friendRequestSent.value = false;
  }

  Future<void> unfriend() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;
    await _firestoreService.unfriend(
      currentUid: currentUser.uid,
      otherUid: userId,
    );
    isFriend.value = false;
    friendRequestSent.value = false;
    hasIncomingRequest.value = false;
  }

  List<GratitudeMediaAttachment> _mapMediaList(dynamic media) {
    if (media is! List) return <GratitudeMediaAttachment>[];
    final attachments = <GratitudeMediaAttachment>[];

    for (final item in media) {
      if (item is Map<String, dynamic>) {
        final url = item['url'] as String?;
        if (url == null || url.isEmpty) continue;
        final typeString = item['type'] as String?;
        final type = typeString == 'video'
            ? GratitudeMediaType.video
            : typeString == 'audio'
                ? GratitudeMediaType.audio
                : GratitudeMediaType.image;
        attachments.add(
          GratitudeMediaAttachment(
            url: url,
            type: type,
            storagePath: item['storagePath'] as String?,
            thumbnailUrl: item['thumbnailUrl'] as String?,
            thumbnailStoragePath: item['thumbnailStoragePath'] as String?,
          ),
        );
      }
    }

    return attachments;
  }

  @override
  void onClose() {
    _postsSub?.cancel();
    _friendsSub?.cancel();
    _friendStatusSub?.cancel();
    super.onClose();
  }
}

class FriendSummary {
  FriendSummary({required this.uid, required this.name, this.photoUrl});

  final String uid;
  final String name;
  final String? photoUrl;
}
