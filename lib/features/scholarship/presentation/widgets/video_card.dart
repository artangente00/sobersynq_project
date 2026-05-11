import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../models/scholarship_video.dart';

class VideoCard extends StatelessWidget {
  final ScholarshipVideo video;
  final VoidCallback onTap;

  const VideoCard({super.key, required this.video, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final durationLabel = _formatDuration(video.durationSeconds);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UiScale.s(16)),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(14)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          color: Colors.white.withOpacity(0.06),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Row(
          children: [
            _Thumb(url: video.thumbnailUrl),
            SizedBox(width: UiScale.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title.isEmpty ? 'Scholarship Video' : video.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: UiScale.s(16),
                    ),
                  ),
                  SizedBox(height: UiScale.s(4)),
                  Text(
                    video.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  SizedBox(height: UiScale.s(8)),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: UiScale.s(10),
                          vertical: UiScale.s(6),
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(UiScale.s(999)),
                          color: const Color(0xFF00E5FF).withOpacity(0.12),
                          border: Border.all(
                            color: const Color(0xFF00E5FF).withOpacity(0.22),
                          ),
                        ),
                        child: Text(
                          durationLabel,
                          style: AppTheme.caption.copyWith(
                            fontSize: UiScale.s(12),
                            color: const Color(0xFF00E5FF),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.play_circle_fill,
                        color: Colors.white.withOpacity(0.9),
                        size: UiScale.s(26),
                      ),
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

  String _formatDuration(int seconds) {
    if (seconds <= 0) return 'Video';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }
}

class _Thumb extends StatelessWidget {
  final String? url;

  const _Thumb({required this.url});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(UiScale.s(14));
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        width: UiScale.s(74),
        height: UiScale.s(74),
        color: Colors.white.withOpacity(0.08),
        child: url == null || url!.trim().isEmpty
            ? Icon(
                Icons.ondemand_video,
                color: Colors.white54,
                size: UiScale.s(28),
              )
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Icon(
                  Icons.ondemand_video,
                  color: Colors.white54,
                  size: UiScale.s(28),
                ),
              ),
      ),
    );
  }
}
