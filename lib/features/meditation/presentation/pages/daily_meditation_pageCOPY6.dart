import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'package:sober_synq/core/models/meditation_models.dart';
import 'package:sober_synq/features/meditation/presentation/controllers/meditation_controller.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';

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
              _buildHeader(context, controller),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller.scrollController,
                  child: Column(
                    children: [
                      SizedBox(height: UiScale.s(24)),

                      // Video Player Section
                      Obx(() {
                        if (controller.currentVideo.value != null) {
                          return _buildVideoPlayer(controller);
                        }
                        return const SizedBox.shrink();
                      }),

                      SizedBox(height: UiScale.s(24)),

                      // Category Tabs
                      _buildCategoryTabs(controller),

                      SizedBox(height: UiScale.s(24)),

                      // Video Grid
                      Obx(() => _buildVideoGrid(controller)),

                      SizedBox(height: UiScale.s(24)),

                      // Sleep Section Callout (only for sleep category)
                      Obx(() {
                        if (controller.activeCategory.value == 'sleep') {
                          return _buildSleepCallout();
                        }
                        return const SizedBox.shrink();
                      }),

                      SizedBox(height: UiScale.s(24)),

                      // Sacred Space Statement
                      _buildSacredSpaceStatement(),

                      SizedBox(height: UiScale.s(32)),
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

  Widget _buildHeader(BuildContext context, MeditationController controller) {
    return Padding(
      padding: EdgeInsets.all(UiScale.s(20)),
      child: Column(
        children: [
          // Back button
          Row(
            children: [
              InkWell(
                onTap: () {
                  // Close any open overlays first
                  Get.closeAllSnackbars();

                  // Check if there's a page to go back to
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    // Fallback: use Get.back with overlay closing
                    Get.back(closeOverlays: true);
                  }
                },
                child: Container(
                  padding: EdgeInsets.all(UiScale.s(8)),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: UiScale.s(20),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: UiScale.s(20)),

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
                    offset: Offset(
                      0,
                      UiScale.s(-20) * (value < 0.5 ? value : 1 - value),
                    ),
                    child: Transform.rotate(
                      angle: 0.1 * (value < 0.5 ? value : 1 - value),
                      child: Icon(
                        Icons.auto_awesome,
                        size: UiScale.s(200),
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
                    child: Text(
                      'Daily Meditation',
                      style: TextStyle(
                        fontSize: UiScale.s(42),
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'serif',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(height: UiScale.s(8)),
                  Text(
                    '& Healing Frequencies',
                    style: TextStyle(
                      fontSize: UiScale.s(22),
                      color: const Color(0xFFD8B4FE),
                      fontWeight: FontWeight.w300,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: UiScale.s(16)),

                  // Divider
                  Container(
                    width: UiScale.s(128),
                    height: UiScale.s(1),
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

                  SizedBox(height: UiScale.s(16)),

                  // Sacred Space Badge (prevents right overflow)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // Make sure badge never exceeds available width
                      final maxBadgeWidth = constraints.maxWidth;

                      return ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxBadgeWidth),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: UiScale.s(18),
                            vertical: UiScale.s(12),
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF8B5CF6).withOpacity(0.2),
                                const Color(0xFFEC4899).withOpacity(0.2),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(UiScale.s(24)),
                            border: Border.all(
                              color: const Color(0xFF8B5CF6).withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                size: UiScale.s(16),
                                color: Colors.purple.shade300,
                              ),
                              SizedBox(width: UiScale.s(8)),

                              // Flexible allows wrapping instead of overflow
                              Flexible(
                                child: Text(
                                  'Sacred Healing Space - Ad-Free Experience',
                                  style: TextStyle(
                                    fontSize: UiScale.s(12),
                                    fontWeight: FontWeight.w500,
                                    color: Colors.purple.shade200,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x991E1B4B), Color(0x99581C87)],
          ),
          borderRadius: BorderRadius.circular(UiScale.s(24)),
          border: Border.all(color: Colors.purple.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withOpacity(0.3),
              blurRadius: UiScale.s(60),
            ),
          ],
        ),
        padding: EdgeInsets.all(UiScale.s(24)),
        child: Column(
          children: [
            // Video iframe or placeholder
            Container(
              height: UiScale.s(400),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(UiScale.s(16)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(UiScale.s(16)),
                child: isPlaceholder
                    ? _buildVideoPlaceholder()
                    : _buildRealVideoPlayer(controller, video),
              ),
            ),

            SizedBox(height: UiScale.s(24)),

            // Video Info
            Text(
              video.title,
              style: TextStyle(
                fontSize: UiScale.s(24),
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFamily: 'serif',
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: UiScale.s(8)),

            Text(
              video.description,
              style: TextStyle(
                fontSize: UiScale.s(16),
                color: const Color(0xFFD8B4FE),
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: UiScale.s(12)),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(16),
                    vertical: UiScale.s(8),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(UiScale.s(24)),
                  ),
                  child: Text(
                    video.duration,
                    style: TextStyle(
                      fontSize: UiScale.s(14),
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFD8B4FE),
                    ),
                  ),
                ),
                if (isPlaceholder) ...[
                  SizedBox(width: UiScale.s(12)),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: UiScale.s(16),
                      vertical: UiScale.s(8),
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(UiScale.s(24)),
                      border: Border.all(color: Colors.orange.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.upcoming,
                          size: UiScale.s(14),
                          color: Colors.orange.shade300,
                        ),
                        SizedBox(width: UiScale.s(6)),
                        Text(
                          'Coming Soon',
                          style: TextStyle(
                            fontSize: UiScale.s(12),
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
              size: UiScale.s(80),
              color: Colors.white.withOpacity(0.5),
            ),
            SizedBox(height: UiScale.s(16)),
            Text(
              'Video Coming Soon',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: UiScale.s(20),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: UiScale.s(40)),
              child: Text(
                'This meditation will be available shortly.\nUpload to Bunny.net to enable playback.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: UiScale.s(14),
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
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: controller.categories.map((category) {
            return Obx(() {
              final isActive = controller.activeCategory.value == category.id;

              return Padding(
                padding: EdgeInsets.only(right: UiScale.s(12)),
                child: GestureDetector(
                  onTap: () => controller.setActiveCategory(category.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: EdgeInsets.symmetric(
                      horizontal: UiScale.s(24),
                      vertical: UiScale.s(12),
                    ),
                    decoration: BoxDecoration(
                      gradient: isActive
                          ? LinearGradient(colors: category.gradientColors)
                          : null,
                      color: isActive ? null : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: category.gradientColors[0].withOpacity(
                                  0.4,
                                ),
                                blurRadius: UiScale.s(20),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          category.icon,
                          size: UiScale.s(20),
                          color: isActive
                              ? Colors.white
                              : const Color(0xFFD8B4FE),
                        ),
                        SizedBox(width: UiScale.s(8)),
                        Text(
                          category.label,
                          style: TextStyle(
                            fontSize: UiScale.s(14),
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
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Column(
        children: videos.map((video) {
          return Padding(
            padding: EdgeInsets.only(bottom: UiScale.s(16)),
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
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          border: Border.all(
            color: isCurrentVideo
                ? Colors.purple.withOpacity(0.5)
                : Colors.purple.withOpacity(0.2),
            width: isCurrentVideo ? UiScale.s(2) : UiScale.s(1),
          ),
        ),
        padding: EdgeInsets.all(UiScale.s(16)),
        child: Row(
          children: [
            // Thumbnail
            Container(
              width: UiScale.s(100),
              height: UiScale.s(100),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                color: Colors.purple.shade900.withOpacity(0.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (!isPlaceholder)
                      _BunnyThumbnail(
                        videoId: video.id,
                        thumbnailUrl: video.getThumbnailUrl(),
                      )
                    else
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
                          size: UiScale.s(40),
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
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
                    Center(
                      child: Container(
                        padding: EdgeInsets.all(UiScale.s(10)),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: UiScale.s(2),
                          ),
                        ),
                        child: Icon(
                          isPlaceholder
                              ? Icons.upcoming_outlined
                              : Icons.play_arrow_rounded,
                          size: UiScale.s(24),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (isCurrentVideo)
                      Positioned(
                        top: UiScale.s(4),
                        right: UiScale.s(4),
                        child: Container(
                          padding: EdgeInsets.all(UiScale.s(4)),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade600,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.purple.withOpacity(0.5),
                                blurRadius: UiScale.s(8),
                                spreadRadius: UiScale.s(2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.graphic_eq,
                            size: UiScale.s(12),
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            SizedBox(width: UiScale.s(16)),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    style: TextStyle(
                      fontSize: UiScale.s(16),
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontFamily: 'serif',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: UiScale.s(6)),
                  Text(
                    video.description,
                    style: TextStyle(
                      fontSize: UiScale.s(13),
                      color: const Color(0xFFD8B4FE),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: UiScale.s(8)),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: UiScale.s(12),
                          vertical: UiScale.s(4),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.purple.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(UiScale.s(12)),
                        ),
                        child: Text(
                          video.duration,
                          style: TextStyle(
                            fontSize: UiScale.s(11),
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFC084FC),
                          ),
                        ),
                      ),
                      if (isPlaceholder) ...[
                        SizedBox(width: UiScale.s(8)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: UiScale.s(12),
                            vertical: UiScale.s(4),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(UiScale.s(12)),
                            border: Border.all(
                              color: Colors.orange.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule,
                                size: UiScale.s(10),
                                color: Colors.orange.shade300,
                              ),
                              SizedBox(width: UiScale.s(4)),
                              Text(
                                'Soon',
                                style: TextStyle(
                                  fontSize: UiScale.s(10),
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
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(32)),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.indigo.shade900.withOpacity(0.5),
              Colors.purple.shade900.withOpacity(0.5),
            ],
          ),
          borderRadius: BorderRadius.circular(UiScale.s(24)),
          border: Border.all(color: Colors.indigo.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(
              Icons.nightlight_round,
              size: UiScale.s(48),
              color: Colors.indigo.shade300,
            ),
            SizedBox(height: UiScale.s(16)),
            Text(
              'Overnight Healing Journeys',
              style: TextStyle(
                fontSize: UiScale.s(24),
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontFamily: 'serif',
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: UiScale.s(12)),
            Text(
              'These extended frequency sessions are designed to accompany your entire sleep cycle, promoting deep cellular repair, dream exploration, and restorative rest. Press play and drift into healing.',
              style: TextStyle(
                fontSize: UiScale.s(16),
                color: Colors.purple.shade200,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: UiScale.s(16)),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.s(16),
                vertical: UiScale.s(8),
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF8B5CF6).withOpacity(0.2),
                    const Color(0xFFEC4899).withOpacity(0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(UiScale.s(24)),
                border: Border.all(
                  color: const Color(0xFF8B5CF6).withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: UiScale.s(14),
                    color: Colors.indigo.shade300,
                  ),
                  SizedBox(width: UiScale.s(8)),
                  Text(
                    'Uninterrupted healing all night long',
                    style: TextStyle(
                      fontSize: UiScale.s(12),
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
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(24)),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.purple.shade900.withOpacity(0.3),
              Colors.pink.shade900.withOpacity(0.3),
            ],
          ),
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          border: Border.all(color: Colors.purple.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              'Sacred Healing Space',
              style: TextStyle(
                fontSize: UiScale.s(18),
                fontWeight: FontWeight.w600,
                color: Colors.purple.shade200,
                fontFamily: 'serif',
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            Text(
              'All meditations within the SOBERSYNQ app are presented in a clean, ad-free environment to honor your recovery journey. We believe healing content should be free from commercial interruption.',
              style: TextStyle(
                fontSize: UiScale.s(13),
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
    final pullZone = MeditationLibrary.bunnyPullZone;
    final videoId = widget.videoId;
    return [
      'https://vz-$pullZone.b-cdn.net/$videoId/thumbnail.jpg',
      'https://vz-$pullZone.b-cdn.net/$videoId/preview.webp',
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
                strokeWidth: UiScale.s(2),
                color: Colors.purple.shade300,
              )
            : CircularProgressIndicator(
                strokeWidth: UiScale.s(2),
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
        size: UiScale.s(40),
        color: Colors.white.withOpacity(0.5),
      ),
    );
  }
}
