import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../controllers/milestone_vault_controller.dart';

class MilestoneEntryCard extends StatelessWidget {
  const MilestoneEntryCard({
    super.key,
    required this.entry,
    required this.onShare,
  });

  final MilestoneVaultEntry entry;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final statusNote = _buildStatusNote();

    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.4),
          width: 1.2,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
          Text(
            entry.content.isEmpty
                ? 'Media entry'
                : entry.content.trim(),
            style: AppTheme.bodyLarge.copyWith(
              color: Colors.white,
              height: 1.4,
            ),
          ),
          if (entry.media.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildMediaPreview(),
          ],
          if (entry.supportiveAffirmation.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildAffirmation(),
          ],
          if (entry.suggestedMicroStep.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildMicroStep(),
          ],
          if (entry.celebrations.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildListSection(
              title: 'Celebrations',
              items: entry.celebrations,
              color: const Color(0xFF4CAF50),
              icon: Icons.celebration,
            ),
          ],
          if (entry.growthEdges.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildListSection(
              title: 'Growth Edges',
              items: entry.growthEdges,
              color: const Color(0xFFFFB74D),
              icon: Icons.trending_up,
            ),
          ],
          if (entry.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: entry.tags
                  .map(
                    (tag) => Chip(
                      label: Text('#$tag'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Colors.white.withOpacity(0.08),
                      labelStyle: AppTheme.caption.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (statusNote != null) ...[
            const SizedBox(height: 12),
            statusNote,
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final theme = entry.primaryTheme.isEmpty
        ? (entry.celebrations.isNotEmpty ? 'Celebration' : 'Reflection')
        : entry.primaryTheme;

    final status = entry.aiStatus;
    final statusColor = switch (status) {
      'complete' => const Color(0xFF4CAF50),
      'processing' => const Color(0xFFFFC107),
      'error' => const Color(0xFFFF5722),
      'skipped' => const Color(0xFF9E9E9E),
      _ => Colors.white70,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                theme,
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.emotionalTone.isEmpty
                    ? 'Emotionally grounded'
                    : entry.emotionalTone,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 8),
              _buildMetaChips(),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor.withOpacity(0.6)),
              ),
              child: Text(
                _formatStatus(status),
                style: AppTheme.caption.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            const SizedBox(height: 8),
            IconButton(
              icon: const Icon(Icons.ios_share, color: Colors.white70, size: 20),
              tooltip: 'Share this milestone',
              onPressed: onShare,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetaChips() {
    final chips = <Widget>[
      _MetaBadge(
        icon: Icons.schedule,
        label: _formatTime(entry.capturedAt),
      ),
      _MetaBadge(
        icon:
            entry.visibility == 'public' ? Icons.public : Icons.lock_outline,
        label: entry.visibility == 'public' ? 'Public' : 'Private',
      ),
    ];

    final sourceLabel = _labelForSource(entry.sourceType);
    if (sourceLabel != null) {
      chips.add(
        _MetaBadge(
          icon: Icons.auto_stories_outlined,
          label: sourceLabel,
        ),
      );
    }

    if (entry.tags.isNotEmpty) {
      chips.add(
        _MetaBadge(
          icon: Icons.local_offer_outlined,
          label: entry.tags.first,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: chips,
    );
  }

  Widget _buildMediaPreview() {
    if (entry.media.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: entry.media.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final media = entry.media[index];
          final isVideo = media.type == 'video';
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 120,
                  height: 96,
                  color: Colors.white.withOpacity(0.05),
                  child: media.url.isEmpty
                      ? const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white24,
                        )
                      : Image.network(
                          media.thumbnailUrl ?? media.url,
                          width: 120,
                          height: 96,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white24,
                          ),
                        ),
                ),
                if (isVideo)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.45),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(6),
                    child: const Icon(
                      Icons.play_arrow,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget? _buildStatusNote() {
    if (entry.aiStatus == 'error' && entry.aiStatusDetail != null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.red.withOpacity(0.15),
          border: Border.all(
            color: Colors.red.withOpacity(0.35),
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Text(
          entry.aiStatusDetail!,
          style: AppTheme.caption.copyWith(color: Colors.red[200]),
        ),
      );
    }

    if (entry.aiStatus == 'processing') {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFFFFC107).withOpacity(0.1),
          border: Border.all(
            color: const Color(0xFFFFC107).withOpacity(0.35),
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Text(
          'Growth insights are being generated...',
          style: AppTheme.caption.copyWith(
            color: const Color(0xFFFFC107),
          ),
        ),
      );
    }

    return null;
  }

  String? _labelForSource(String source) {
    switch (source) {
      case 'gratitude_post':
        return 'Gratitude';
      case 'journal_entry':
        return 'Journal';
      case 'photo':
        return 'Photo';
      case 'video':
        return 'Video';
      default:
        if (source.isEmpty) return null;
        return source.replaceAll('_', ' ');
    }
  }

  String _formatTime(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final suffix = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  Widget _buildAffirmation() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF8B5CF6).withOpacity(0.18),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.45),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.favorite, color: Color(0xFFCE93D8)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Affirmation',
                  style: AppTheme.caption.copyWith(
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  entry.supportiveAffirmation,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMicroStep() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF26C6DA).withOpacity(0.18),
        border: Border.all(
          color: const Color(0xFF26C6DA).withOpacity(0.45),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.bolt, color: Color(0xFF4DD0E1)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next Micro-Step',
                  style: AppTheme.caption.copyWith(
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  entry.suggestedMicroStep,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListSection({
    required String title,
    required List<String> items,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withOpacity(0.14),
        border: Border.all(
          color: color.withOpacity(0.36),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.caption.copyWith(
                    color: Colors.white.withOpacity(0.82),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: items
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '- $item',
                            style: AppTheme.bodyMedium.copyWith(
                              color: Colors.white,
                              height: 1.3,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'complete':
        return 'Insights Ready';
      case 'processing':
        return 'Processing';
      case 'error':
        return 'Needs Attention';
      case 'skipped':
        return 'Insights Skipped';
      default:
        return 'Pending';
    }
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.caption.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
