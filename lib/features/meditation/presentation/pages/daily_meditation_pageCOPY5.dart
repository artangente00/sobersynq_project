import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'package:sober_synq/core/models/meditation_models.dart';
import 'package:sober_synq/features/meditation/presentation/controllers/meditation_controller.dart';

class DailyMeditationPage extends StatelessWidget {
  const DailyMeditationPage({super.key});

  // Helper to check if video ID is a placeholder
  bool _isPlaceholderVideo(String videoId) {
    return videoId.startsWith('BUNNY_VIDEO_GUID');
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MeditationController());

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F172A), // slate-950
              Color(0xFF581C87), // purple-950
              Color(0xFF0F172A), // slate-900
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(controller),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller.scrollController,
                  child: Column(
                    children: [
                      const SizedBox(height: 24),

                      // Video Player Section
                      Obx(() {
                        if (controller.currentVideo.value != null) {
                          return _buildVideoPlayer(controller);
                        }
                        return const SizedBox.shrink();
                      }),

                      const SizedBox(height: 24),

                      // Category Tabs
                      _buildCategoryTabs(controller),

                      const SizedBox(height: 24),

                      // Video Grid
                      Obx(() => _buildVideoGrid(controller)),

                      const SizedBox(height: 24),

                      // Sleep Section Callout (only for sleep category)
                      Obx(() {
                        if (controller.activeCategory.value == 'sleep') {
                          return _buildSleepCallout();
                        }
                        return const SizedBox.shrink();
                      }),

                      const SizedBox(height: 24),

                      // Sacred Space Statement
                      _buildSacredSpaceStatement(),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(MeditationController controller) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          // Back button
          Row(
            children: [
              InkWell(
                onTap: () => Get.back(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Title section with floating sparkle
          Stack(
            alignment: Alignment.center,
            children: [
              // Floating background sparkle
              TweenAnimationBuilder(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(seconds: 6),
                builder: (context, double value, child) {
                  return Transform.translate(
                    offset: Offset(0, -20 * (value < 0.5 ? value : 1 - value)),
                    child: Transform.rotate(
                      angle: 0.1 * (value < 0.5 ? value : 1 - value),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 200,
                        color: Colors.purple.withOpacity(0.2),
                      ),
                    ),
                  );
                },
              ),

              // Title
              Column(
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFFA78BFA),
                        Color(0xFFEC4899),
                        Color(0xFF8B5CF6),
                      ],
                    ).createShader(bounds),
                    child: const Text(
                      'Daily Meditation',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'serif',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '& Healing Frequencies',
                    style: TextStyle(
                      fontSize: 22,
                      color: Color(0xFFD8B4FE),
                      fontWeight: FontWeight.w300,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Divider
                  Container(
                    width: 128,
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.purple.shade400,
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Sacred Space Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF8B5CF6).withOpacity(0.2),
                          const Color(0xFFEC4899).withOpacity(0.2),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFF8B5CF6).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: Colors.purple.shade300,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Sacred Healing Space - Ad-Free Experience',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.purple.shade200,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer(MeditationController controller) {
    final video = controller.currentVideo.value!;
    final isPlaceholder = _isPlaceholderVideo(video.id);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x991E1B4B), Color(0x99581C87)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.purple.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(color: Colors.purple.withOpacity(0.3), blurRadius: 60),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Video iframe or placeholder
            Container(
              height: 400,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: isPlaceholder
                    ? _buildVideoPlaceholder()
                    : _buildRealVideoPlayer(controller, video),
              ),
            ),

            const SizedBox(height: 24),

            // Video Info
            Text(
              video.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFamily: 'serif',
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Text(
              video.description,
              style: const TextStyle(fontSize: 16, color: Color(0xFFD8B4FE)),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    video.duration,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD8B4FE),
                    ),
                  ),
                ),
                if (isPlaceholder) ...[
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.orange.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.upcoming,
                          size: 14,
                          color: Colors.orange.shade300,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Coming Soon',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange.shade200,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlaceholder() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple.shade900.withOpacity(0.5),
            Colors.pink.shade900.withOpacity(0.3),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.video_library_outlined,
              size: 80,
              color: Colors.white.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Video Coming Soon',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'This meditation will be available shortly.\nUpload to Bunny.net to enable playback.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 14,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRealVideoPlayer(
    MeditationController controller,
    MeditationVideo video,
  ) {
    return InAppWebView(
      // Optional but helpful: forces rebuild if needed
      key: ValueKey(video.id),

      initialUrlRequest: URLRequest(
        url: WebUri(controller.getBunnyEmbedUrl(video.id)),
      ),
      onWebViewCreated: (webCtrl) {
        controller.webViewController = webCtrl;
      },
      initialSettings: InAppWebViewSettings(
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
      ),
    );
  }

  Widget _buildCategoryTabs(MeditationController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: controller.categories.map((category) {
            return Obx(() {
              final isActive = controller.activeCategory.value == category.id;

              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () => controller.setActiveCategory(category.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: isActive
                          ? LinearGradient(colors: category.gradientColors)
                          : null,
                      color: isActive ? null : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: category.gradientColors[0].withOpacity(
                                  0.4,
                                ),
                                blurRadius: 20,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          category.icon,
                          size: 20,
                          color: isActive
                              ? Colors.white
                              : const Color(0xFFD8B4FE),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          category.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isActive
                                ? Colors.white
                                : const Color(0xFFD8B4FE),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            });
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildVideoGrid(MeditationController controller) {
    final videos = controller.currentVideos;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: videos.map((video) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _buildVideoCard(video, controller),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVideoCard(
    MeditationVideo video,
    MeditationController controller,
  ) {
    final isPlaceholder = _isPlaceholderVideo(video.id);
    final isCurrentVideo = controller.currentVideo.value?.id == video.id;

    return GestureDetector(
      onTap: () => controller.playVideo(video),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isCurrentVideo
                ? [
                    const Color(0xFF8B5CF6).withOpacity(0.3),
                    const Color(0xFFEC4899).withOpacity(0.2),
                  ]
                : [
                    const Color(0xFF8B5CF6).withOpacity(0.1),
                    const Color(0xFFEC4899).withOpacity(0.05),
                  ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrentVideo
                ? Colors.purple.withOpacity(0.5)
                : Colors.purple.withOpacity(0.2),
            width: isCurrentVideo ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Thumbnail
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.purple.shade900.withOpacity(0.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Thumbnail image from Bunny CDN with fallback
                    if (!isPlaceholder)
                      _BunnyThumbnail(
                        videoId: video.id,
                        thumbnailUrl: video.getThumbnailUrl(),
                      )
                    else
                      // Placeholder video gradient
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.purple.shade800,
                              Colors.pink.shade900,
                            ],
                          ),
                        ),
                        child: Icon(
                          Icons.upcoming_outlined,
                          size: 40,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    // Semi-transparent overlay for better play button visibility
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.3),
                          ],
                        ),
                      ),
                    ),
                    // Play icon overlay
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          isPlaceholder
                              ? Icons.upcoming_outlined
                              : Icons.play_arrow_rounded,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // Currently playing indicator
                    if (isCurrentVideo)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade600,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.purple.withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.graphic_eq,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    video.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontFamily: 'serif',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 6),

                  // Description
                  Text(
                    video.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFFD8B4FE),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 8),

                  // Duration and Status
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.purple.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          video.duration,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFC084FC),
                          ),
                        ),
                      ),
                      if (isPlaceholder) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.orange.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule,
                                size: 10,
                                color: Colors.orange.shade300,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Soon',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange.shade200,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSleepCallout() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.indigo.shade900.withOpacity(0.5),
              Colors.purple.shade900.withOpacity(0.5),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.indigo.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(
              Icons.nightlight_round,
              size: 48,
              color: Colors.indigo.shade300,
            ),
            const SizedBox(height: 16),
            const Text(
              'Overnight Healing Journeys',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontFamily: 'serif',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'These extended frequency sessions are designed to accompany your entire sleep cycle, promoting deep cellular repair, dream exploration, and restorative rest. Press play and drift into healing.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.purple.shade200,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF8B5CF6).withOpacity(0.2),
                    const Color(0xFFEC4899).withOpacity(0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF8B5CF6).withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: Colors.indigo.shade300,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Uninterrupted healing all night long',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.indigo.shade200,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSacredSpaceStatement() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.purple.shade900.withOpacity(0.3),
              Colors.pink.shade900.withOpacity(0.3),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.purple.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              'Sacred Healing Space',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.purple.shade200,
                fontFamily: 'serif',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'All meditations within the SOBERSYNQ app are presented in a clean, ad-free environment to honor your recovery journey. We believe healing content should be free from commercial interruption.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.purple.shade300,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom widget that tries multiple Bunny CDN thumbnail URL formats
/// Falls back gracefully if primary thumbnail doesn't exist
class _BunnyThumbnail extends StatefulWidget {
  final String videoId;
  final String thumbnailUrl;

  const _BunnyThumbnail({required this.videoId, required this.thumbnailUrl});

  @override
  State<_BunnyThumbnail> createState() => _BunnyThumbnailState();
}

class _BunnyThumbnailState extends State<_BunnyThumbnail> {
  int _currentUrlIndex = 0;
  bool _allUrlsFailed = false;

  List<String> get _thumbnailUrls {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    final videoId = widget.videoId;
    return [
      // PRIMARY: Use video.bunnycdn.com which bypasses CDN security restrictions
      'https://video.bunnycdn.com/$libraryId/$videoId/thumbnail.jpg',
      // Fallback 1: Standard CDN URL format
      'https://vz-$libraryId.b-cdn.net/$videoId/thumbnail.jpg',
      // Fallback 2: preview WebP (animated, often available)
      'https://vz-$libraryId.b-cdn.net/$videoId/preview.webp',
      // Fallback 3: Use iframe thumbnail endpoint
      'https://iframe.mediadelivery.net/embed/$libraryId/$videoId?thumbnail=true',
    ];
  }

  void _tryNextUrl() {
    if (_currentUrlIndex < _thumbnailUrls.length - 1) {
      setState(() {
        _currentUrlIndex++;
      });
    } else {
      setState(() {
        _allUrlsFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_allUrlsFailed) {
      return _buildFallbackGradient();
    }

    return Image.network(
      _thumbnailUrls[_currentUrlIndex],
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return _buildLoadingState(loadingProgress);
      },
      errorBuilder: (context, error, stackTrace) {
        // Try next URL format on next frame
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tryNextUrl();
        });
        return _buildLoadingState(null);
      },
    );
  }

  Widget _buildLoadingState(ImageChunkEvent? loadingProgress) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.purple.shade800, Colors.pink.shade900],
        ),
      ),
      child: Center(
        child: loadingProgress != null
            ? CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                color: Colors.purple.shade300,
              )
            : CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.purple.shade300,
              ),
      ),
    );
  }

  Widget _buildFallbackGradient() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.purple.shade800, Colors.pink.shade900],
        ),
      ),
      child: Icon(
        Icons.self_improvement,
        size: 40,
        color: Colors.white.withOpacity(0.5),
      ),
    );
  }
}
