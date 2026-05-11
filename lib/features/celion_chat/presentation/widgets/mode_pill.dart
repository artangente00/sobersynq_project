// lib/features/celion_chat/presentation/widgets/mode_pill.dart

import 'package:flutter/material.dart';

import '../../../../core/models/celion_models.dart';
import '../../../../core/theme/app_theme.dart';

class ModePill extends StatelessWidget {
  final CelionMode activeMode;
  final ValueChanged<CelionMode> onModeChanged;

  const ModePill({
    super.key,
    required this.activeMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showModeSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.primaryPurple.withOpacity(0.25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.accentPurple.withOpacity(0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              activeMode.displayName,
              style: TextStyle(
                color: AppTheme.accentPurple,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.expand_more,
              color: AppTheme.accentPurple,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  void _showModeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Communication Mode',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose how Celion communicates with you.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            ...CelionMode.values.map(
              (mode) => _ModeOption(
                mode: mode,
                isSelected: mode == activeMode,
                onTap: () {
                  Navigator.pop(context);
                  onModeChanged(mode);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  final CelionMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeOption({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected
              ? AppTheme.primaryPurple
              : AppTheme.primaryPurple.withOpacity(0.15),
        ),
        child: Icon(
          _iconForMode(mode),
          size: 18,
          color: isSelected ? Colors.white : AppTheme.accentPurple,
        ),
      ),
      title: Text(
        mode.displayName,
        style: TextStyle(
          color: isSelected ? AppTheme.textPrimary : AppTheme.textSecondary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        mode.promptModifier,
        style: TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 12,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: AppTheme.accentPurple)
          : null,
      onTap: onTap,
    );
  }

  IconData _iconForMode(CelionMode mode) => switch (mode) {
        CelionMode.defaultMode => Icons.favorite_outline,
        CelionMode.clinical => Icons.science_outlined,
        CelionMode.direct => Icons.bolt,
      };
}
