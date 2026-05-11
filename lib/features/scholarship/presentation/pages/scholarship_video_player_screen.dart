import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/scholarship_video_controller.dart';

class ScholarshipVideoPlayerScreen extends StatelessWidget {
  const ScholarshipVideoPlayerScreen({super.key});

  Widget _debugUrlPanel(ScholarshipVideoController controller) {
    if (!kDebugMode) return const SizedBox.shrink();
    final raw = controller.rawVideoUrl.value.trim();
    final resolved = controller.playbackUrl.value.trim();
    if (raw.isEmpty && resolved.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(UiScale.s(12)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(14)),
          color: Colors.black.withOpacity(0.20),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DEBUG video URLs',
              style: AppTheme.caption.copyWith(color: Colors.white70),
            ),
            SizedBox(height: UiScale.s(6)),
            if (raw.isNotEmpty)
              Text(
                'raw: $raw',
                style: AppTheme.caption.copyWith(
                  color: Colors.white70,
                  fontSize: UiScale.s(12),
                ),
              ),
            if (resolved.isNotEmpty)
              Text(
                'play: $resolved',
                style: AppTheme.caption.copyWith(
                  color: Colors.white70,
                  fontSize: UiScale.s(12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = (Get.arguments as Map?) ?? const {};
    final videoId = (args['videoId'] ?? '').toString();
    final controller = Get.put(ScholarshipVideoController(videoId: videoId));

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
            );
          }

          if (controller.errorMessage.value.isNotEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.errorMessage.value,
                      style: AppTheme.bodyMedium.copyWith(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: UiScale.s(12)),
                    _debugUrlPanel(controller),
                    SizedBox(height: UiScale.s(14)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: () => Get.back(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.25),
                            ),
                          ),
                          child: const Text('Back'),
                        ),
                        SizedBox(width: UiScale.s(12)),
                        ElevatedButton(
                          onPressed: controller.retry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00E5FF),
                            foregroundColor: Colors.black,
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          final player = controller.player;
          final video = controller.video;
          if (player == null || video == null || !player.value.isInitialized) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Video unavailable.',
                      style: AppTheme.bodyMedium.copyWith(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: UiScale.s(12)),
                    _debugUrlPanel(controller),
                    SizedBox(height: UiScale.s(14)),
                    ElevatedButton(
                      onPressed: controller.retry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E5FF),
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: EdgeInsets.all(UiScale.s(16)),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(UiScale.s(8)),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(UiScale.s(12)),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: UiScale.s(20),
                        ),
                      ),
                    ),
                    SizedBox(width: UiScale.s(12)),
                    Expanded(
                      child: Text(
                        video.title.isEmpty ? 'Scholarship Video' : video.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodyMedium.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: UiScale.s(18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              AspectRatio(
                aspectRatio: (() {
                  final a = player.value.aspectRatio;
                  if (a.isFinite && a > 0.01) return a;
                  return 16 / 9;
                })(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    VideoPlayer(player),
                    InkWell(
                      onTap: controller.togglePlay,
                      child: Container(
                        width: UiScale.s(64),
                        height: UiScale.s(64),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withOpacity(0.35),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.22),
                          ),
                        ),
                        child: Icon(
                          player.value.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                          color: Colors.white,
                          size: UiScale.s(34),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (kDebugMode) ...[
                SizedBox(height: UiScale.s(10)),
                _debugUrlPanel(controller),
              ],
              SizedBox(height: UiScale.s(10)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(UiScale.s(999)),
                  child: LinearProgressIndicator(
                    value: controller.progress.value,
                    minHeight: UiScale.s(8),
                    backgroundColor: Colors.white.withOpacity(0.10),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF00E5FF)),
                  ),
                ),
              ),
              SizedBox(height: UiScale.s(12)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                child: Text(
                  'You must watch the full video to continue.',
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Obx(() {
                  final enabled = controller.canContinue.value;
                  return SizedBox(
                    width: double.infinity,
                    height: UiScale.s(54),
                    child: ElevatedButton(
                      onPressed: !enabled
                          ? null
                          : () async {
                              try {
                                await controller.onContinue();
                              } catch (_) {}

                              final questions =
                                  controller.video?.questions ?? const [];
                              Get.offNamed(
                                AppRoutes.scholarshipVerification,
                                arguments: <String, dynamic>{
                                  'sessionId': controller.sessionId,
                                  'questions': questions,
                                },
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E5FF),
                        disabledBackgroundColor: const Color(
                          0xFF00E5FF,
                        ).withOpacity(0.25),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(UiScale.s(14)),
                        ),
                      ),
                      child: Text(
                        enabled ? 'Continue to Verification' : 'Watching…',
                        style: AppTheme.bodyMedium.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        }),
      ),
    );
  }
}
