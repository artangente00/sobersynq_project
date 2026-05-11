import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/theme/app_theme.dart';

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.text,
    required this.createdAt,
    required this.isMine,
  });

  final String id;
  final String fromUid;
  final String toUid;
  final String text;
  final DateTime createdAt;
  final bool isMine;
}

class ChatController extends GetxController {
  ChatController({
    required this.peerUid,
    required this.peerName,
    String? peerPhotoUrl,
  }) : initialPeerPhotoUrl = peerPhotoUrl ?? '';

  final String peerUid;
  final String peerName;
  final String initialPeerPhotoUrl;

  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();

  final RxList<ChatMessage> messages = <ChatMessage>[].obs;
  final RxString peerDisplayName = ''.obs;
  final RxnString peerPhotoUrl = RxnString();
  final TextEditingController textController = TextEditingController();
  final RxBool isSending = false.obs;

  late final String _threadId;
  StreamSubscription? _messagesSub;

  @override
  void onInit() {
    super.onInit();
    peerDisplayName.value = peerName.trim().isNotEmpty
        ? peerName.trim()
        : 'Community Member';
    final seededPhoto = initialPeerPhotoUrl.trim();
    if (seededPhoto.isNotEmpty) {
      peerPhotoUrl.value = seededPhoto;
    }
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Sign in required',
        'Please sign in to chat.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.accentPurple.withOpacity(0.9),
        colorText: Colors.white,
      );
      return;
    }
    _threadId = _firestoreService.buildDmThreadId(currentUser.uid, peerUid);
    _loadPeerProfile();
    _listenToMessages(currentUser.uid);
  }

  Future<void> _loadPeerProfile() async {
    if (peerUid.trim().isEmpty) return;

    try {
      final profile = await _firestoreService.getUserProfile(peerUid);
      final resolvedName = _resolveDisplayName(profile, uid: peerUid);
      if (resolvedName.isNotEmpty) {
        peerDisplayName.value = resolvedName;
      }

      final resolvedPhoto = await _resolveProfilePhoto(
        profile,
        uid: peerUid,
        fallbackPhotoUrl: peerPhotoUrl.value,
      );
      if (resolvedPhoto != null && resolvedPhoto.isNotEmpty) {
        peerPhotoUrl.value = resolvedPhoto;
      }
    } catch (_) {}
  }

  void _listenToMessages(String currentUid) {
    _messagesSub = _firestoreService.streamDirectMessages(_threadId).listen((
      snapshot,
    ) {
      final mapped = snapshot.docs.map((doc) {
        final data = doc.data();
        final created = data['createdAt'];
        return ChatMessage(
          id: doc.id,
          fromUid: (data['fromUid'] ?? '').toString(),
          toUid: (data['toUid'] ?? '').toString(),
          text: (data['text'] ?? '').toString(),
          createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
          isMine: (data['fromUid'] ?? '') == currentUid,
        );
      }).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      messages.assignAll(mapped);
    });
  }

  Future<void> sendMessage() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    final text = textController.text.trim();
    if (text.isEmpty) return;

    isSending.value = true;
    try {
      final fromName = await _resolveCurrentUserDisplayName(currentUser);
      final fromPhotoUrl = await _resolveCurrentUserPhotoUrl(currentUser);
      await _firestoreService.sendDirectMessage(
        threadId: _threadId,
        fromUid: currentUser.uid,
        toUid: peerUid,
        text: text,
        fromName: fromName,
        fromPhotoUrl: fromPhotoUrl,
        toName: peerDisplayName.value,
        toPhotoUrl: peerPhotoUrl.value,
      );
      textController.clear();

      // Notify the recipient
      await _firestoreService.addNotification(
        recipientUid: peerUid,
        type: 'direct_message',
        title: 'New message from $fromName',
        body: text.length > 100 ? '${text.substring(0, 100)}…' : text,
        data: {
          'fromUid': currentUser.uid,
          'fromName': fromName,
          if ((fromPhotoUrl ?? '').isNotEmpty) 'fromPhotoUrl': fromPhotoUrl,
        },
      );
    } catch (e) {
      Get.snackbar(
        'Message failed',
        'Could not send your message. Try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.buttonColor.withOpacity(0.9),
        colorText: Colors.white,
      );
    } finally {
      isSending.value = false;
    }
  }

  Future<String> _resolveCurrentUserDisplayName(User currentUser) async {
    try {
      final profile = await _firestoreService.getUserProfile(currentUser.uid);
      final name = _resolveDisplayName(profile, uid: currentUser.uid);
      if (name.isNotEmpty) return name;
    } catch (_) {}

    final authName = (currentUser.displayName ?? '').trim();
    if (authName.isNotEmpty) return authName;

    final email = (currentUser.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;

    return 'Someone';
  }

  Future<String?> _resolveCurrentUserPhotoUrl(User currentUser) async {
    try {
      final profile = await _firestoreService.getUserProfile(currentUser.uid);
      final photo = await _resolveProfilePhoto(
        profile,
        uid: currentUser.uid,
        fallbackPhotoUrl: currentUser.photoURL,
      );
      if (photo != null && photo.isNotEmpty) return photo;
    } catch (_) {}

    final authPhoto = (currentUser.photoURL ?? '').trim();
    return authPhoto.isEmpty ? null : authPhoto;
  }

  String _resolveDisplayName(Map<String, dynamic>? profile, {String? uid}) {
    if (profile == null) return '';

    final firstName = (profile['firstName'] ?? profile['first_name'] ?? '')
        .toString()
        .trim();
    final lastName = (profile['lastName'] ?? profile['last_name'] ?? '')
        .toString()
        .trim();
    final combinedName = [
      firstName,
      lastName,
    ].where((part) => part.isNotEmpty).join(' ').trim();

    final email = (profile['email'] ?? '').toString().trim();
    final candidates = [
      profile['fullName'],
      profile['displayName'],
      profile['name'],
      profile['username'],
      profile['userName'],
      combinedName,
      email.contains('@') ? email.split('@').first : '',
    ];

    for (final candidate in candidates) {
      final value = (candidate ?? '').toString().trim();
      if (value.isNotEmpty && value != uid) {
        return value;
      }
    }

    return '';
  }

  Future<String?> _resolveProfilePhoto(
    Map<String, dynamic>? profile, {
    required String uid,
    String? fallbackPhotoUrl,
  }) async {
    final candidateUrl = _firstStringValue(profile, const [
      'profilePhotoUrl',
      'profilePhotoURL',
      'photoURL',
      'photoUrl',
      'avatarUrl',
      'avatarURL',
      'imageUrl',
      'image',
      'photo',
      'profilePicture',
      'profilePictureUrl',
      'picture',
    ]);

    final storagePath = _firstStringValue(profile, const [
      'profilePhotoPath',
      'photoPath',
      'avatarPath',
      'imagePath',
      'profilePicturePath',
    ]);

    final resolved = await _resolveStorageImageUrl(
      candidateUrl: candidateUrl,
      storagePath: storagePath,
    );
    if (resolved != null && resolved.isNotEmpty) return resolved;

    final fallback = (fallbackPhotoUrl ?? '').trim();
    if (fallback.isNotEmpty) return fallback;

    return _resolveStorageImageUrl(
      candidateUrl: '',
      storagePath: 'profile_photos/$uid.jpg',
    );
  }

  String _firstStringValue(Map<String, dynamic>? source, List<String> keys) {
    if (source == null) return '';

    for (final key in keys) {
      final value = source[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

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

  @override
  void onClose() {
    _messagesSub?.cancel();
    textController.dispose();
    super.onClose();
  }
}
