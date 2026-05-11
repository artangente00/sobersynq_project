import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/speech_service.dart';
import '../../../../core/services/grok_service.dart';
import '../../../../core/services/google_tts_service.dart';
import '../../../../core/services/text_to_speech_service.dart';
import '../../../../core/models/celion_models.dart';
import '../../../../core/services/storage_service.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/controllers/main_app_controller.dart';
import '../../../../routes/app_routes.dart';
import '../pages/gratitude_camera_page.dart';

class GratitudePost {
  final String id;
  final String content;
  final String author;
  final String? authorUid;
  final bool isAnonymous;
  final bool isPublic;
  final DateTime timestamp;
  final int hearts;
  final bool isLiked;
  final int commentCount;
  final List<String> likedByIds;
  final String? aiReply;
  final List<GratitudeMediaAttachment> media;
  final String? authorPhotoUrl;

  GratitudePost({
    required this.id,
    required this.content,
    required this.author,
    this.authorUid,
    required this.isAnonymous,
    required this.isPublic,
    required this.timestamp,
    required this.hearts,
    this.isLiked = false,
    this.commentCount = 0,
    this.likedByIds = const [],
    this.aiReply,
    this.media = const [],
    this.authorPhotoUrl,
  });

  GratitudePost copyWith({
    String? id,
    String? content,
    String? author,
    String? authorUid,
    bool? isAnonymous,
    bool? isPublic,
    DateTime? timestamp,
    int? hearts,
    bool? isLiked,
    int? commentCount,
    List<String>? likedByIds,
    String? aiReply,
    List<GratitudeMediaAttachment>? media,
    String? authorPhotoUrl,
  }) {
    return GratitudePost(
      id: id ?? this.id,
      content: content ?? this.content,
      author: author ?? this.author,
      authorUid: authorUid ?? this.authorUid,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      isPublic: isPublic ?? this.isPublic,
      timestamp: timestamp ?? this.timestamp,
      hearts: hearts ?? this.hearts,
      isLiked: isLiked ?? this.isLiked,
      commentCount: commentCount ?? this.commentCount,
      likedByIds: likedByIds ?? this.likedByIds,
      aiReply: aiReply ?? this.aiReply,
      media: media ?? this.media,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
    );
  }
}

class GratitudeComment {
  GratitudeComment({
    required this.id,
    required this.text,
    required this.authorName,
    required this.createdAt,
    this.authorPhotoUrl,
    this.uid,
  });

  final String id;
  final String text;
  final String authorName;
  final DateTime createdAt;
  final String? authorPhotoUrl;
  final String? uid;
}

enum GratitudeMediaType { image, video, audio }

class GratitudeMediaAttachment {
  const GratitudeMediaAttachment({
    required this.url,
    required this.type,
    this.storagePath,
    this.thumbnailUrl,
    this.thumbnailStoragePath,
  });

  final String url;
  final GratitudeMediaType type;
  final String? storagePath;
  final String? thumbnailUrl;
  final String? thumbnailStoragePath;
}

class SelectedGratitudeMedia {
  SelectedGratitudeMedia({
    required this.file,
    required this.type,
    this.previewBytes,
  });

  final XFile file;
  final GratitudeMediaType type;
  final Uint8List? previewBytes;
}

Future<Uint8List?> generateGratitudeVideoThumbnailBytes(
  XFile file, {
  int maxWidth = 720,
  int quality = 75,
}) async {
  if (kIsWeb ||
      file.path.isEmpty ||
      (!Platform.isAndroid && !Platform.isIOS)) {
    return null;
  }

  try {
    return await VideoThumbnail.thumbnailData(
      video: file.path,
      imageFormat: ImageFormat.JPEG,
      maxWidth: maxWidth,
      quality: quality,
      timeMs: 0,
    );
  } catch (e) {
    debugPrint('[Gratitude] Failed to generate video thumbnail: $e');
    return null;
  }
}

GratitudeMediaType _mediaTypeFromString(String? value) {
  switch (value) {
    case 'video':
      return GratitudeMediaType.video;
    case 'audio':
      return GratitudeMediaType.audio;
    case 'image':
    default:
      return GratitudeMediaType.image;
  }
}

class GratitudeController extends GetxController {
  GratitudeController({this.enableFeedStream = true});

  /// When false, skip the full feed listeners (used for single-post deep links).
  final bool enableFeedStream;
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();
  final SpeechService _speechService = Get.find<SpeechService>();
  final GrokService _grokService = Get.find<GrokService>();
  final GoogleTTSService _googleTts = Get.find<GoogleTTSService>();
  final TextToSpeechService _ttsService = Get.find<TextToSpeechService>();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final StorageService _storageService = Get.find<StorageService>();
  final ImagePicker _imagePicker = ImagePicker();
  final RxList<SelectedGratitudeMedia> selectedMedia =
      <SelectedGratitudeMedia>[].obs;

  static const int maxMediaAttachments = 4;

  final RxString gratitudeText = ''.obs;
  final RxInt characterCount = 0.obs;
  final RxString selectedSharingPreference = 'public'.obs;
  final RxBool isRecording = false.obs;
  final RxBool isLoading = false.obs;
  final AudioRecorder _audioRecorder = AudioRecorder();
  String? _pendingAudioTranscript;
  final TextEditingController textController = TextEditingController();
  String? _baseTextBeforeSpeech;
  bool _voiceDetected = false;
  Timer? _voiceTimeoutTimer;
  final RxBool isVoiceActive = false.obs;
  DateTime? _voiceStartTime;

  // Statistics
  final RxInt gratitudeShared = 23.obs;
  final RxInt heartsReceived = 147.obs;

  // Recent posts
  final RxList<GratitudePost> recentPosts = <GratitudePost>[].obs;
  final RxMap<String, List<GratitudeComment>> commentsByPost =
      <String, List<GratitudeComment>>{}.obs;
  final RxMap<String, bool> isPostingComment = <String, bool>{}.obs;
  final Map<String, TextEditingController> _commentControllers = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _commentSubscriptions = {};
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _singlePostSubscription;
  final Map<String, GlobalKey> _postKeys = {};
  String? _pendingFocusPostId;
  final RxMap<String, String> likerNameCache = <String, String>{}.obs;

  // Sharing preferences
  final List<Map<String, dynamic>> sharingPreferences = [
    {
      'id': 'public',
      'icon': "assets/icons/web.svg",
      'title': 'Public',
      'subtitle': 'Inspire others',
      'color': Colors.white,
    },
    {
      'id': 'private',
      'icon': "assets/icons/lock.svg",
      'title': 'Private',
      'subtitle': 'Just for you',
      'color': Colors.white,
    },
  ];

  @override
  void onInit() {
    super.onInit();
    _setupTextListener();
    _configureAudioPlayer();
    // Delay initialization to avoid build-time issues
    Future.delayed(Duration.zero, () {
      if (enableFeedStream) {
        _loadRecentPosts();
      }
      _loadUserStatistics();
    });
  }

