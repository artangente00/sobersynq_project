import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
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
      backgroundColor: const Color(0xFF070B1A),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/Meditation_background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: const Color(0xFF050814).withOpacity(0.45)),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context, controller),
                Expanded(
                  child: SingleChildScrollView(
                    controller: controller.scrollController,
                    padding: EdgeInsets.only(bottom: UiScale.s(20)),
                    child: Column(
                      children: [
                        _buildCategoryTabs(controller),
                        SizedBox(height: UiScale.s(18)),
                        Obx(() => _buildVideoGrid(context, controller)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, MeditationController controller) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        UiScale.s(24),
        UiScale.s(14),
        UiScale.s(24),
        UiScale.s(12),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.s(12),
                vertical: UiScale.s(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: UiScale.s(6)),
                  Text(
                    'SOBERSYNQ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      letterSpacing: UiScale.s(3),
                      fontSize: UiScale.s(11),
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  SizedBox(height: UiScale.s(6)),
                  Text(
                    'Daily Meditations',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(28),
                      height: 1.05,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'serif',
                    ),
                  ),
                  SizedBox(height: UiScale.s(6)),
                  Text(
                    'Explore transformative sessions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: UiScale.s(11.5),
                      letterSpacing: UiScale.s(0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: InkWell(
              onTap: () {
                Get.closeAllSnackbars();
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Get.back(closeOverlays: true);
                }
              },
              child: Container(
                width: UiScale.s(36),
                height: UiScale.s(36),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(UiScale.s(10)),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: UiScale.s(18),
                ),
              ),
            ),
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
    final isMux = video.isMux;
    final muxId = video.muxPlaybackId;
    return InAppWebView(
      key: ValueKey(video.id),
      initialUrlRequest: isMux
          ? null
          : URLRequest(url: WebUri(controller.getBunnyEmbedUrl(video.id))),
      initialUserScripts: isMux
          ? UnmodifiableListView<UserScript>([])
          : UnmodifiableListView<UserScript>([
              UserScript(
                source: MeditationController.bunnyEmbedHideNativeControlsJs,
                injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
              ),
            ]),
      onWebViewCreated: (webCtrl) {
        controller.webViewController = webCtrl;
        if (isMux && muxId != null) {
          webCtrl.loadData(
            data: MeditationController.getMuxPlayerHtml(muxId),
            baseUrl: WebUri('https://stream.mux.com'),
          );
        }
      },
      onLoadStop: (webCtrl, _) {
        if (!isMux) MeditationController.hideBunnyNativePlayerChrome(webCtrl);
      },
      initialSettings: InAppWebViewSettings(
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
      ),
    );
  }

  Widget _buildCategoryTabs(MeditationController controller) {
    const tabItems = <Map<String, String>>[
      {'id': 'guided', 'label': 'Guided'},
      {'id': 'music', 'label': 'Healing Frequencies'},
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Obx(() {
        final activeId = controller.activeCategory.value;
        return Container(
          padding: EdgeInsets.all(UiScale.s(3)),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A56).withOpacity(0.42),
            borderRadius: BorderRadius.circular(UiScale.s(28)),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: tabItems.map((tab) {
              final isActive = activeId == tab['id'];
              return Expanded(
                child: GestureDetector(
                  onTap: () => controller.setActiveCategory(tab['id']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: EdgeInsets.symmetric(vertical: UiScale.s(8)),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(UiScale.s(24)),
                      gradient: isActive
                          ? const LinearGradient(
                              colors: [Color(0xFFB78CFF), Color(0xFF6B4D9F)],
                            )
                          : null,
                      color: isActive ? null : Colors.white.withOpacity(0.03),
                    ),
                    child: Text(
                      tab['label']!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(isActive ? 0.98 : 0.8),
                        fontSize: UiScale.s(12.5),
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }),
    );
  }

  Widget _buildVideoGrid(
    BuildContext context,
    MeditationController controller,
  ) {
    final videos = controller.currentVideos;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Column(
        children: videos.map((video) {
          return Padding(
            padding: EdgeInsets.only(bottom: UiScale.s(16)),
            child: _buildVideoCard(context, video, controller),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVideoCard(
    BuildContext context,
    MeditationVideo video,
    MeditationController controller,
  ) {
    final isPlaceholder = _isPlaceholderVideo(video.id);
    final isCurrentVideo = controller.currentVideo.value?.id == video.id;

    return GestureDetector(
      onTap: () {
        controller.playVideo(video);
        final videos = controller.currentVideos;
        final startIndex = videos.indexWhere((v) => v.id == video.id);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _MeditationPreviewPage(
              controller: controller,
              videos: videos,
              initialIndex: startIndex >= 0 ? startIndex : 0,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(20)),
          border: Border.all(
            color: isCurrentVideo
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.02),
            width: UiScale.s(1),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(UiScale.s(20)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: const [Colors.transparent, Colors.transparent],
                ),
                borderRadius: BorderRadius.circular(UiScale.s(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: UiScale.s(30),
                    offset: Offset(0, UiScale.s(8)),
                    spreadRadius: 0,
                  ),
                ],
              ),
              padding: EdgeInsets.all(UiScale.s(14)),
              child: Row(
                children: [
                  // Card Image - 80x80
                  Container(
                    width: UiScale.s(100),
                    height: UiScale.s(82),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(UiScale.s(16)),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFcfa3ff), Color(0xFF6a4cff)],
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(UiScale.s(16)),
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
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFcfa3ff),
                                    Color(0xFF6a4cff),
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.upcoming_outlined,
                                size: UiScale.s(32),
                                color: Colors.white.withOpacity(0.5),
                              ),
                            ),
                          // Play Button
                          Center(
                            child: Container(
                              width: UiScale.s(36),
                              height: UiScale.s(36),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withOpacity(0.5),
                              ),
                              child: Icon(
                                isPlaceholder
                                    ? Icons.upcoming_outlined
                                    : Icons.play_arrow,
                                color: Colors.white,
                                size: UiScale.s(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(width: UiScale.s(16)),

                  // Card Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          video.title,
                          style: TextStyle(
                            fontSize: UiScale.s(16),
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFF2EAF3),
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: UiScale.s(4)),
                        Text(
                          video.description,
                          style: TextStyle(
                            fontSize: UiScale.s(10.5),
                            color: const Color(0xFFC8B8C6),
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: UiScale.s(8)),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: UiScale.s(12),
                              vertical: UiScale.s(6),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(
                                UiScale.s(999),
                              ),
                            ),
                            child: Text(
                              video.duration,
                              style: TextStyle(
                                fontSize: UiScale.s(12),
                                color: const Color(0xFFEADFF0),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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

/// EQ-style bars driven by layered sine motion while audio plays. True FFT from
/// the embedded WebView would require a JS bridge; this gives responsive motion.
class _AnimatedFrequencyVisualizer extends StatefulWidget {
  final bool isPlaying;
  final int barCount;

  const _AnimatedFrequencyVisualizer({
    required this.isPlaying,
    this.barCount = 42,
  });

  @override
  State<_AnimatedFrequencyVisualizer> createState() =>
      _AnimatedFrequencyVisualizerState();
}

class _AnimatedFrequencyVisualizerState
    extends State<_AnimatedFrequencyVisualizer>
    with SingleTickerProviderStateMixin {
  /// Slower loop + smooth follow reads more like real level meters than a buzzer.
  static const Duration _loopDuration = Duration(milliseconds: 3800);

  late final AnimationController _controller;
  late List<double> _heights;

  @override
  void initState() {
    super.initState();
    _heights = _idleHeights();
    _controller = AnimationController(vsync: this, duration: _loopDuration)
      ..addListener(_onTick);
    if (widget.isPlaying) _controller.repeat();
  }

  List<double> _idleHeights() {
    return List<double>.generate(widget.barCount, (i) => i.isEven ? 7.5 : 12.5);
  }

  void _onTick() {
    if (!widget.isPlaying || !mounted) return;
    final t = _controller.value * math.pi * 2 * 2.2;
    _advanceHeights(t);
    setState(() {});
  }

  /// Smooth energy across index (correlated neighbors) + bell weighting like mid-band emphasis.
  double _targetEnergy(int i, double t, int n) {
    if (n <= 1) return 14.0;
    final x = i / (n - 1);
    final bell = math.sin(x * math.pi);
    final bell2 = bell * bell;

    final slow = math.sin(t * 0.55 + x * math.pi * 1.6);
    final mid = math.sin(t * 1.05 + x * math.pi * 3.4);
    final rip = math.sin(t * 1.65 - x * math.pi * 2.9) * 0.55;
    final fine = math.sin(t * 2.8 + x * math.pi * 7.2) * 0.28;

    final body = 0.52 + 0.22 * slow + 0.18 * mid * mid + rip + fine;
    final pump = 0.56 + 0.44 * math.sin(t * 0.72 + 0.3 * math.sin(t * 0.31));

    var e = body * pump;
    e *= 0.12 + 0.88 * bell2;
    e = e.clamp(0.08, 1.0);
    return 4.5 + e * 24.5;
  }

  void _advanceHeights(double t) {
    final n = widget.barCount;
    if (_heights.length != n) _heights = _idleHeights();

    final raw = List<double>.generate(n, (i) => _targetEnergy(i, t, n));

    // Spatial blur so adjacent bars move together (natural spectrum continuity).
    final sm = n == 1 ? List<double>.from(raw) : List<double>.filled(n, 0);
    if (n > 1) {
      for (var i = 0; i < n; i++) {
        if (i == 0) {
          sm[i] = raw[0] * 0.62 + raw[1] * 0.38;
        } else if (i == n - 1) {
          sm[i] = raw[n - 2] * 0.38 + raw[n - 1] * 0.62;
        } else {
          sm[i] = raw[i - 1] * 0.2 + raw[i] * 0.6 + raw[i + 1] * 0.2;
        }
      }
    }

    // Asymmetric smoothing: quick rise, softer decay (VU / energy-like).
    for (var i = 0; i < n; i++) {
      final tgt = sm[i];
      final cur = _heights[i];
      final up = tgt > cur;
      final alpha = up ? 0.34 : 0.14;
      _heights[i] = cur + (tgt - cur) * alpha;
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedFrequencyVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.barCount != oldWidget.barCount) {
      _heights = _idleHeights();
    }
    if (widget.isPlaying == oldWidget.isPlaying) return;
    if (widget.isPlaying) {
      _controller
        ..reset()
        ..repeat();
    } else {
      _controller.stop();
      _heights = _idleHeights();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.barCount;
    final playing = widget.isPlaying;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: List.generate(n, (i) {
        final h = playing ? _heights[i] : (i.isEven ? 7.5 : 12.5);
        return Expanded(
          child: Align(
            alignment: Alignment.center,
            child: Container(
              width: UiScale.s(1.85),
              height: UiScale.s(h.clamp(4.0, 30.0)),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    const Color(0xFFCB98CE).withOpacity(playing ? 0.35 : 0.22),
                    const Color(0xFFE8D4F2).withOpacity(playing ? 0.75 : 0.38),
                  ],
                ),
                borderRadius: BorderRadius.circular(UiScale.s(1.2)),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _MeditationPreviewPage extends StatefulWidget {
  final MeditationController controller;
  final List<MeditationVideo> videos;
  final int initialIndex;

  const _MeditationPreviewPage({
    required this.controller,
    required this.videos,
    required this.initialIndex,
  });

  @override
  State<_MeditationPreviewPage> createState() => _MeditationPreviewPageState();
}

class _MeditationPreviewPageState extends State<_MeditationPreviewPage> {
  static const String _playerBridgeJs = r'''
(function () {
  if (window.__soberPlayerBridgeReady) return;
  window.__soberPlayerBridgeReady = true;

  window.__soberVideo = null;

  // Capture the real video element from events – composedPath() pierces shadow DOM
  function captureVideoFromEvent(e) {
    if (window.__soberVideo && window.__soberVideo.isConnected) return;
    var path = e.composedPath ? e.composedPath() : [];
    for (var i = 0; i < path.length; i++) {
      if (path[i] && path[i].tagName === 'VIDEO') {
        window.__soberVideo = path[i];
        return;
      }
    }
    if (e.target && e.target.tagName === 'VIDEO') window.__soberVideo = e.target;
  }
  ['play','playing','timeupdate','canplay','pause'].forEach(function(t) {
    document.addEventListener(t, captureVideoFromEvent, true);
  });

  function findVideo() {
    // Use cached reference if still attached to DOM
    if (window.__soberVideo && window.__soberVideo.isConnected) return window.__soberVideo;
    // Standard querySelector
    var v = document.querySelector('video');
    if (v) return (window.__soberVideo = v);
    // Same-origin iframes
    var frames = document.querySelectorAll('iframe');
    for (var i = 0; i < frames.length; i++) {
      try {
        var d = frames[i].contentDocument;
        if (d) { v = d.querySelector('video'); if (v) return (window.__soberVideo = v); }
      } catch (err) {}
    }
    // Deep shadow DOM traversal
    function deepSearch(root) {
      if (!root) return null;
      try {
        var found = root.querySelector('video');
        if (found) return found;
        var all = root.querySelectorAll('*');
        for (var j = 0; j < all.length; j++) {
          if (all[j].shadowRoot) {
            found = deepSearch(all[j].shadowRoot);
            if (found) return found;
          }
        }
      } catch (err) {}
      return null;
    }
    v = deepSearch(document.documentElement);
    if (v) window.__soberVideo = v;
    return v;
  }

  // Eagerly scan on bridge init (video may already be in DOM)
  findVideo();

  window.__soberPlayerControl = {
    play: function () {
      var v = findVideo();
      if (!v) return false;
      var p = v.play();
      if (p && p.catch) { p.catch(function () {}); }
      return true;
    },
    pause: function () {
      var v = findVideo();
      if (!v) return false;
      v.pause();
      return true;
    },
    seekTo: function (progress) {
      var v = findVideo();
      if (!v || !isFinite(v.duration) || v.duration <= 0) return false;
      var p = Math.max(0, Math.min(1, Number(progress) || 0));
      v.currentTime = v.duration * p;
      return true;
    },
    snapshot: function () {
      var v = findVideo();
      if (!v) return { available: false };
      return {
        available: true,
        currentTime: Number(v.currentTime) || 0,
        duration: Number(v.duration) || 0,
        paused: !!v.paused
      };
    }
  };
})();
''';

  late int _currentIndex;
  double _progress = 0;
  bool _isPlaying = false;
  bool _hasStarted = false;
  double? _actualDurationSeconds;
  bool _isScrubbing = false;
  double _scrubProgress = 0.0;
  Timer? _progressTimer;
  InAppWebViewController? _previewWebViewController;

  MeditationVideo get _video => widget.videos[_currentIndex];

  bool get _isPlaceholder => _video.id.startsWith('BUNNY_VIDEO_GUID');

  int get _totalDurationSeconds {
    final input = _video.duration.toLowerCase().trim();
    final match = RegExp(
      r'(\d+)\s*(min|mins|hr|hrs|h|sec|s)',
    ).firstMatch(input);
    if (match == null) return 60;
    final value = int.tryParse(match.group(1) ?? '1') ?? 1;
    final unit = match.group(2) ?? 'min';
    if (unit.startsWith('h')) return value * 3600;
    if (unit.startsWith('s')) return value;
    return value * 60;
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.videos.length - 1);
    widget.controller.playVideo(_video);
    _startProgressSync();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  void _startProgressSync() {
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 450), (_) {
      _refreshPlaybackFromWeb();
    });
  }

  Future<void> _refreshPlaybackFromWeb() async {
    if (_isPlaceholder || _previewWebViewController == null || !mounted) return;
    if (_isScrubbing) return;
    try {
      final raw = await _previewWebViewController!.evaluateJavascript(
        source: '''
          $_playerBridgeJs
          window.__soberPlayerControl.snapshot();
        ''',
      );
      Map<dynamic, dynamic>? snapshot;
      if (raw is Map) {
        snapshot = raw;
      } else if (raw is String && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) snapshot = decoded;
      }
      if (snapshot == null) return;
      final available = snapshot['available'] == true;
      if (!available) return;
      final currentTime = (snapshot['currentTime'] as num?)?.toDouble() ?? 0.0;
      final duration = (snapshot['duration'] as num?)?.toDouble() ?? 0.0;
      final paused = snapshot['paused'] == true;
      if (duration <= 0) return;

      if (!mounted) return;
      setState(() {
        _actualDurationSeconds = duration;
        _progress = (currentTime / duration).clamp(0.0, 1.0);
        _isPlaying = !paused;
      });
    } catch (_) {}
  }

  Future<void> _setPlaybackState(bool play) async {
    if (_isPlaceholder) return;
    setState(() {
      if (play) _hasStarted = true;
      _isPlaying = play;
    });
    final webCtrl = _previewWebViewController;
    if (webCtrl == null) return;
    try {
      await webCtrl.evaluateJavascript(
        source: '''
          $_playerBridgeJs
          window.__soberPlayerControl.${play ? 'play' : 'pause'}();
        ''',
      );
    } catch (_) {}
  }

  Future<void> _seekToProgress(double value) async {
    final normalized = value.clamp(0.0, 1.0);
    setState(() => _progress = normalized);
    if (_isPlaceholder) return;
    final webCtrl = _previewWebViewController;
    if (webCtrl == null) return;
    try {
      await webCtrl.evaluateJavascript(
        source: '''
          $_playerBridgeJs
          window.__soberPlayerControl.seekTo($normalized);
        ''',
      );
    } catch (_) {}
  }

  void _onSeekStart(double value) {
    setState(() {
      _isScrubbing = true;
      _scrubProgress = value.clamp(0.0, 1.0);
    });
  }

  void _onSeekChanged(double value) {
    setState(() {
      _scrubProgress = value.clamp(0.0, 1.0);
    });
  }

  Future<void> _onSeekEnd(double value) async {
    final normalized = value.clamp(0.0, 1.0);
    setState(() {
      _isScrubbing = false;
      _progress = normalized;
      _scrubProgress = normalized;
    });
    await _seekToProgress(normalized);
  }

  void _togglePlayPause() {
    _setPlaybackState(!_isPlaying);
  }

  void _changeTrack(int delta) {
    if (widget.videos.isEmpty) return;
    _progressTimer?.cancel();
    setState(() {
      _currentIndex = (_currentIndex + delta).clamp(
        0,
        widget.videos.length - 1,
      );
      _progress = 0;
      _isPlaying = false;
      _hasStarted = false;
      _actualDurationSeconds = null;
      _previewWebViewController = null;
    });
    widget.controller.playVideo(_video);
    _startProgressSync();
  }

  String _fmt(int seconds) {
    final m = (seconds ~/ 60).toString();
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds =
        (_actualDurationSeconds?.round() ?? _totalDurationSeconds).clamp(1, 1 << 30);
    final displayProgress = _isScrubbing ? _scrubProgress : _progress;
    final elapsed = (displayProgress * totalSeconds).round();
    final remaining = (totalSeconds - elapsed).clamp(0, totalSeconds);

    return Scaffold(
      backgroundColor: const Color(0xFF070B1A),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/Meditation_background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: const Color(0xFF050814).withOpacity(0.38)),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
              child: Column(
                children: [
                  SizedBox(height: UiScale.s(8)),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: UiScale.s(26),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.nightlight_round,
                        color: Colors.white.withOpacity(0.9),
                        size: UiScale.s(28),
                      ),
                    ],
                  ),
                  SizedBox(height: UiScale.s(24)),
                  Text(
                    _video.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(28),
                      fontWeight: FontWeight.w500,
                      fontFamily: 'serif',
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: UiScale.s(10)),
                  Text(
                    _video.description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFFCBB8CB),
                      fontSize: UiScale.s(14),
                      height: 1.25,
                    ),
                  ),
                  SizedBox(height: UiScale.s(22)),
                  RepaintBoundary(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(UiScale.s(20)),
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        height: UiScale.s(230),
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          clipBehavior: Clip.hardEdge,
                          children: [
                            if (!_isPlaceholder && _hasStarted)
                              Positioned.fill(
                                child: Builder(builder: (context) {
                                  final isMux = _video.isMux;
                                  final muxId = _video.muxPlaybackId;
                                  return InAppWebView(
                                    key: ValueKey(_video.id),
                                    initialData: isMux && muxId != null
                                        ? InAppWebViewInitialData(
                                            data: MeditationController
                                                .getMuxPlayerHtml(muxId),
                                            baseUrl: WebUri(
                                              'https://stream.mux.com',
                                            ),
                                            mimeType: 'text/html',
                                            encoding: 'utf-8',
                                          )
                                        : null,
                                    initialUrlRequest: isMux
                                        ? null
                                        : URLRequest(
                                            url: WebUri(
                                              widget.controller.getBunnyEmbedUrl(
                                                _video.id,
                                              ),
                                            ),
                                          ),
                                    initialUserScripts: isMux
                                        ? UnmodifiableListView<UserScript>([])
                                        : UnmodifiableListView<UserScript>([
                                            UserScript(
                                              source: MeditationController
                                                  .bunnyEmbedHideNativeControlsJs,
                                              injectionTime: UserScriptInjectionTime
                                                  .AT_DOCUMENT_END,
                                            ),
                                          ]),
                                    onWebViewCreated: (ctrl) {
                                      _previewWebViewController = ctrl;
                                    },
                                    onLoadStop: (webCtrl, _) {
                                      if (!isMux) {
                                        MeditationController.hideBunnyNativePlayerChrome(
                                          webCtrl,
                                        );
                                        webCtrl.evaluateJavascript(
                                          source: _playerBridgeJs,
                                        );
                                      } else {
                                        webCtrl.evaluateJavascript(
                                          source: '$_playerBridgeJs\n'
                                              'if(window.__soberPlayerControl){'
                                              'window.__soberPlayerControl.play();}',
                                        );
                                      }
                                    },
                                    initialSettings: InAppWebViewSettings(
                                      mediaPlaybackRequiresUserGesture: false,
                                      allowsInlineMediaPlayback: true,
                                    ),
                                  );
                                }),
                              ),
                            if (_isPlaceholder || !_hasStarted)
                              _BunnyThumbnail(
                                videoId: _video.id,
                                thumbnailUrl: _video.getThumbnailUrl(),
                              ),
                            Center(
                              child: GestureDetector(
                                onTap: _togglePlayPause,
                                child: Container(
                                  width: UiScale.s(110),
                                  height: UiScale.s(110),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withOpacity(0.38),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.25),
                                      width: UiScale.s(2),
                                    ),
                                  ),
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: UiScale.s(62),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: UiScale.s(20)),
                  RepaintBoundary(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        UiScale.s(14),
                        UiScale.s(16),
                        UiScale.s(14),
                        UiScale.s(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: UiScale.s(32),
                            child: _AnimatedFrequencyVisualizer(
                              isPlaying: _isPlaying && !_isPlaceholder,
                              barCount: 42,
                            ),
                          ),
                          SizedBox(height: UiScale.s(18)),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: UiScale.s(4),
                              thumbShape: RoundSliderThumbShape(
                                enabledThumbRadius: UiScale.s(8),
                              ),
                            ),
                            child: Slider(
                              value: displayProgress.clamp(0.0, 1.0),
                              min: 0,
                              max: 1,
                              onChangeStart: _onSeekStart,
                              onChanged: _onSeekChanged,
                              onChangeEnd: _onSeekEnd,
                              activeColor: const Color(0xFFF5B0D9),
                              inactiveColor: Colors.white.withOpacity(0.22),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: UiScale.s(2),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  _fmt(elapsed),
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: UiScale.s(16),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '-${_fmt(remaining)}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: UiScale.s(16),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: UiScale.s(18)),
                          Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: _controlPill(
                                    icon: Icons.fast_rewind_rounded,
                                    onTap: _currentIndex > 0
                                        ? () => _changeTrack(-1)
                                        : null,
                                  ),
                                ),
                              ),
                              SizedBox(width: UiScale.s(12)),
                              GestureDetector(
                                onTap: _togglePlayPause,
                                child: Container(
                                  width: UiScale.s(96),
                                  height: UiScale.s(96),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withOpacity(0.12),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.28),
                                      width: UiScale.s(1.4),
                                    ),
                                  ),
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: UiScale.s(54),
                                  ),
                                ),
                              ),
                              SizedBox(width: UiScale.s(12)),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _controlPill(
                                    icon: Icons.fast_forward_rounded,
                                    onTap:
                                        _currentIndex < widget.videos.length - 1
                                        ? () => _changeTrack(1)
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _controlPill({required IconData icon, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: UiScale.s(72),
        height: UiScale.s(54),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(30)),
          color: Colors.white.withOpacity(onTap == null ? 0.06 : 0.12),
          border: Border.all(
            color: Colors.white.withOpacity(onTap == null ? 0.08 : 0.2),
            width: UiScale.s(1),
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white.withOpacity(onTap == null ? 0.45 : 0.95),
          size: UiScale.s(30),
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
    final bunnyThumbnail =
        'https://vz-$pullZone.b-cdn.net/$videoId/thumbnail.jpg';
    final bunnyPreview =
        'https://vz-$pullZone.b-cdn.net/$videoId/preview.webp';
    // If an explicit thumbnailUrl was provided and differs from the default
    // Bunny URL (e.g. a Mux image.mux.com URL), try it first.
    if (widget.thumbnailUrl.isNotEmpty &&
        widget.thumbnailUrl != bunnyThumbnail) {
      return [widget.thumbnailUrl, bunnyThumbnail, bunnyPreview];
    }
    return [bunnyThumbnail, bunnyPreview];
  }

  @override
  void didUpdateWidget(_BunnyThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId) {
      _currentUrlIndex = 0;
      _allUrlsFailed = false;
    }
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
