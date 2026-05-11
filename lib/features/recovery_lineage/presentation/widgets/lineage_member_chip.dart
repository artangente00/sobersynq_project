import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/lineage_member.dart';

class LineageMemberChip extends StatelessWidget {
  const LineageMemberChip({
    super.key,
    required this.member,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.isHighlighted = false,
    this.inlineTrailing = false,
  });

  final LineageMember member;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isHighlighted;
  final bool inlineTrailing;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isHighlighted
        ? AppTheme.accentPurple.withAlpha(31)
        : AppTheme.surfaceColor;
    final borderColor = isHighlighted
        ? AppTheme.accentPurple
        : AppTheme.accentPurple.withAlpha(77);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(photoUrl: member.photoUrl, initials: member.initials),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        member.displayName,
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle ?? _roleLabel(member.role),
                        style: AppTheme.caption.copyWith(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (inlineTrailing && trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            if (trailing != null && !inlineTrailing) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: trailing!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _roleLabel(LineageRole role) {
    switch (role) {
      case LineageRole.self:
        return 'You';
      case LineageRole.ancestor:
        return 'Sponsor Line';
      case LineageRole.sponsee:
        return 'Sponsee';
      case LineageRole.sibling:
        return 'Sponsee Sibling';
      case LineageRole.tag:
        return 'Tagged Connection';
    }
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.photoUrl, required this.initials});

  final String? photoUrl;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppTheme.accentPurple.withAlpha(51),
      backgroundImage: photoUrl != null && photoUrl!.isNotEmpty
          ? NetworkImage(photoUrl!)
          : null,
      child: photoUrl == null || photoUrl!.isEmpty
          ? Text(
              initials,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.accentPurple,
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    );
  }
}