  void _configureAudioPlayer() {
    // On iOS, the default AVAudioSession category is .soloAmbient which is
    // silenced by the silent switch and blocked by playAndRecord sessions.
    // Force .playback so TTS audio always plays regardless of silent mode.
    _audioPlayer.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: {},
        ),
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.speech,
          usageType: AndroidUsageType.assistant,
          audioFocus: AndroidAudioFocus.gain,
        ),
      ),
    );
  }

  @override
  void onClose() {
    textController.dispose();
    _audioPlayer.dispose();
    _audioRecorder.dispose();
    selectedMedia.clear();
    for (final controller in _commentControllers.values) {
      controller.dispose();
    }
    for (final sub in _commentSubscriptions.values) {
      sub.cancel();
    }
    _singlePostSubscription?.cancel();
    _commentControllers.clear();
    _commentSubscriptions.clear();
    super.onClose();
  }

  void _setupTextListener() {
    textController.addListener(() {
      gratitudeText.value = textController.text;
      characterCount.value = textController.text.length;
    });
  }

  GlobalKey keyForPost(String postId) {
    return _postKeys.putIfAbsent(postId, () => GlobalKey());
  }

  void requestFocusOnPost(String postId) {
    _pendingFocusPostId = postId;
    _maybeScrollToPost();
  }

  /// Load only a single post (used for notification deep links / modal view).
  Future<void> loadSinglePost(String postId) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    _singlePostSubscription?.cancel();
    _singlePostSubscription = _firestoreService
        .streamGratitudePost(postId)
        .listen((doc) {
          final data = doc.data();
          if (data == null) {
            recentPosts.clear();
            return;
          }

          final mapped = _mapSinglePost(doc.id, data, currentUser.uid);
          if (mapped != null) {
            recentPosts.assignAll([mapped]);
            _syncCommentSubscriptions([mapped]);
            _maybeScrollToPost();
          } else {
            recentPosts.clear();
          }
        });
  }

  // Speech-to-text functionality
  Future<void> startVoiceInput() async {
    if (!_speechService.isSpeechAvailable) {
      Get.snackbar(
        'Microphone unavailable',
        'Allow microphone access in your device settings to use voice dictation.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    // Enable mic before starting; SpeechService defaults to disabled.
    if (!_speechService.micEnabled) {
      _speechService.setMicEnabled(true);
    }

    if (isVoiceActive.value) {
      await stopVoiceInput();
      return;
    }

    try {
      // Reset state before starting speech recognition
      _baseTextBeforeSpeech = null;
      _voiceDetected = false;
      _voiceTimeoutTimer?.cancel();
      isVoiceActive.value = true;
      _voiceStartTime = DateTime.now();

      await _startListeningSession();

      // After 3 seconds, stop if no voice was detected
      _voiceTimeoutTimer = Timer(const Duration(seconds: 3), () {
        if (!_voiceDetected) {
          stopVoiceInput();
        }
      });
    } catch (e) {
      isVoiceActive.value = false;
      debugPrint('Failed to start voice input: $e');
    }
  }

  Future<void> _startListeningSession() async {
    await _speechService.startListening(
      pauseFor: const Duration(seconds: 4),
      onResult: (String text) {
        _voiceDetected = true;
        _voiceTimeoutTimer?.cancel();
        // Final result - append to existing text
        final baseText = _baseTextBeforeSpeech ?? '';
        final newText = baseText.isEmpty ? text : '$baseText $text';
        textController.text = newText;
        textController.selection = TextSelection.fromPosition(
          TextPosition(offset: newText.length),
        );
        characterCount.value = textController.text.length;
        // Reset base text after final result
        _baseTextBeforeSpeech = null;
      },
      onPartialResult: (String text) {
        _voiceDetected = true;
        _voiceTimeoutTimer?.cancel();
        // Live text writing - show partial results in real-time
        _baseTextBeforeSpeech ??= textController.text;
        final baseText = _baseTextBeforeSpeech ?? '';
        final liveText = baseText.isEmpty ? text : '$baseText $text';
        textController.text = liveText;
        textController.selection = TextSelection.fromPosition(
          TextPosition(offset: liveText.length),
        );
        characterCount.value = textController.text.length;
      },
      onError: (String errorMsg) {
        // On error_no_match, retry if still within the 3-second window
        if (errorMsg == 'error_no_match' &&
            isVoiceActive.value &&
            !_voiceDetected) {
          final elapsed = DateTime.now().difference(_voiceStartTime!);
          if (elapsed.inMilliseconds < 2800) {
            // Retry listening after a brief delay
            Future.delayed(const Duration(milliseconds: 150), () {
              if (isVoiceActive.value && !_voiceDetected) {
                _startListeningSession();
              }
            });
            return;
          }
        }
      },
    );
  }

  Future<void> stopVoiceInput() async {
    _voiceTimeoutTimer?.cancel();
    isVoiceActive.value = false;
    await _speechService.stopListening();
    // Reset base text when stopping
    _baseTextBeforeSpeech = null;
  }

  bool get isListening => isVoiceActive.value;
  RxBool get listeningState => isVoiceActive;
  bool get isSpeechAvailable => _speechService.isSpeechAvailable;
  bool get hasMediaSelected => selectedMedia.isNotEmpty;
  bool get hasReachedMediaLimit => selectedMedia.length >= maxMediaAttachments;
  int get remainingMediaSlots => maxMediaAttachments - selectedMedia.length;
  String? get currentUserId => _authService.currentUser?.uid;

  void _loadRecentPosts() {
    // Load recent posts from Firestore
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      // Listen to public posts
      _firestoreService.getPublicGratitudePosts().listen((publicSnapshot) {
        // Listen to user's own posts (including private ones)
        _firestoreService
            .getUserGratitudePostsWithPrivate(currentUser.uid)
            .listen((userSnapshot) {
              try {
                // Combine public posts and user's private posts
                final allPosts = <String, GratitudePost>{};
                // Process public posts
                for (final doc in publicSnapshot.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final isCurrentUser = data['uid'] == currentUser.uid;
                  final likedBy = data['likedBy'] as List<dynamic>? ?? [];
                  final isLikedByCurrentUser = likedBy.contains(
                    currentUser.uid,
                  );
                  final post = GratitudePost(
                    id: doc.id,
                    content: data['content'] ?? '',
                    author: data['isAnonymous'] == true
                        ? 'Anonymous'
                        : (isCurrentUser
                              ? 'You'
                              : (data['authorName'] ?? 'Community Member')),
                    authorUid: data['uid'] as String?,
                    isAnonymous: data['isAnonymous'] ?? false,
                    isPublic: data['isPublic'] ?? true,
                    timestamp: data['createdAt'] != null
                        ? (data['createdAt'] as Timestamp).toDate()
                        : DateTime.now(),
                    hearts: (data['likes'] ?? 0) as int,
                    isLiked: isLikedByCurrentUser,
                    likedByIds: likedBy.map((item) => item.toString()).toList(),
                    commentCount: (data['commentsCount'] ?? 0) as int,
                    aiReply: data['aiReply'] as String?,
                    media: _parseMediaList(data['media']),
                    authorPhotoUrl:
                        (data['authorPhotoUrl'] as String?) ??
                        (isCurrentUser
                            ? _authService.currentUser?.photoURL
                            : null),
                  );
                  allPosts[doc.id] = post;
                }
                // Process user's private posts
                for (final doc in userSnapshot.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final isPublic = data['isPublic'] ?? true;
                  // Skip if it's already in public posts
                  if (allPosts.containsKey(doc.id)) continue;
                  // Only add private posts (public ones are already added above)
                  if (!isPublic) {
                    final likedBy = data['likedBy'] as List<dynamic>? ?? [];
                    final isLikedByCurrentUser = likedBy.contains(
                      currentUser.uid,
                    );
                    final post = GratitudePost(
                      id: doc.id,
                      content: data['content'] ?? '',
                      author: 'You',
                      authorUid: currentUser.uid,
                      isAnonymous: false,
                      isPublic: false,
                      timestamp: data['createdAt'] != null
                          ? (data['createdAt'] as Timestamp).toDate()
                          : DateTime.now(),
                      hearts: (data['likes'] ?? 0) as int,
                      isLiked: isLikedByCurrentUser,
                      likedByIds: likedBy
                          .map((item) => item.toString())
                          .toList(),
                      commentCount: (data['commentsCount'] ?? 0) as int,
                      aiReply: data['aiReply'] as String?,
                      media: _parseMediaList(data['media']),
                      authorPhotoUrl:
                          data['authorPhotoUrl'] as String? ??
                          _authService.currentUser?.photoURL,
                    );
                    allPosts[doc.id] = post;
                  }
                }
                // Convert to list and sort by timestamp
                final postsList = allPosts.values.toList()
                  ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
                recentPosts.assignAll(postsList);
                _syncCommentSubscriptions(postsList);
                _maybeScrollToPost();
              } catch (e) {
                print('Error processing gratitude posts: $e');
                // Keep existing posts if there's an error processing new ones
              }
            });
      });
    }
  }

  GratitudePost? _mapSinglePost(
    String id,
    Map<String, dynamic> data,
    String currentUid,
  ) {
    final likedBy = data['likedBy'] as List<dynamic>? ?? [];
    final isLikedByCurrentUser = likedBy.contains(currentUid);
    final authorUid = data['uid'] as String?;
    final isCurrentUser = authorUid == currentUid;

    // Respect privacy: show if public or authored by current user
    final isPublic = data['isPublic'] ?? true;
    if (!isPublic && !isCurrentUser) return null;

    final isAnonymous = data['isAnonymous'] ?? false;
    final authorName = isAnonymous
        ? 'Anonymous'
        : (isCurrentUser
              ? 'You'
              : (data['authorName'] ??
                    data['author'] ??
                    data['authorDisplayName'] ??
                    'Community Member'));

    return GratitudePost(
      id: id,
      content: (data['content'] ?? '').toString(),
      author: authorName.toString(),
      authorUid: authorUid,
      isAnonymous: isAnonymous,
      isPublic: isPublic,
      timestamp: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      hearts: (data['likes'] ?? 0) as int,
      isLiked: isLikedByCurrentUser,
      likedByIds: likedBy.map((item) => item.toString()).toList(),
      commentCount: (data['commentsCount'] ?? 0) as int,
      aiReply: data['aiReply'] as String?,
      media: _parseMediaList(data['media']),
      authorPhotoUrl:
          (data['authorPhotoUrl'] as String?) ??
          (isCurrentUser ? _authService.currentUser?.photoURL : null),
    );
  }

  void openAuthorProfile(GratitudePost post) {
    if (post.isAnonymous) return;

    final uid = post.authorUid;
    if (uid == null || uid.isEmpty) {
      return;
    }

    final currentUser = _authService.currentUser;
    if (currentUser != null && currentUser.uid == uid) {
      try {
        Get.find<MainAppController>().changeTab(3);
      } catch (_) {
        Get.offAllNamed(AppRoutes.home, arguments: {'initialIndex': 3});
      }
      return;
    }

    Get.toNamed(AppRoutes.userProfile, arguments: {
      'uid': uid,
      'name': post.author == 'You' ? null : post.author,
      'photoUrl': post.authorPhotoUrl,
    });
  }

  void setSharingPreference(String preference) {
    selectedSharingPreference.value = preference;
  }

  Future<void> pickImage() async {
    if (hasReachedMediaLimit) {
      _showMediaLimitReached();
      return;
    }
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2048,
      );
      if (image != null) {
        try {
          final previewBytes = await image.readAsBytes();
          selectedMedia.add(
            SelectedGratitudeMedia(
              file: image,
              type: GratitudeMediaType.image,
              previewBytes: previewBytes,
            ),
          );
        } catch (_) {
          selectedMedia.add(
            SelectedGratitudeMedia(file: image, type: GratitudeMediaType.image),
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'Media Picker',
        'Unable to select photo. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<void> openCameraCapture() async {
    if (hasReachedMediaLimit) {
      _showMediaLimitReached();
      return;
    }

    final result = await Get.to(
      () => const GratitudeCameraPage(),
      transition: Transition.downToUp,
      duration: const Duration(milliseconds: 250),
    );

    if (result is CameraCaptureResult) {
      // Camera capture with Post / Post with Thoughts – auto-post
      selectedMedia.add(result.media);
      if (result.thoughts != null && result.thoughts!.isNotEmpty) {
        textController.text = result.thoughts!;
        characterCount.value = result.thoughts!.length;
      }
      postToEnergyField();
    } else if (result is SelectedGratitudeMedia) {
      // Gallery pick – just add to media list
      selectedMedia.add(result);
    }
  }

  Future<void> pickVideo() async {
    if (hasReachedMediaLimit) {
      _showMediaLimitReached();
      return;
    }
    try {
      final video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );
      if (video != null) {
        final previewBytes = await generateGratitudeVideoThumbnailBytes(video);
        selectedMedia.add(
          SelectedGratitudeMedia(
            file: video,
            type: GratitudeMediaType.video,
            previewBytes: previewBytes,
          ),
        );
      }
    } catch (e) {
      Get.snackbar(
        'Media Picker',
        'Unable to select video. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void removeSelectedMedia(SelectedGratitudeMedia media) {
    selectedMedia.remove(media);
  }

  void clearSelectedMedia() {
    selectedMedia.clear();
  }

  void _showMediaLimitReached() {
    Get.snackbar(
      'Media Limit Reached',
      'You can attach up to $maxMediaAttachments items per gratitude.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFFF9800),
      colorText: Colors.white,
    );
  }

  Future<void> startAudioRecording() async {
    if (isRecording.value) {
      await stopAudioRecording();
      return;
    }

    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      Get.snackbar(
        'Microphone unavailable',
        'Allow microphone access in your device settings to record audio.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    if (selectedMedia.length >= maxMediaAttachments) {
      Get.snackbar(
        'Too many attachments',
        'Remove an attachment before adding a voice note.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    try {
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      isRecording.value = true;
      _pendingAudioTranscript = null;
    } catch (e) {
      debugPrint('[Gratitude] Failed to start recording: $e');
      Get.snackbar(
        'Recording failed',
        'Could not start recording. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<void> stopAudioRecording() async {
    try {
      final path = await _audioRecorder.stop();
      isRecording.value = false;
      if (path == null || path.isEmpty) {
        Get.snackbar(
          'Recording error',
          'Could not save the recording. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
        return;
      }

      // Attempt background transcription for Celion context.
      if (_grokService.isInitialized) {
        _grokService
            .detectSpeechActivity(File(path))
            .then((transcript) {
              _pendingAudioTranscript = transcript;
            })
            .catchError((_) {});
      }

      selectedMedia.add(
        SelectedGratitudeMedia(
          file: XFile(path),
          type: GratitudeMediaType.audio,
        ),
      );
    } catch (e) {
      isRecording.value = false;
      debugPrint('[Gratitude] Failed to stop recording: $e');
    }
  }

  void postToEnergyField() async {
    if (isLoading.value) return;
    final trimmedContent = gratitudeText.value.trim();
    final hasContent = trimmedContent.isNotEmpty;
    final hasMedia = selectedMedia.isNotEmpty;

    if (!hasContent && !hasMedia) {
      Get.snackbar(
        'Empty Gratitude',
        'Share a message or add a photo/video before posting.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Authentication Error',
        'Please sign in to post gratitude.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    final uploadedPaths = <String>[];
    try {
      final attachments = <GratitudeMediaAttachment>[];

      for (final media in selectedMedia) {
        var contentType = _inferContentType(media.file.name, media.type);
        // HEIC/HEIF files are converted to JPEG by image_picker when
        // imageQuality is set. Always upload as JPEG so Android can decode them.
        final isHeic = contentType == 'image/heic' || contentType == 'image/heif';
        if (isHeic) contentType = 'image/jpeg';

        final uploadResult = (isHeic || kIsWeb || media.file.path.isEmpty)
            ? await _storageService.uploadGratitudeMedia(
                uid: currentUser.uid,
                fileName: isHeic
                    ? '${media.file.name.split('.').first}.jpg'
                    : media.file.name,
                data: await media.file.readAsBytes(),
                contentType: contentType,
              )
            : await _storageService.uploadGratitudeMediaFile(
                uid: currentUser.uid,
                fileName: media.file.name,
                filePath: media.file.path,
                contentType: contentType,
              );

        uploadedPaths.add(uploadResult.storagePath);

        StorageUploadResult? thumbnailUploadResult;
        if (media.type == GratitudeMediaType.video) {
          try {
            final thumbnailBytes =
                media.previewBytes ??
                await generateGratitudeVideoThumbnailBytes(media.file);
            if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
              thumbnailUploadResult = await _storageService
                  .uploadGratitudeMedia(
                    uid: currentUser.uid,
                    fileName: _thumbnailFileNameFor(media.file.name),
                    data: thumbnailBytes,
                    contentType: 'image/jpeg',
                  );
              uploadedPaths.add(thumbnailUploadResult.storagePath);
            }
          } catch (e) {
            debugPrint('[Gratitude] Failed to upload video thumbnail: $e');
          }
        }

        attachments.add(
          GratitudeMediaAttachment(
            url: uploadResult.downloadUrl,
            storagePath: uploadResult.storagePath,
            type: media.type,
            thumbnailUrl: thumbnailUploadResult?.downloadUrl,
            thumbnailStoragePath: thumbnailUploadResult?.storagePath,
          ),
        );
      }

      final entryTimestamp = DateTime.now();

      final mediaPayload = attachments
          .map(
            (media) => {
              'url': media.url,
              'type': media.type.name,
              'storagePath': media.storagePath,
              if (media.thumbnailUrl != null)
                'thumbnailUrl': media.thumbnailUrl,
              if (media.thumbnailStoragePath != null)
                'thumbnailStoragePath': media.thumbnailStoragePath,
            },
          )
          .toList();

      final postData = {
        'content': trimmedContent,
        'isPublic': selectedSharingPreference.value == 'public',
        'isAnonymous': false,
        'authorName': _authService.userDisplayName ?? 'You',
        'authorPhotoUrl': _authService.currentUser?.photoURL,
        'mood': 'grateful',
        'aiReply': null,
        'media': mediaPayload,
      };

      final postId = await _firestoreService.addGratitudePost(
        currentUser.uid,
        postData,
      );

      final milestoneEntryId = await _archiveGratitudeToMilestoneVault(
        uid: currentUser.uid,
        postId: postId,
        content: trimmedContent,
        media: mediaPayload,
        timestamp: entryTimestamp,
        isPublic: selectedSharingPreference.value == 'public',
        authorPhotoUrl: _authService.currentUser?.photoURL,
      );

      if (milestoneEntryId != null) {
        unawaited(
          _processGrowthInsightsForMilestone(
            milestoneEntryId: milestoneEntryId,
            content: trimmedContent,
            media: attachments,
            entryType: 'gratitude_post',
            emotionalHint: 'grateful',
          ),
        );
      }

      gratitudeShared.value++;

      textController.clear();
      gratitudeText.value = '';
      characterCount.value = 0;
      clearSelectedMedia();

      Get.snackbar(
        'Posted to Energy Field',
        'Your gratitude has been shared with the community!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );

      final transcript = _pendingAudioTranscript;
      _pendingAudioTranscript = null;
      _generateAndAddAIReply(
        postId,
        trimmedContent,
        attachments,
        audioTranscript: transcript,
      );
    } catch (e) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _storageService.deleteFiles(uploadedPaths);
        } catch (_) {}
      }

      debugPrint('Failed to post gratitude: $e');
      final message = _describePostError(e);
      Get.snackbar(
        'Error',
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<String?> _archiveGratitudeToMilestoneVault({
    required String uid,
    required String postId,
    required String content,
    required List<Map<String, dynamic>> media,
    required DateTime timestamp,
    required bool isPublic,
    String? authorPhotoUrl,
  }) async {
    final trimmedContent = content.trim();
    final hasText = trimmedContent.isNotEmpty;
    final hasMedia = media.isNotEmpty;
    final hasInsightInput = hasText || hasMedia;

    final entryData = <String, dynamic>{
      'sourceId': postId,
      'sourceType': 'gratitude_post',
      'content': trimmedContent,
      'capturedAt': timestamp,
      'visibility': isPublic ? 'public' : 'private',
      'media': media,
      'authorName': _authService.userDisplayName ?? 'You',
      if (authorPhotoUrl != null && authorPhotoUrl.trim().isNotEmpty)
        'authorPhotoUrl': authorPhotoUrl.trim(),
      'tags': ['gratitude', if (isPublic) 'community'],
      'sourceMetadata': {
        'mediaCount': media.length,
        'hasText': hasText,
        'hasMedia': hasMedia,
      },
      'aiInsightsStatus': hasInsightInput ? 'queued' : 'skipped',
    };

    if (!hasInsightInput) {
      entryData['aiInsightsReason'] = 'no_content_or_media';
    }

    try {
      return await _firestoreService.upsertMilestoneVaultEntryForSource(
        uid: uid,
        sourceType: 'gratitude_post',
        sourceId: postId,
        entry: entryData,
      );
    } catch (e) {
      debugPrint('Failed to archive milestone entry: $e');
      final isPermissionDenied =
          e is FirebaseException &&
          (e.code == 'permission-denied' ||
              e.code == 'PERMISSION_DENIED' ||
              e.message?.contains('Missing or insufficient permissions') ==
                  true);
      Get.snackbar(
        'Milestone Vault',
        isPermissionDenied
            ? 'Your gratitude posted, but the Milestone Vault write was blocked by Firestore permissions.'
            : 'Your gratitude posted, but we could not archive it to the Milestone Vault yet.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFFA000),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return null;
    }
  }

  Future<void> _processGrowthInsightsForMilestone({
    required String milestoneEntryId,
    required String content,
    required List<GratitudeMediaAttachment> media,
    required String entryType,
    String? emotionalHint,
  }) async {
    final trimmedContent = content.trim();

    final insightInput = _buildMilestoneInsightsInput(
      text: trimmedContent,
      media: media,
    );

    if (insightInput == null) {
      await _firestoreService.updateMilestoneVaultEntry(milestoneEntryId, {
        'aiInsightsStatus': 'skipped',
        'aiInsightsReason': 'no_content_or_media',
      });
      return;
    }

    if (!_grokService.isInitialized) {
      debugPrint('Grok service not initialized - skipping growth insights.');
      await _firestoreService.updateMilestoneVaultEntry(milestoneEntryId, {
        'aiInsightsStatus': 'skipped',
        'aiInsightsReason': 'service_unavailable',
      });
      return;
    }

    try {
      await _firestoreService.updateMilestoneVaultEntry(milestoneEntryId, {
        'aiInsightsStatus': 'processing',
      });

      final insights = await _grokService.generateGrowthInsights(
        entryContent: trimmedContent,
        entryType: entryType,
        emotionalTone: emotionalHint,
      );

      await _firestoreService.updateMilestoneVaultEntry(milestoneEntryId, {
        'aiInsightsStatus': 'complete',
        'aiInsights': insights,
        'aiInsightsGeneratedAt': DateTime.now(),
      });
    } catch (e) {
      debugPrint('Failed to generate growth insights: $e');
      await _firestoreService.updateMilestoneVaultEntry(milestoneEntryId, {
        'aiInsightsStatus': 'error',
        'aiInsightsError': e.toString(),
      });
    }
  }

  String _describePostError(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case "permission-denied":
        case "unauthorized":
          return "You do not have permission to upload media. Please check your Firebase Storage security rules.";
        case "bucket-not-found":
          return "Unable to find the configured storage bucket. Please verify your Firebase Storage setup.";
        case "quota-exceeded":
          return "Storage quota exceeded. Try removing some uploads or upgrading your Firebase plan.";
        default:
          return error.message ??
              "Unexpected Firebase error while posting. Please try again.";
      }
    }

    if (error is Exception) {
      return error.toString();
    }

    return "Failed to post gratitude. Please try again.";
  }

  String _inferContentType(String fileName, GratitudeMediaType type) {
    final parts = fileName.split('.');
    final extension = parts.length > 1 ? parts.last.toLowerCase() : '';
    if (type == GratitudeMediaType.audio) {
      return 'audio/m4a';
    } else if (type == GratitudeMediaType.image) {
      switch (extension) {
        case 'png':
          return 'image/png';
        case 'gif':
          return 'image/gif';
        case 'heic':
        case 'heif':
          return 'image/heic';
        case 'webp':
          return 'image/webp';
        default:
          return 'image/jpeg';
      }
    } else {
      switch (extension) {
        case 'mov':
          return 'video/quicktime';
        case 'mkv':
          return 'video/x-matroska';
        case 'webm':
          return 'video/webm';
        case 'm4v':
          return 'video/x-m4v';
        default:
          return 'video/mp4';
      }
    }
  }

  String _thumbnailFileNameFor(String fileName) {
    final fallback = 'video_thumbnail';
    final trimmed = fileName.trim();
    if (trimmed.isEmpty) {
      return '$fallback.jpg';
    }

    final dotIndex = trimmed.lastIndexOf('.');
    final baseName = dotIndex > 0 ? trimmed.substring(0, dotIndex) : trimmed;
    return '${baseName}_thumbnail.jpg';
  }

  List<GratitudeMediaAttachment> _parseMediaList(dynamic media) {
    if (media is! List) {
      return <GratitudeMediaAttachment>[];
    }

    final attachments = <GratitudeMediaAttachment>[];
    for (final item in media) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item as Map);
        final url = map['url'] as String?;
        final typeString = map['type'] as String?;
        if (url == null || typeString == null) {
          continue;
        }

        attachments.add(
          GratitudeMediaAttachment(
            url: url,
            type: _mediaTypeFromString(typeString),
            storagePath: map['storagePath'] as String?,
            thumbnailUrl: map['thumbnailUrl'] as String?,
            thumbnailStoragePath: map['thumbnailStoragePath'] as String?,
          ),
        );
      }
    }
    return attachments;
  }

  Future<String?> _generateAIReply({
    required String text,
    required List<GratitudeMediaAttachment> media,
    String? audioTranscript,
  }) async {
    try {
      final trimmedText = text.trim();
      final imageUrls = media
          .where((m) => m.type == GratitudeMediaType.image)
          .map((m) => m.url)
          .where((u) => u.trim().isNotEmpty)
          .toList(growable: false);

      if (imageUrls.isNotEmpty) {
        try {
          return await _grokService.generateGratitudeReplyFromImages(
            caption: trimmedText,
            imageUrls: imageUrls,
          );
        } catch (e) {
          debugPrint(
            '[Gratitude] image reply failed, falling back to text: $e',
          );
          // Fall through to text-based Celion reply below.
        }
      }

      // For audio posts: if we have a transcript, use it as the entry content.
      final hasAudio = media.any((m) => m.type == GratitudeMediaType.audio);
      String? celionInput;
      if (hasAudio &&
          audioTranscript != null &&
          audioTranscript.trim().isNotEmpty) {
        celionInput = 'VOICE_NOTE: "${audioTranscript.trim()}"';
      } else {
        celionInput = _buildCelionGratitudeInput(
          text: trimmedText,
          media: media,
        );
      }

      if (celionInput == null) {
        return null;
      }

      final prompt =
          '''
You are Celion, the Oracle intelligence inside SOBER SYNQ. The user shared this gratitude entry (may include cravings or struggles): "$celionInput"

Two modes (choose one) — but never label them in the reply:
- Gratitude Mode: If the entry is clearly grateful/uplifting, reply with the bright, warm tone from the old companion — celebrate their share, add gentle encouragement.
- Override Mode: If you detect cravings/relapse language (e.g., "drink", "using", "I can't do this", "nothing matters"), do NOT congratulate. Switch to Celion override: direct truth mirror + one grounding/reach-out nudge.

If the entry starts with VOICE_NOTE: it is a transcription of a recorded voice message — respond to what the user said, as you would a written entry.
If the entry indicates it is a media-only post (no written caption), do NOT guess what is in the photo/video. Acknowledge the share and invite one short reflection prompt.

Tone and format (always):
- 2–4 sentences, single paragraph.
- Personal, direct, and supportive. No fluff, no emojis.
- Do NOT ask clarifying questions.
- Do NOT prefix with "Gratitude Mode" or "Override Mode" — just speak directly.
''';

      final rawResponse = await _grokService.generateResponse(prompt);
      // Strip any accidental mode labels the model might include.
      final cleanedResponse = rawResponse
          .split('\n')
          .map(
            (line) => line.trim().replaceFirst(
              RegExp(
                r'^(gratitude|override)\s*mode[:\-]*\s*',
                caseSensitive: false,
              ),
              '',
            ),
          )
          .where((line) => line.isNotEmpty)
          .join('\n')
          .trim();

      // Ensure the reply is concise and feels intentional
      final lines = cleanedResponse
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      if (lines.isEmpty) {
        return cleanedResponse;
      }
      return lines.take(2).join('\n');
    } on Exception catch (e) {
      // Most common: rate-limit / quota / connectivity. If it's a 429, return a
      // lightweight reply so the feed doesn't look broken.
      final message = e.toString();
      if (message.contains('429')) {
        return 'Celion is at capacity right now.\nTry again in a minute.';
      }
      print('Error generating AI reply: $e');
      return null;
    } catch (e) {
      print('Error generating AI reply: $e');
      return null; // Return null if AI reply generation fails
    }
  }

  Future<void> _speakAiReply(String text) async {
    try {
      final result = await _googleTts.synthesize(
        text: text,
        mode: CelionMode.clinical,
      );
      if (result != null && result.wavBytes.isNotEmpty) {
        // iOS: audioplayers writes BytesSource to a temp file without an
        // extension, which AVPlayer cannot identify. Write with .wav explicitly.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          final dir = await getTemporaryDirectory();
          final file = File(
            '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav',
          );
          await file.writeAsBytes(result.wavBytes);
          await _audioPlayer.play(DeviceFileSource(file.path));
        } else {
          await _audioPlayer.play(BytesSource(result.wavBytes));
        }
        return;
      }
    } catch (e) {
      debugPrint('[Gratitude] TTS error: $e');
    }
    await _ttsService.speak(text);
  }

  // Generate AI reply asynchronously and update the post
  void _generateAndAddAIReply(
    String postId,
    String gratitudeContent,
    List<GratitudeMediaAttachment> media, {
    String? audioTranscript,
  }) async {
    if (!_grokService.isInitialized) {
      debugPrint('Grok not initialized; skipping Celion gratitude reply.');
      Get.snackbar(
        'Celion is offline',
        'Add your Grok API key to bring Celion into your gratitude feed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFFA000),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    try {
      print('Generating AI reply for post: $postId');
      final aiReply = await _generateAIReply(
        text: gratitudeContent,
        media: media,
        audioTranscript: audioTranscript,
      );
      if (aiReply != null && aiReply.trim().isNotEmpty) {
        // Update the post in Firestore with AI reply
        await _firestoreService.updateGratitudePostAIReply(
          postId,
          aiReply.trim(),
        );
        // Update local post with AI reply
        final postIndex = recentPosts.indexWhere((post) => post.id == postId);
        if (postIndex != -1) {
          recentPosts[postIndex] = recentPosts[postIndex].copyWith(
            aiReply: aiReply.trim(),
          );
        }
        print('AI reply added successfully for post: $postId');
        unawaited(_speakAiReply(aiReply.trim()));
      } else {
        debugPrint('Celion reply generation returned empty for post: $postId');
        Get.snackbar(
          'Celion reply unavailable',
          'Could not generate a reply right now. Check your Grok key and connection, then try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFFA000),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      print('Error generating AI reply for post $postId: $e');
      Get.snackbar(
        'Celion reply failed',
        'Posting worked, but Celion could not reply. Check your Grok key and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFFA000),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  String _formatMediaSummary(List<GratitudeMediaAttachment> media) {
    if (media.isEmpty) return 'media';

    var imageCount = 0;
    var videoCount = 0;

    for (final item in media) {
      if (item.type == GratitudeMediaType.image) {
        imageCount++;
      } else if (item.type == GratitudeMediaType.video) {
        videoCount++;
      }
    }

    final parts = <String>[];
    if (imageCount > 0) {
      parts.add('$imageCount photo${imageCount == 1 ? '' : 's'}');
    }
    if (videoCount > 0) {
      parts.add('$videoCount video${videoCount == 1 ? '' : 's'}');
    }

    return parts.isEmpty ? 'media' : parts.join(' and ');
  }

  /// Builds a safe prompt input for Celion when a user posts only media (no text).
  /// Returns null when there's truly nothing to analyze.
  String? _buildCelionGratitudeInput({
    required String text,
    required List<GratitudeMediaAttachment> media,
  }) {
    final trimmed = text.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (media.isEmpty) return null;

    final mediaSummary = _formatMediaSummary(media);
    return 'MEDIA_ONLY: User posted a gratitude entry with $mediaSummary and no text caption.';
  }

  /// Builds a safe "entryContent" string for milestone vault growth insights.
  /// We do not have vision here; avoid implying we know what the media contains.
  String? _buildMilestoneInsightsInput({
    required String text,
    required List<GratitudeMediaAttachment> media,
  }) {
    final trimmed = text.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (media.isEmpty) return null;

    final mediaSummary = _formatMediaSummary(media);
    return '''
MEDIA_ONLY_JOURNAL_ENTRY
- The user saved a gratitude post with $mediaSummary.
- There is no written caption.
- Do not infer the contents of the photo/video. Keep insights general and suggest a small reflective next step (e.g., add a one-sentence caption).
'''
        .trim();
  }

  TextEditingController commentControllerFor(String postId) {
    return _commentControllers.putIfAbsent(
      postId,
      () => TextEditingController(),
    );
  }

  bool isCommentBusy(String postId) => isPostingComment[postId] == true;

  Future<void> addCommentToPost(String postId) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Authentication Error',
        'Please sign in to comment on posts.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    final controller = commentControllerFor(postId);
    final text = controller.text.trim();
    if (text.isEmpty) {
      Get.snackbar(
        'Empty Comment',
        'Share a quick note of encouragement before sending.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
      return;
    }

    if (isCommentBusy(postId)) return;

    isPostingComment[postId] = true;
    try {
      await _firestoreService.addGratitudeComment(postId, {
        'uid': currentUser.uid,
        'text': text,
        'authorName': _authService.userDisplayName ?? 'Community Member',
        'authorPhotoUrl': _authService.currentUser?.photoURL,
      });

      controller.clear();

      final index = recentPosts.indexWhere((post) => post.id == postId);
      if (index != -1) {
        final post = recentPosts[index];
        recentPosts[index] = post.copyWith(commentCount: post.commentCount + 1);

        if (post.authorUid != null && post.authorUid != currentUser.uid) {
          unawaited(
            _firestoreService.addNotification(
              recipientUid: post.authorUid!,
              type: 'gratitude_comment',
              title: 'New comment on your gratitude',
              body:
                  '${_authService.userDisplayName ?? 'Someone'} commented: $text',
              data: {'postId': post.id, 'contentPreview': post.content},
            ),
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to add comment. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } finally {
      isPostingComment[postId] = false;
    }
  }

  void _ensureCommentSubscription(String postId) {
    if (_commentSubscriptions.containsKey(postId)) return;

    final sub = _firestoreService
        .getGratitudeComments(postId)
        .listen(
          (snapshot) {
            final comments = snapshot.docs
                .map((doc) => _mapCommentDocument(doc))
                .toList();
            commentsByPost[postId] = comments;
          },
          onError: (error) {
            debugPrint('Failed to load comments for $postId: $error');
          },
        );

    _commentSubscriptions[postId] = sub;
  }

  void ensureCommentsListener(String postId) {
    _ensureCommentSubscription(postId);
  }

  Future<void> deleteComment({
    required String postId,
    required String commentId,
  }) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    try {
      await _firestoreService.deleteGratitudeComment(
        postId: postId,
        commentId: commentId,
        requesterUid: currentUser.uid,
      );
      commentsByPost.update(postId, (existing) {
        final updated = existing
            .where((c) => c.id != commentId)
            .toList(growable: false);
        return updated;
      }, ifAbsent: () => <GratitudeComment>[]);
    } catch (e) {
      Get.snackbar(
        'Delete failed',
        'Could not delete that comment.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void _syncCommentSubscriptions(List<GratitudePost> posts) {
    final ids = posts.map((post) => post.id).toSet();
    for (final id in ids) {
      _ensureCommentSubscription(id);
    }

    final toRemove = _commentSubscriptions.keys
        .where((id) => !ids.contains(id))
        .toList();
    for (final id in toRemove) {
      _commentSubscriptions[id]?.cancel();
      _commentSubscriptions.remove(id);
      commentsByPost.remove(id);
      isPostingComment.remove(id);
      _commentControllers.remove(id)?.dispose();
    }
  }

  void _maybeScrollToPost() {
    final target = _pendingFocusPostId;
    if (target == null) return;
    final key = _postKeys[target];
    if (key == null) return;
    final ctx = key.currentContext;
    if (ctx == null) return;

    _pendingFocusPostId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        alignment: 0.05,
      );
    });
  }

  String likedBySummary(GratitudePost post) {
    if (post.hearts == 0 || post.likedByIds.isEmpty) return '';
    final firstId = post.likedByIds.first;
    final cached = likerNameCache[firstId];

    if (cached == null || cached.isEmpty) {
      _primeLikerName(firstId);
      return post.hearts == 1
          ? 'Liked by someone'
          : 'Liked by someone and others';
    }

    return post.hearts == 1
        ? 'Liked by $cached'
        : 'Liked by $cached and others';
  }

  String primaryLikerName(GratitudePost post) {
    if (post.hearts == 0 || post.likedByIds.isEmpty) return '';
    final firstId = post.likedByIds.first;
    final cached = likerNameCache[firstId];
    if (cached != null && cached.isNotEmpty) return cached;
    _primeLikerName(firstId);
    return 'someone';
  }

  Future<void> _primeLikerName(String uid) async {
    if (uid.isEmpty || likerNameCache.containsKey(uid)) return;
    try {
      final users = await _firestoreService.fetchUsersByIds([uid]);
      if (users.isEmpty) return;
      final name = _displayNameFor(users.first);
      likerNameCache[uid] = name;
    } catch (_) {
      // ignore fetch errors for inline label
    }
  }

  GratitudeComment _mapCommentDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return GratitudeComment(
      id: doc.id,
      text: (data['text'] ?? '').toString(),
      authorName: (data['authorName'] ?? 'Community Member').toString(),
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      authorPhotoUrl: data['authorPhotoUrl'] as String?,
      uid: data['uid'] as String?,
    );
  }

  String commentTimestamp(DateTime timestamp) {
    return _formatTimestamp(timestamp);
  }

  Future<void> showLikes(GratitudePost post) async {
    if (post.likedByIds.isEmpty) {
      Get.snackbar(
        'Hearts',
        'No likes yet. Be the first to send some love!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
      return;
    }

    try {
      final users = await _firestoreService.fetchUsersByIds(post.likedByIds);
      final likerItems = users
          .map(
            (u) => _LikerUser(
              uid: (u['uid'] ?? '').toString(),
              name: _displayNameFor(u),
              subtitle: (u['email'] ?? '').toString(),
              photoUrl: (u['profilePhotoUrl'] ?? '').toString(),
            ),
          )
          .toList();

      for (final item in likerItems) {
        if (item.uid.isNotEmpty && item.name.isNotEmpty) {
          likerNameCache[item.uid] = item.name;
        }
      }

      Get.bottomSheet(
        SizedBox(
          height: Get.height * 0.78,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite,
                        color: Colors.redAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Likes',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: Get.back,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Only you can see the total likes on this gratitude.',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: likerItems.isEmpty
                        ? Center(
                            child: Text(
                              'We couldn\'t load the names right now.',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: likerItems.length,
                            separatorBuilder: (_, __) => const Divider(
                              color: Colors.white12,
                              height: 12,
                            ),
                            itemBuilder: (_, idx) {
                              final user = likerItems[idx];
                              return _LikeTile(
                                user: user,
                                onTap: () => _openUserProfile(
                                  user.uid,
                                  name: user.name,
                                  photoUrl: user.photoUrl,
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      Get.snackbar(
        'Likes',
        'Unable to load who liked this right now.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void likePost(String postId, {GratitudePost? post}) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Authentication Error',
        'Please sign in to like posts.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    try {
      final postIndex = recentPosts.indexWhere((p) => p.id == postId);
      final targetPost =
          post ?? (postIndex != -1 ? recentPosts[postIndex] : null);

      // Check if this is the user's own post
      if (postIndex != -1) {
        final post = recentPosts[postIndex];
        // Prevent users from liking their own posts
        if (post.author == 'You') {
          Get.snackbar(
            'Cannot Like Own Post',
            'You cannot like your own gratitude posts.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFFFF9800),
            colorText: Colors.white,
          );
          return;
        }
      } else if (targetPost != null &&
          ((targetPost.authorUid != null &&
                  targetPost.authorUid == currentUser.uid) ||
              targetPost.author == 'You')) {
        Get.snackbar(
          'Cannot Like Own Post',
          'You cannot like your own gratitude posts.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF9800),
          colorText: Colors.white,
        );
        return;
      }

      final isCurrentlyLiked = targetPost?.isLiked ?? false;
      if (isCurrentlyLiked) {
        await _firestoreService.unlikeGratitudePost(postId, currentUser.uid);
      } else {
        await _firestoreService.likeGratitudePost(postId, currentUser.uid);
        if (targetPost != null &&
            targetPost.authorUid != null &&
            targetPost.authorUid != currentUser.uid) {
          unawaited(
            _firestoreService.addNotification(
              recipientUid: targetPost.authorUid!,
              type: 'gratitude_like',
              title: 'New heart on your gratitude',
              body:
                  '${_authService.userDisplayName ?? 'Someone'} liked your post.',
              data: {
                'postId': targetPost.id,
                'contentPreview': targetPost.content,
              },
            ),
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to like post. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void deletePost(String postId) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Authentication Error',
        'Please sign in to delete posts.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    try {
      // Show confirmation dialog
      final confirmed = await Get.dialog<bool>(
        AlertDialog(
          title: const Text('Delete Post'),
          content: const Text(
            'Are you sure you want to delete this gratitude post? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Get.key.currentState?.pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Get.key.currentState?.pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        GratitudePost? postToDelete;
        for (final post in recentPosts) {
          if (post.id == postId) {
            postToDelete = post;
            break;
          }
        }

        final mediaPaths =
            postToDelete?.media
                .expand(
                  (media) => [media.storagePath, media.thumbnailStoragePath],
                )
                .whereType<String>()
                .toList() ??
            [];

        if (mediaPaths.isNotEmpty) {
          try {
            await _storageService.deleteFiles(mediaPaths);
          } catch (_) {}
        }

        await _firestoreService.deleteGratitudePost(postId);
        await _firestoreService.deleteMilestoneVaultEntriesForSource(
          currentUser.uid,
          postId,
        );

        recentPosts.removeWhere((post) => post.id == postId);

        Get.snackbar(
          'Post Deleted',
          'Your gratitude post has been deleted.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF4CAF50),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      debugPrint('Failed to delete gratitude post: $e');
      Get.snackbar(
        'Error',
        'Failed to delete post. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void goBack() {
    Get.back();
  }

  void openFavorites() {
    Get.snackbar(
      'Favorites',
      'Favorites feature coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    }
  }

  String getTimestamp(GratitudePost post) {
    return _formatTimestamp(post.timestamp);
  }

  String formatCount(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}K';
    }
    return value.toString();
  }

  void _loadUserStatistics() {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      // Listen to user's posts to calculate statistics
      _firestoreService.getUserGratitudePosts(currentUser.uid).listen((
        snapshot,
      ) {
        try {
          final userPosts = snapshot.docs;
          gratitudeShared.value = userPosts.length;
          // Calculate total hearts received
          int totalHearts = 0;
          for (final doc in userPosts) {
            final data = doc.data() as Map<String, dynamic>;
            totalHearts += (data['likes'] ?? 0) as int;
          }
          heartsReceived.value = totalHearts;
        } catch (e) {
          print('Error processing user statistics: $e');
          // Keep existing statistics if there's an error
        }
      });
    }
  }

  // void _initializeSamplePosts() {
  //   // Add some sample posts with AI replies for demonstration
  //   recentPosts.addAll([
  //     GratitudePost(
  //       id: '1',
  //       content: 'I\'m grateful for my morning coffee and the quiet moments before the day begins.',
  //       author: 'Sarah M.',
  //       isAnonymous: false,
  //       timestamp: DateTime.now().subtract(Duration(hours: 2)),
  //       hearts: 12,
  //       isLiked: false,
  //       aiReply: 'What a beautiful way to start each day! ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã¢â‚¬Â¹Ãƒâ€¦Ã¢â‚¬Å“ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€šÃ‚Â¢T hose quiet moments are truly precious gifts.',
  //     ),
  //     GratitudePost(
  //       id: '2',
  //       content: 'Today marks 6 months sober. Grateful for every small victory that led me here.',
  //       author: 'Mike T.',
  //       isAnonymous: false,
  //       timestamp: DateTime.now().subtract(Duration(hours: 5)),
  //       hearts: 28,
  //       isLiked: true,
  //       aiReply: 'Six months is an incredible achievement! ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â°ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¸ÃƒÆ’Ã¢â‚¬Â¦ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¸ Each day sober is a testament to your strength.',
  //     ),
  //     GratitudePost(
  //       id: '3',
  //       content: 'I\'m thankful for my support group. They remind me I\'m not alone in this journey.',
  //       author: 'Anonymous',
  //       isAnonymous: true,
  //       timestamp: DateTime.now().subtract(Duration(hours: 8)),
  //       hearts: 15,
  //       isLiked: false,
  //       aiReply: 'Your support network is your superpower! ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â°ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¸ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ Sharing this journey makes all the difference.',
  //     ),
  //   ]);
  // }

  // Share functionality
  void sharePost(GratitudePost post) {
    final shareText = _createShareText(post);
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Share Gratitude',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            // Share options
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildShareOption(
                  icon: FontAwesomeIcons.shareNodes,
                  label: 'General',
                  color: AppTheme.accentPurple,
                  onTap: () => _shareGeneral(shareText),
                ),
                // _buildShareOption(
                //   icon: FontAwesomeIcons.xTwitter,
                //   label: 'X (Twitter)',
                //   color: const Color(
                //     0xFFE5E5E5,
                //   ), // Light gray (visible on dark background)
                //   onTap: () => _shareToX(shareText),
                // ),
                _buildShareOption(
                  icon: FontAwesomeIcons.xTwitter,
                  label: 'X (Twitter)',
                  color: const Color(0xFFE5E5E5),
                  onTap: () => _shareToX(post), // ← pass the post, not the text
                ),
                // _buildShareOption(
                //   icon: FontAwesomeIcons.facebook,
                //   label: 'Facebook',
                //   color: const Color(0xFF1877F2),
                //   onTap: () => _shareToFacebook(shareText),
                // ),
                _buildShareOption(
                  icon: FontAwesomeIcons.facebook,
                  label: 'Facebook',
                  color: const Color(0xFF1877F2),
                  onTap: () => _shareToFacebook(post), // ← pass the post
                ),

                // _buildShareOption(
                //   icon: FontAwesomeIcons.instagram,
                //   label: 'Instagram',
                //   color: const Color(0xFFE4405F),
                //   onTap: () => _shareToInstagram(shareText),
                // ),
                _buildShareOption(
                  icon: FontAwesomeIcons.instagram,
                  label: 'Instagram',
                  color: const Color(0xFFE4405F),
                  onTap: () => _shareToInstagram(post), // ← pass the post
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        Get.back(); // Close bottom sheet
        onTap();
      },
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3), width: 1),
            ),
            child: Center(child: FaIcon(icon, color: color, size: 28)),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _createShareText(GratitudePost post) {
    final sections = <String>[];
    final trimmedContent = post.content.trim();

    if (trimmedContent.isNotEmpty) {
      sections.add(trimmedContent);
    }

    if (post.media.isNotEmpty) {
      if (sections.isNotEmpty) {
        sections.add('');
      }
      sections.add('Media attachments:');
      for (final media in post.media) {
        final label = media.type == GratitudeMediaType.image
            ? 'Photo'
            : 'Video';
        sections.add('$label: ${media.url}');
      }
    }

    return sections.join('\n');
  }

  void _shareGeneral(String text) {
    Share.share(text, subject: 'Gratitude from SoberSynq');
  }

  // void _shareToX(String text) {
  //   final encodedText = Uri.encodeComponent(text);
  //   final url = 'https://twitter.com/intent/tweet?text=$encodedText';
  //   _launchUrl(url);
  // }

  Future<void> _shareToX(GratitudePost post) async {
    final caption = _captionFor(post);

    // X supports up to 4 images per post
    final images = post.media
        .where((m) => m.type == GratitudeMediaType.image)
        .take(4)
        .toList();

    try {
      if (images.isEmpty) {
        // No media → system sheet with text only (user chooses X)
        await Share.share(caption, subject: 'Gratitude from SoberSynq');
        return;
      }

      // Download each image to temp and share as files
      final xfiles = <XFile>[];
      for (final m in images) {
        xfiles.add(await _downloadAsXFile(m.url));
      }

      await Share.shareXFiles(
        xfiles,
        text: caption,
        subject: 'Gratitude from SoberSynq',
      );
    } catch (e) {
      // Fallback: share text only if any error
      await Share.share(caption, subject: 'Gratitude from SoberSynq');
      Get.snackbar(
        'Share',
        'Couldn’t attach images automatically. Shared text only.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
    }
  }

  // void _shareToFacebook(String text) async {
  //   try {
  //     // Use system share sheet - this is the most reliable approach
  //     // It will show all available sharing options including Facebook
  //     await Share.share(text, subject: 'Gratitude from SoberSynq');
  //   } catch (e) {
  //     print('System share failed: $e');
  //     // Fallback: Copy to clipboard and show instructions
  //     try {
  //       await _copyToClipboard(text);
  //       Get.snackbar(
  //         'Text Copied',
  //         'Gratitude text copied to clipboard. You can now paste it anywhere!',
  //         snackPosition: SnackPosition.BOTTOM,
  //         backgroundColor: const Color(0xFF1877F2),
  //         colorText: Colors.white,
  //         duration: const Duration(seconds: 3),
  //         icon: const Icon(Icons.copy, color: Colors.white),
  //       );
  //     } catch (clipboardError) {
  //       print('Clipboard copy failed: $clipboardError');
  //       Get.snackbar(
  //         'Share Error',
  //         'Unable to share. Please try again.',
  //         snackPosition: SnackPosition.BOTTOM,
  //         backgroundColor: const Color(0xFFFF5722),
  //         colorText: Colors.white,
  //       );
  //     }
  //   }
  // }

  Future<void> _shareToFacebook(GratitudePost post) async {
    final caption = _captionFor(post);

    // Prefer images (FB allows multiple); fallback to a single video if no images.
    final images = post.media
        .where((m) => m.type == GratitudeMediaType.image)
        .take(10) // FB supports many; 10 is a sane cap
        .toList();

    final videos = post.media
        .where((m) => m.type == GratitudeMediaType.video)
        .take(1) // typically one video per share
        .toList();

    try {
      if (images.isNotEmpty) {
        final files = <XFile>[];
        for (final m in images) {
          files.add(await _downloadAsXFile(m.url));
        }
        await Share.shareXFiles(
          files,
          text: caption,
          subject: 'Gratitude from SoberSynq',
        );
        return;
      }

      if (videos.isNotEmpty) {
        // Try sharing the first video if there are no images
        final vf = await _downloadAsXFile(
          videos.first.url,
          filenameHint: 'video.mp4',
        );
        await Share.shareXFiles(
          [vf],
          text: caption,
          subject: 'Gratitude from SoberSynq',
        );
        return;
      }

      // No media → text-only
      await Share.share(caption, subject: 'Gratitude from SoberSynq');
    } catch (e) {
      // Fallback to text-only if anything fails
      await Share.share(caption, subject: 'Gratitude from SoberSynq');
      Get.snackbar(
        'Share',
        'Couldn’t attach media automatically. Shared text only.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
    }
  }

  // void _shareToInstagram(String text) {
  //   // Instagram doesn't support direct text sharing via URL
  //   // We'll copy to clipboard and show instructions
  //   Share.share(text, subject: 'Share to Instagram');
  //   Get.snackbar(
  //     'Instagram Share',
  //     'Text copied! Open Instagram and paste in your story or post.',
  //     snackPosition: SnackPosition.BOTTOM,
  //     backgroundColor: const Color(0xFFE4405F),
  //     colorText: Colors.white,
  //     duration: const Duration(seconds: 4),
  //   );
  // }

  Future<void> _shareToInstagram(GratitudePost post) async {
    final caption = _captionFor(post);

    // Instagram: prefer multiple images; if none, fallback to a single video.
    final images = post.media
        .where((m) => m.type == GratitudeMediaType.image)
        .take(10) // IG supports multiple; cap at 10 (carousel limit)
        .toList();

    final videos = post.media
        .where((m) => m.type == GratitudeMediaType.video)
        .take(1) // one video is typical
        .toList();

    // Pre-copy caption because IG often ignores incoming text
    try {
      await Clipboard.setData(ClipboardData(text: caption));
    } catch (_) {
      // Non-fatal if this fails
    }

    try {
      if (images.isNotEmpty) {
        final files = <XFile>[];
        for (final m in images) {
          files.add(await _downloadAsXFile(m.url));
        }
        await Share.shareXFiles(
          files,
          text: caption, // IG may ignore; we’ve copied it to clipboard already
          subject: 'Gratitude from SoberSynq',
        );

        Get.snackbar(
          'Instagram',
          'Caption copied. If it doesn’t appear, just paste it in Instagram.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFE4405F),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        return;
      }

      if (videos.isNotEmpty) {
        final vf = await _downloadAsXFile(
          videos.first.url,
          filenameHint: 'video.mp4',
        );
        await Share.shareXFiles(
          [vf],
          text: caption,
          subject: 'Gratitude from SoberSynq',
        );

        Get.snackbar(
          'Instagram',
          'Caption copied. If it doesn’t appear, just paste it in Instagram.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFE4405F),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        return;
      }

      // No media → text-only share + reminder
      await Share.share(caption, subject: 'Gratitude from SoberSynq');
      Get.snackbar(
        'Instagram',
        'Caption copied. Open Instagram and paste it in your post or story.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFE4405F),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      // Fallback to text-only if anything fails
      await Share.share(caption, subject: 'Gratitude from SoberSynq');
      Get.snackbar(
        'Share',
        'Couldn’t attach media automatically. Caption is copied—paste it in Instagram.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
    }
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'Error',
          'Could not open the app. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to share. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<void> _copyToClipboard(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (e) {
      print('Failed to copy to clipboard: $e');
      throw Exception('Failed to copy text to clipboard');
    }
  }

  // Build a short caption for X without media URLs, with proper author credit.
  String _captionFor(GratitudePost post) {
    final txt = post.content.trim();
    final by = _authorDisplayNameForShare(post);

    // You can customize this line (add hashtags/handles as needed)
    final base = txt.isEmpty ? 'Gratitude' : txt;

    // Keep to 280-friendly; short + attribution
    return '$base\n— $by';
  }

  // Download a remote image to temp and expose it as XFile for share_plus
  Future<XFile> _downloadAsXFile(String url, {String? filenameHint}) async {
    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) {
      throw Exception('Failed to download media: $url');
    }

    final dir = await getTemporaryDirectory();
    final bytes = res.bodyBytes;

    // Try to guess the mime/extension
    final mimeType = lookupMimeType(filenameHint ?? '', headerBytes: bytes);
    String ext = 'jpg';
    if (mimeType != null) {
      if (mimeType.contains('png'))
        ext = 'png';
      else if (mimeType.contains('gif'))
        ext = 'gif';
      else if (mimeType.contains('webp'))
        ext = 'webp';
      else if (mimeType.contains('heic'))
        ext = 'heic';
    }

    final filename =
        filenameHint ?? 'share_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes);

    return XFile(file.path, mimeType: mimeType ?? 'image/jpeg');
  }

  void _openUserProfile(String uid, {String? name, String? photoUrl}) {
    if (uid.isEmpty) return;
    Get.toNamed(AppRoutes.userProfile, arguments: {
      'uid': uid,
      if (name != null && name.isNotEmpty) 'name': name,
      if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
    });
  }

  String _displayNameFor(Map<String, dynamic> user) {
    final fullName = (user['fullName'] ?? '').toString().trim();
    if (fullName.isNotEmpty) return fullName;
    final email = (user['email'] ?? '').toString().trim();
    if (email.isNotEmpty) return email.split('@').first;
    return 'Community Member';
  }

  // Decide what author text to show in shared captions.
  // Never show "You" to outside audiences.
  String _authorDisplayNameForShare(GratitudePost post) {
    if (post.isAnonymous) return 'Anonymous';

    // If this post was normalized to 'You' locally, use the actual current user's name.
    if (post.author.trim().toLowerCase() == 'you') {
      final name = _authService.userDisplayName?.trim();
      return (name == null || name.isEmpty) ? 'Me' : name;
    }

    // Otherwise keep the author's provided/display name.
    return post.author.trim().isEmpty ? 'Community Member' : post.author.trim();
  }

  // Optional: prevent sharing private posts
  bool _canShareExternally(GratitudePost post) {
    // Allow if public, or if it's the current user's post labeled as 'You'
    return post.isPublic || post.author.trim().toLowerCase() == 'you';
  }
}

class _LikerUser {
  _LikerUser({
    required this.uid,
    required this.name,
    required this.subtitle,
    required this.photoUrl,
  });

  final String uid;
  final String name;
  final String subtitle;
  final String photoUrl;
}

class _LikeTile extends StatelessWidget {
  const _LikeTile({required this.user, required this.onTap});

  final _LikerUser user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.accentPurple.withOpacity(0.35),
              ),
            ),
            child: ClipOval(
              child: user.photoUrl.isNotEmpty
                  ? Image.network(
                      user.photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fallbackAvatar(),
                    )
                  : _fallbackAvatar(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                if (user.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.subtitle,
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.accentPurple.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.accentPurple.withOpacity(0.35),
              ),
            ),
            child: Text(
              'View',
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      color: AppTheme.surfaceColor.withOpacity(0.5),
      child: const Center(
        child: Icon(Icons.person_outline, color: Colors.white70, size: 20),
      ),
    );
  }
}
