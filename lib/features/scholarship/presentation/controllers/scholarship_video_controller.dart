import 'dart:async';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../models/scholarship_video.dart';
import '../../services/scholarship_service.dart';

class ScholarshipVideoController extends GetxController {
  ScholarshipVideoController({
    ScholarshipService? service,
    required this.videoId,
  }) : _service = service ?? ScholarshipService();

  final ScholarshipService _service;
  final String videoId;

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final RxDouble progress = 0.0.obs;
  final RxBool canContinue = false.obs;
  final RxString rawVideoUrl = ''.obs;
  final RxString playbackUrl = ''.obs;

  ScholarshipVideo? video;
  String? sessionId;
  VideoPlayerController? player;

  StreamSubscription? _ticker;
  VoidCallback? _playerListener;

  @override
  void onInit() {
    super.onInit();
    _start();
  }

  Uri _safeParseUri(String url) {
    try {
      return Uri.parse(url);
    } catch (_) {
      return Uri.parse(Uri.encodeFull(url));
    }
  }

  Future<String> _resolvePlaybackUrl(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      // If this is a Firebase Storage object URL but not a direct media URL,
      // resolve it to an actual download URL for playback.
      try {
        final uri = Uri.parse(trimmed);
        final host = (uri.host).toLowerCase();
        final isFirebaseStorage =
            host.contains('firebasestorage.googleapis.com') ||
            host.contains('storage.firebase.google.com');
        final needsAltMedia = uri.queryParameters['alt'] != 'media';
        final hasToken = (uri.queryParameters['token'] ?? '').isNotEmpty;

        // If the URL already has a token, we can usually make it playable by
        // forcing `alt=media` without needing Storage SDK permissions.
        if (isFirebaseStorage && hasToken && needsAltMedia) {
          final qp = Map<String, String>.from(uri.queryParameters);
          qp['alt'] = 'media';
          return uri.replace(queryParameters: qp).toString();
        }

        if (isFirebaseStorage && (needsAltMedia || !hasToken)) {
          return await FirebaseStorage.instance
              .refFromURL(trimmed)
              .getDownloadURL();
        }
      } catch (_) {
        // ignore
      }

      return trimmed;
    }

    // Support Firebase Storage-style URLs/paths for easier seeding.
    // - gs://<bucket>/<path>
    // - <path> (e.g. scholarship_videos/foo.mp4)
    try {
      if (lower.startsWith('gs://')) {
        return await FirebaseStorage.instance
            .refFromURL(trimmed)
            .getDownloadURL();
      }

      final storagePath = trimmed.startsWith('/')
          ? trimmed.substring(1)
          : trimmed;
      return await FirebaseStorage.instance.ref(storagePath).getDownloadURL();
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print(
          '[Scholarship] Failed to resolve playback URL: $e (raw: $trimmed)',
        );
      }
      return trimmed;
    }
  }

  Future<void> _start() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      rawVideoUrl.value = '';
      playbackUrl.value = '';
      canContinue.value = false;
      progress.value = 0.0;

      final started = await _service.startVideo(videoId);
      sessionId = started.sessionId;
      video = started.video;

      if (video == null || (video?.videoUrl ?? '').isEmpty) {
        throw StateError('Missing video URL.');
      }
      if ((sessionId ?? '').isEmpty) {
        throw StateError('Missing session id.');
      }

      rawVideoUrl.value = video!.videoUrl;
      final resolved = await _resolvePlaybackUrl(video!.videoUrl);
      playbackUrl.value = resolved;
      if (resolved.trim().isEmpty) {
        throw StateError('Missing playback URL.');
      }

      await _disposePlayer();

      player = VideoPlayerController.networkUrl(_safeParseUri(resolved));
      await player!.initialize();

      _playerListener = () {
        final p = player;
        if (p == null) return;
        final v = p.value;
        if (v.hasError) {
          final err = v.errorDescription ?? 'Unknown playback error';
          if (errorMessage.value.isEmpty) {
            errorMessage.value = kDebugMode
                ? 'Video playback error: $err'
                : 'Could not play the video. Please try again later.';
          }
          if (kDebugMode) {
            // ignore: avoid_print
            print('[Scholarship] Video player error: $err');
          }
        }
      };
      player!.addListener(_playerListener!);
      await player!.play();

      _ticker = Stream.periodic(const Duration(milliseconds: 250)).listen((_) {
        final p = player;
        if (p == null || !p.value.isInitialized) return;

        final duration = p.value.duration.inMilliseconds;
        final position = p.value.position.inMilliseconds;
        if (duration <= 0) return;

        final frac = (position / duration).clamp(0.0, 1.0);
        progress.value = frac;

        final isComplete = position >= (duration - 500);
        if (!canContinue.value && (isComplete || frac >= 0.98)) {
          canContinue.value = true;
        }
      });
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('[Scholarship] Video start failed: $e');
      }
      errorMessage.value = kDebugMode
          ? 'Could not start the video: $e'
          : 'Could not start the video. Please try again later.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> retry() async {
    await _disposePlayer();
    await _start();
  }

  Future<void> _disposePlayer() async {
    _ticker?.cancel();
    _ticker = null;

    final p = player;
    if (p != null) {
      final listener = _playerListener;
      if (listener != null) {
        try {
          p.removeListener(listener);
        } catch (_) {
          // ignore
        }
      }
      _playerListener = null;

      try {
        await p.pause();
      } catch (_) {
        // ignore
      }
      await p.dispose();
    }
    player = null;
  }

  Future<void> onContinue() async {
    final sid = sessionId;
    if (sid == null || sid.isEmpty) return;
    await _service.markWatchedComplete(sid);
  }

  void togglePlay() {
    final p = player;
    if (p == null || !p.value.isInitialized) return;
    if (p.value.isPlaying) {
      p.pause();
    } else {
      p.play();
    }
  }

  @override
  void onClose() {
    unawaited(_disposePlayer());
    super.onClose();
  }
}
