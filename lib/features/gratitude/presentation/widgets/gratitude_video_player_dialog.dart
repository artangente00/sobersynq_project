import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/widgets/app_cached_image.dart';

class GratitudeVideoPlaybackCache {
  GratitudeVideoPlaybackCache._();

  static const int _maxCachedControllers = 4;
  static final LinkedHashMap<String, _CachedGratitudeVideo> _entries =
      LinkedHashMap<String, _CachedGratitudeVideo>();

  static void preload(String videoUrl) {
    _preload(videoUrl);
  }

  static bool isCached(String videoUrl) {
    final entry = _entries[videoUrl.trim()];
    return entry != null && !entry.failed && !entry.disposed;
  }

  static _CachedGratitudeVideo? _preload(String videoUrl) {
    final url = videoUrl.trim();
    final uri = url.isEmpty ? null : Uri.tryParse(url);
    if (uri == null) return null;

    final existing = _entries.remove(url);
    if (existing != null) {
      if (existing.failed && existing.refCount == 0) {
        existing.dispose();
      } else {
        _entries[url] = existing;
        return existing;
      }
    }

    final controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    late final _CachedGratitudeVideo entry;
    final initialization = controller.initialize().then((_) {
      if (!entry.disposed) {
        controller.setLooping(true);
      }
    });
    entry = _CachedGratitudeVideo(
      controller: controller,
      initialization: initialization,
    );

    _entries[url] = entry;
    initialization.catchError((_) {
      entry.failed = true;
      final current = _entries[url];
      if (identical(current, entry) && entry.refCount == 0) {
        _entries.remove(url);
        entry.dispose();
      }
    });
    _evictIdleControllers();
    return entry;
  }

  static _CachedGratitudeVideo? _acquire(String videoUrl) {
    final entry = _preload(videoUrl);
    entry?.refCount++;
    return entry;
  }

  static void release(String videoUrl) {
    final url = videoUrl.trim();
    final entry = _entries[url];
    if (entry == null) return;

    if (entry.refCount > 0) {
      entry.refCount--;
    }
    if (entry.failed && entry.refCount == 0) {
      _entries.remove(url);
      entry.dispose();
      return;
    }
    _evictIdleControllers();
  }

  static void _evictIdleControllers() {
    while (_entries.length > _maxCachedControllers) {
      final oldestKey = _entries.keys.first;
      final oldestEntry = _entries[oldestKey]!;
      if (oldestEntry.refCount > 0) {
        _entries.remove(oldestKey);
        _entries[oldestKey] = oldestEntry;
        if (_entries.values.every((entry) => entry.refCount > 0)) {
          break;
        }
        continue;
      }

      _entries.remove(oldestKey);
      oldestEntry.dispose();
    }
  }
}

class _CachedGratitudeVideo {
  _CachedGratitudeVideo({
    required this.controller,
    required this.initialization,
  });

  final VideoPlayerController controller;
  final Future<void> initialization;
  int refCount = 0;
  bool failed = false;
  bool disposed = false;

  void dispose() {
    if (disposed) return;
    disposed = true;
    controller.dispose();
  }
}

class GratitudeVideoPlayerDialog extends StatefulWidget {
  const GratitudeVideoPlayerDialog({
    super.key,
    required this.videoUrl,
    this.thumbnailUrl,
  });

  final String videoUrl;
  final String? thumbnailUrl;

  @override
  State<GratitudeVideoPlayerDialog> createState() =>
      _GratitudeVideoPlayerDialogState();
}

class _GratitudeVideoPlayerDialogState
    extends State<GratitudeVideoPlayerDialog> {
  VideoPlayerController? _controller;
  late final Future<void> _initialization;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final entry = GratitudeVideoPlaybackCache._acquire(widget.videoUrl);
    if (entry == null) {
      _initialization = Future<void>.error(
        StateError('Invalid gratitude video URL'),
      );
      return;
    }

    _controller = entry.controller..addListener(_handleControllerChanged);
    _initialization = entry.initialization.then((_) async {
      final controller = _controller;
      if (!mounted || controller == null) return;

      if (controller.value.duration > Duration.zero &&
          controller.value.position >= controller.value.duration) {
        await controller.seekTo(Duration.zero);
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    final controller = _controller;
    controller?.removeListener(_handleControllerChanged);
    controller?.pause();
    GratitudeVideoPlaybackCache.release(widget.videoUrl);
    super.dispose();
  }

  void _handleControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onVideoTap() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    setState(() {
      if (controller.value.isPlaying) {
        controller.pause();
      } else {
        _started = true;
        controller.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              FutureBuilder<void>(
                future: _initialization,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.done &&
                      !snapshot.hasError &&
                      controller != null &&
                      controller.value.isInitialized) {
                    final aspectRatio = controller.value.aspectRatio == 0
                        ? 16 / 9
                        : controller.value.aspectRatio;
                    final isPlaying = controller.value.isPlaying;

                    return GestureDetector(
                      onTap: _onVideoTap,
                      child: AspectRatio(
                        aspectRatio: aspectRatio,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            VideoPlayer(controller),
                            if (!isPlaying) _buildPausedOverlay(),
                          ],
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Container(
                      height: 220,
                      color: Colors.black,
                      alignment: Alignment.center,
                      child: const Text(
                        'Unable to load video',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return _buildLoadingState();
                },
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    final thumbnailUrl = widget.thumbnailUrl?.trim() ?? '';
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          if (thumbnailUrl.isNotEmpty)
            AppCachedImage(
              imageUrl: thumbnailUrl,
              fit: BoxFit.cover,
              placeholder: Container(color: Colors.black),
              errorWidget: Container(color: Colors.black87),
            )
          else
            Container(color: Colors.black),
          Container(color: Colors.black.withValues(alpha: 0.45)),
          const Center(child: CircularProgressIndicator(color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildPausedOverlay() {
    final thumbnailUrl = widget.thumbnailUrl?.trim() ?? '';
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!_started && thumbnailUrl.isNotEmpty)
          AppCachedImage(
            imageUrl: thumbnailUrl,
            fit: BoxFit.cover,
            placeholder: const SizedBox.shrink(),
            errorWidget: const SizedBox.shrink(),
          ),
        Container(color: Colors.black.withValues(alpha: 0.30)),
        const Center(
          child: Icon(Icons.play_circle_fill, color: Colors.white, size: 72),
        ),
      ],
    );
  }
}
