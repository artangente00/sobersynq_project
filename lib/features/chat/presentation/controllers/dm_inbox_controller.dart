import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/firebase_auth_service.dart';

class DmThreadItem {
  DmThreadItem({
    required this.threadId,
    required this.peerUid,
    required this.peerName,
    required this.peerPhotoUrl,
    required this.lastText,
    required this.lastFromUid,
    required this.updatedAt,
  });

  final String threadId;
  final String peerUid;
  final String peerName;
  final String? peerPhotoUrl;
  final String lastText;
  final String lastFromUid;
  final DateTime updatedAt;
}

class DmInboxController extends GetxController {
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final RxList<DmThreadItem> threads = <DmThreadItem>[].obs;
  final RxBool isLoading = true.obs;
  final Map<String, String> _nameCache = {};
  final Map<String, String?> _photoCache = {};
  StreamSubscription? _threadsSub;

  @override
  void onInit() {
    super.onInit();
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      _listenThreads(currentUser.uid);
    }
  }

  void _listenThreads(String uid) {
    _threadsSub = _firestoreService.streamUserDmThreads(uid).listen((
      snapshot,
    ) async {
      // Clear cache so peer names/photos are always fetched fresh from the
      // users collection, not from stale thread snapshots.
      _nameCache.clear();
      _photoCache.clear();

      final futures = <Future<void>>[];

      final docs = snapshot.docs;

      final items = docs.map((doc) {
        final data = doc.data();
        final participants = (data['participants'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();
        final peerUid = participants.firstWhere(
          (p) => p != uid,
          orElse: () => '',
        );
        final lastText = (data['lastText'] ?? '').toString();
        final lastFromUid = (data['lastFromUid'] ?? '').toString();
        final updatedRaw = data['updatedAt'];
        final updatedAt = updatedRaw is Timestamp
            ? updatedRaw.toDate()
            : DateTime.now();

        var peerName = _cachedOrEmbeddedName(data, peerUid);
        String? peerPhotoUrl = _cachedOrEmbeddedPhoto(data, peerUid);
        if (peerUid.isNotEmpty) {
          futures.add(_loadPeerProfile(peerUid, threadData: data));
        }

        return DmThreadItem(
          threadId: doc.id,
          peerUid: peerUid,
          peerName: peerName,
          peerPhotoUrl: peerPhotoUrl,
          lastText: lastText,
          lastFromUid: lastFromUid,
          updatedAt: updatedAt,
        );
      }).toList();

      if (futures.isNotEmpty) {
        await Future.wait(futures);
        // Rebuild items with updated cache so names/photos show up
        final updated = docs.map((doc) {
          final data = doc.data();
          final participants = (data['participants'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList();
          final peerUid = participants.firstWhere(
            (p) => p != uid,
            orElse: () => '',
          );
          final lastText = (data['lastText'] ?? '').toString();
          final lastFromUid = (data['lastFromUid'] ?? '').toString();
          final updatedRaw = data['updatedAt'];
          final updatedAt = updatedRaw is Timestamp
              ? updatedRaw.toDate()
              : DateTime.now();
          final peerName = _cachedOrEmbeddedName(data, peerUid);
          final peerPhotoUrl = _cachedOrEmbeddedPhoto(data, peerUid);

          return DmThreadItem(
            threadId: doc.id,
            peerUid: peerUid,
            peerName: peerName,
            peerPhotoUrl: peerPhotoUrl,
            lastText: lastText,
            lastFromUid: lastFromUid,
            updatedAt: updatedAt,
          );
        }).toList();
        threads.assignAll(
          updated..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
        );
        isLoading.value = false;
        return;
      }

      threads.assignAll(
        items..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
      );
      isLoading.value = false;
    });
  }

  Future<void> _loadPeerProfile(
    String uid, {
    Map<String, dynamic>? threadData,
  }) async {
    debugPrint('[DmInbox] loading profile for peer $uid');
    String resolvedName = '';
    String? resolvedPhoto;

    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) {
        debugPrint('[DmInbox] user/$uid doc does not exist');
      }
      final data = doc.data() ?? {};
      debugPrint('[DmInbox] user/$uid fields: ${data.keys.toList()}');

      // Try name fields in priority order
      for (final key in [
        'fullName',
        'displayName',
        'name',
        'username',
        'userName',
      ]) {
        final v = (data[key] ?? '').toString().trim();
        debugPrint('[DmInbox] user/$uid $key="$v"');
        if (_isUsableName(v, uid)) {
          resolvedName = v;
          break;
        }
      }
      // Friends list: stored name at friendship creation time is more reliable
      // than the user doc when the user never set their name fields.
      if (resolvedName.isEmpty) {
        final currentUid = _authService.currentUser?.uid;
        if (currentUid != null && currentUid != uid) {
          try {
            final friendDoc = await _firestore
                .collection('users')
                .doc(currentUid)
                .collection('friends')
                .doc(uid)
                .get();
            if (friendDoc.exists) {
              final friendName =
                  (friendDoc.data()?['name'] ?? '').toString().trim();
              if (_isUsableName(friendName, uid)) {
                resolvedName = friendName;
                debugPrint('[DmInbox] user/$uid name from friends list: "$friendName"');
              }
            }
          } catch (e) {
            debugPrint('[DmInbox] friends list lookup for $uid: $e');
          }
        }
      }

      // Email prefix as last resort
      if (resolvedName.isEmpty) {
        final email = (data['email'] ?? '').toString().trim();
        debugPrint('[DmInbox] user/$uid email="$email"');
        if (email.contains('@')) resolvedName = email.split('@').first;
      }

      // Resolve photo from storage if needed
      final photoUrl = (data['profilePhotoUrl'] ?? '').toString().trim();
      final photoPath = (data['profilePhotoPath'] ?? '').toString().trim();
      debugPrint('[DmInbox] user/$uid profilePhotoUrl="$photoUrl" profilePhotoPath="$photoPath"');
      resolvedPhoto = await _resolveStorageImageUrl(
        candidateUrl: photoUrl,
        storagePath: photoPath,
      );
      debugPrint('[DmInbox] user/$uid resolvedPhoto="$resolvedPhoto"');
    } catch (e) {
      debugPrint('[DmInbox] _loadPeerProfile error for $uid: $e');
    }

    // Fallback to embedded thread data if profile read failed
    if (resolvedName.isEmpty && threadData != null) {
      resolvedName = _resolveEmbeddedPeerName(threadData, uid);
    }
    if ((resolvedPhoto == null || resolvedPhoto.isEmpty) &&
        threadData != null) {
      resolvedPhoto = _resolveEmbeddedPeerPhoto(threadData, uid);
    }

    _nameCache[uid] = resolvedName.isNotEmpty ? resolvedName : _fallbackPeerName;
    _photoCache[uid] = resolvedPhoto;
    debugPrint('[DmInbox] cached name="$resolvedName" photo="$resolvedPhoto" for $uid');
  }

  bool _isEmptyValue(Object? value) {
    if (value == null) return true;
    if (value is String) return value.trim().isEmpty;
    if (value is Iterable) return value.isEmpty;
    return false;
  }

  String _cachedOrEmbeddedName(Map<String, dynamic> data, String uid) {
    final cached = _nameCache[uid];
    if (cached != null && cached.trim().isNotEmpty) return cached;

    final embedded = _resolveEmbeddedPeerName(data, uid);
    if (embedded.isNotEmpty) return embedded;

    return _fallbackPeerName;
  }

  String? _cachedOrEmbeddedPhoto(Map<String, dynamic> data, String uid) {
    if (_photoCache.containsKey(uid)) return _photoCache[uid];
    return _resolveEmbeddedPeerPhoto(data, uid);
  }

  String _resolveEmbeddedPeerName(Map<String, dynamic> data, String uid) {
    final candidates = [
      _mapValue(data['participantNames'], uid),
      _mapValue(data['participant_names'], uid),
      _nestedMapValue(data['participantInfo'], uid, const [
        'fullName',
        'displayName',
        'name',
        'username',
      ]),
      _nestedMapValue(data['participantsInfo'], uid, const [
        'fullName',
        'displayName',
        'name',
        'username',
      ]),
    ];

    for (final candidate in candidates) {
      final value = (candidate ?? '').toString().trim();
      if (_isUsableName(value, uid)) return value;
    }

    return '';
  }

  String? _resolveEmbeddedPeerPhoto(Map<String, dynamic> data, String uid) {
    final candidates = [
      _mapValue(data['participantPhotoUrls'], uid),
      _mapValue(data['participantPhotos'], uid),
      _mapValue(data['participant_photos'], uid),
      _nestedMapValue(data['participantInfo'], uid, const [
        'profilePhotoUrl',
        'photoURL',
        'photoUrl',
        'avatarUrl',
        'imageUrl',
      ]),
      _nestedMapValue(data['participantsInfo'], uid, const [
        'profilePhotoUrl',
        'photoURL',
        'photoUrl',
        'avatarUrl',
        'imageUrl',
      ]),
    ];

    for (final candidate in candidates) {
      final value = (candidate ?? '').toString().trim();
      if (value.isNotEmpty) return value;
    }

    return null;
  }

  Object? _mapValue(Object? source, String key) {
    if (source is Map) return source[key];
    return null;
  }

  Object? _nestedMapValue(Object? source, String key, List<String> nestedKeys) {
    final value = _mapValue(source, key);
    if (value is! Map) return null;

    for (final nestedKey in nestedKeys) {
      final nestedValue = value[nestedKey];
      if (!_isEmptyValue(nestedValue)) return nestedValue;
    }

    return null;
  }

  bool _isUsableName(String value, String? uid) {
    if (value.isEmpty) return false;
    if (uid != null && value == uid) return false;
    if (value.toLowerCase() == 'community member') return false;
    return true;
  }


  static const String _fallbackPeerName = 'Community Member';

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

  @override
  void onClose() {
    _threadsSub?.cancel();
    super.onClose();
  }
}
