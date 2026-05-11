import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/milestone_vault_controller.dart';
import '../widgets/milestone_entry_card.dart';

class MilestoneVaultPage extends StatelessWidget {
  const MilestoneVaultPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MilestoneVaultController());

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Milestone Vault',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share, color: Colors.white70),
            tooltip: 'Share Progress',
            onPressed: controller.shareCurrentProgress,
          ),
        ],
      ),
      body: CustomBackground(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                child: Obx(
                  () {
                    if (controller.isLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
                        ),
                      );
                    }

                    final sections = controller.timelineSections;
                    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

                    return AnimatedPadding(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      padding: EdgeInsets.only(bottom: bottomInset),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.only(bottom: UiScale.s(32)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _VaultSummary(controller: controller),
                            SizedBox(height: UiScale.s(20)),
                            _VaultFilters(controller: controller),
                            SizedBox(height: UiScale.s(16)),
                            if (sections.isEmpty)
                              _EmptyVaultState(onClear: controller.clearFilters)
                            else
                              ...List.generate(sections.length, (index) {
                                final section = sections[index];
                                final isLast = index == sections.length - 1;
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: isLast ? 0 : UiScale.s(24),
                                  ),
                                  child: _TimelineSectionView(
                                    section: section,
                                    onShareEntry: controller.shareEntry,
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VaultSummary extends StatelessWidget {
  const _VaultSummary({required this.controller});

  final MilestoneVaultController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.5),
        ),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1E1A33).withOpacity(0.9),
            const Color(0xFF0F0C1C).withOpacity(0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Obx(
        () {
          final totalEntries = controller.entries.length;
          final filteredCount = controller.filteredEntries.length;
          final topTheme = controller.themeCounts.entries.isEmpty
              ? 'Discovering'
              : controller.themeCounts.entries
                  .reduce((a, b) => a.value >= b.value ? a : b)
                  .key;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Growth Journey',
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontSize: 22,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Chronological timeline of your gratitude, journal reflections, photos, and videos.',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withOpacity(0.75),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _InsightChip(
                    label: 'Archived',
                    value: '$filteredCount',
                    subtitle: filteredCount == totalEntries
                        ? 'Out of $totalEntries total entries'
                        : 'Filtered from $totalEntries entries',
                    color: const Color(0xFF8B5CF6),
                  ),
                  const SizedBox(width: 12),
                  _InsightChip(
                    label: 'Top Theme',
                    value: topTheme,
                    subtitle: 'AI insights spotlight',
                    color: const Color(0xFF26C6DA),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VaultFilters extends StatelessWidget {
  const _VaultFilters({required this.controller});

  final MilestoneVaultController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter & Search',
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          onChanged: controller.setSearchQuery,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withOpacity(0.08),
            hintText: 'Search by keyword, theme, or insight...',
            hintStyle: AppTheme.bodyMedium.copyWith(
              color: Colors.white54,
            ),
            prefixIcon: const Icon(Icons.search, color: Colors.white54),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Obx(
          () {
            final types = controller.availableTypes;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: types
                    .map(
                      (type) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            type == 'all'
                                ? 'All Entries'
                                : _labelForType(type),
                            style: AppTheme.caption.copyWith(
                              color: controller.selectedType.value == type
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                          ),
                          selected: controller.selectedType.value == type,
                          selectedColor: const Color(0xFF8B5CF6),
                          backgroundColor: Colors.white.withOpacity(0.08),
                          pressElevation: 0,
                          labelPadding:
                              const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: controller.selectedType.value == type
                                  ? const Color(0xFF8B5CF6)
                                  : Colors.white24,
                            ),
                          ),
                          onSelected: (_) => controller.setSelectedType(type),
                        ),
                      ),
                    )
                    .toList(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Obx(
          () {
            final range = controller.selectedDateRange.value;
            return Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: Text(
                    range == null
                        ? 'Any time'
                        : '${_formatVaultDate(range.start)} → ${_formatVaultDate(range.end)}',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  avatar: const Icon(Icons.calendar_today, size: 18, color: Colors.white70),
                  backgroundColor: Colors.white.withOpacity(0.08),
                  onPressed: () async {
                    final now = DateTime.now();
                    final earliest =
                        controller.entries.isEmpty ? now.subtract(const Duration(days: 30)) : controller.entries.last.capturedAt;
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(earliest.year - 1),
                      lastDate: DateTime(now.year + 1),
                      initialDateRange: range ??
                          DateTimeRange(
                            start: now.subtract(const Duration(days: 30)),
                            end: now,
                          ),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: Color(0xFF8B5CF6),
                              surface: Color(0xFF12102A),
                              onSurface: Colors.white,
                              secondary: Color(0xFF8B5CF6),
                            ),
                          ),
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                    );
                    controller.setDateRange(picked);
                  },
                ),
                if (range != null || controller.selectedType.value != 'all')
                  ActionChip(
                    label: Text(
                      'Reset Filters',
                      style: AppTheme.bodyMedium.copyWith(color: Colors.white),
                    ),
                    avatar: const Icon(Icons.refresh, size: 18, color: Colors.white70),
                    backgroundColor: Colors.white.withOpacity(0.08),
                    onPressed: controller.clearFilters,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  String _labelForType(String type) {
    switch (type) {
      case 'gratitude_post':
        return 'Gratitude';
      case 'journal_entry':
        return 'Journal';
      case 'photo':
        return 'Photos';
      case 'video':
        return 'Videos';
      default:
        return type.replaceAll('_', ' ').capitalize ?? type;
    }
  }
}

class _EmptyVaultState extends StatelessWidget {
  const _EmptyVaultState({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.auto_awesome, color: Colors.white38, size: 64),
            const SizedBox(height: 18),
            Text(
              'Your Milestone Vault is ready.',
              textAlign: TextAlign.center,
              style: AppTheme.bodyLarge.copyWith(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Gratitude posts and future journal entries will be archived here. Adjust your filters or start writing to see your growth timeline.',
              textAlign: TextAlign.center,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white60,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onClear,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineSectionView extends StatelessWidget {
  const _TimelineSectionView({
    required this.section,
    required this.onShareEntry,
  });

  final MilestoneTimelineSection section;
  final Future<void> Function(MilestoneVaultEntry entry) onShareEntry;

  @override
  Widget build(BuildContext context) {
    final entries = section.entries;
    final heading = _describeRelativeDay(section.date);
    final detail = _formatVaultDate(section.date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: AppTheme.headingMedium.copyWith(
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white60,
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(entries.length, (index) {
          final entry = entries[index];
          final isLast = index == entries.length - 1;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
            child: _TimelineEntryRow(
              entry: entry,
              isLast: isLast,
              onShare: () => onShareEntry(entry),
            ),
          );
        }),
      ],
    );
  }
}

class _TimelineEntryRow extends StatelessWidget {
  const _TimelineEntryRow({
    required this.entry,
    required this.isLast,
    required this.onShare,
  });

  final MilestoneVaultEntry entry;
  final bool isLast;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6),
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF8B5CF6).withOpacity(0.6),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: MilestoneEntryCard(
              entry: entry,
              onShare: onShare,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightChip extends StatelessWidget {
  const _InsightChip({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: color.withOpacity(0.16),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: AppTheme.caption.copyWith(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTheme.headingMedium.copyWith(
                color: Colors.white,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white60,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatVaultDate(DateTime date) {
  const monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final local = date.toLocal();
  return '${monthNames[local.month - 1]} ${local.day}, ${local.year}';
}

String _formatVaultTime(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String _describeRelativeDay(DateTime date) {
  final today = DateTime.now();
  final local = date.toLocal();
  final todayDate = DateTime(today.year, today.month, today.day);
  final targetDate = DateTime(local.year, local.month, local.day);
  final difference = targetDate.difference(todayDate).inDays;

  if (difference == 0) return 'Today';
  if (difference == -1) return 'Yesterday';
  if (difference == 1) return 'Tomorrow';

  const weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final weekday = weekdayNames[local.weekday - 1];
  return weekday;
}
