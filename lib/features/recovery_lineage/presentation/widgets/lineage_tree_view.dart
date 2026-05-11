import 'package:flutter/material.dart';
import 'dart:math' as math;

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/lineage_member.dart';

class LineageTreeView extends StatelessWidget {
  const LineageTreeView({
    super.key,
    required this.root,
    required this.ancestors,
    required this.siblings,
    required this.sponsees,
    this.subtitleBuilder,
  });

  final LineageMember root;
  final List<LineageMember> ancestors;
  final List<LineageMember> siblings;
  final List<LineageMember> sponsees;
  final String? Function(LineageMember member)? subtitleBuilder;

  @override
  Widget build(BuildContext context) {
    final ancestorRow = ancestors.reversed.toList();
    final levels = <_TreeLevel>[
      if (ancestorRow.isNotEmpty)
        _TreeLevel(
          label: 'Sponsor Line',
          members: ancestorRow,
          connectAbove: false,
          connectBelow: true,
        ),
      _TreeLevel(
        label: 'You',
        members: [root],
        highlightCenter: true,
        connectAbove: ancestorRow.isNotEmpty,
        connectBelow: siblings.isNotEmpty || sponsees.isNotEmpty,
      ),
      if (siblings.isNotEmpty)
        _TreeLevel(
          label: 'Sponsee Siblings',
          members: siblings,
          connectAbove: true,
          connectBelow: sponsees.isNotEmpty,
        ),
      if (sponsees.isNotEmpty)
        _TreeLevel(
          label: 'My Sponsees',
          members: sponsees,
          connectAbove: siblings.isNotEmpty || ancestorRow.isNotEmpty,
          connectBelow: false,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Estimate width needed for the widest row of cards.
        const double cardWidth = 110;
        const double spacing = 10;
        final widestCount =
            levels.fold<int>(1, (prev, lvl) => math.max(prev, lvl.members.length));
        final widestRowWidth =
            (cardWidth * widestCount) + spacing * (math.max(0, widestCount - 1));

        // Compute a scale that fits within the viewport width (no horizontal cut).
        final availableWidth = constraints.maxWidth;
        final scale = widestRowWidth == 0
            ? 1.0
            : (availableWidth / widestRowWidth).clamp(0.1, 1.0);

        final centeredWidth = math.max(widestRowWidth, availableWidth / scale);

        return Center(
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topCenter,
            child: Container(
              width: centeredWidth,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor.withAlpha(235),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.accentPurple.withAlpha(51),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < levels.length; i++) ...[
                    _TreeRow(
                      level: levels[i],
                      subtitleBuilder: subtitleBuilder,
                      maxWidth: widestRowWidth,
                    ),
                    if (i != levels.length - 1) ...[
                      const SizedBox(height: 6),
                      _RowConnector(),
                      const SizedBox(height: 6),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TreeLevel {
  _TreeLevel({
    required this.label,
    required this.members,
    this.highlightCenter = false,
    this.connectAbove = false,
    this.connectBelow = false,
  });

  final String label;
  final List<LineageMember> members;
  final bool highlightCenter;
  final bool connectAbove;
  final bool connectBelow;
}

class _TreeRow extends StatelessWidget {
  const _TreeRow({
    required this.level,
    required this.subtitleBuilder,
    required this.maxWidth,
  });

  final _TreeLevel level;
  final String? Function(LineageMember member)? subtitleBuilder;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    const double cardWidth = 110;
    const double cardHeight = 170;
    const double spacing = 10;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          level.label,
          style: AppTheme.caption.copyWith(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, constraints) {
          final count = level.members.length;
          final usableWidth = maxWidth;
          final totalWidth =
              (cardWidth * count) + (spacing * (count - 1)).clamp(0, double.infinity);
          final canvasWidth = math.max(usableWidth, totalWidth);
          final startX = ((canvasWidth - totalWidth) / 2)
              .clamp(0, double.infinity)
              .toDouble();

          final centers = List<double>.generate(
            count,
            (index) => startX +
                (cardWidth / 2) +
                index * (cardWidth + spacing),
          );

          return SizedBox(
            width: canvasWidth,
            height: cardHeight + 46,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RowConnectionPainter(
                      centers: centers,
                      cardTop: 12,
                      cardHeight: cardHeight,
                      connectAbove: level.connectAbove,
                      connectBelow: level.connectBelow,
                    ),
                  ),
                ),
                Positioned(
                  left: startX,
                  top: 12,
                  child: SizedBox(
                    width: totalWidth,
                    child: Row(
                      children: [
                        for (var i = 0; i < level.members.length; i++) ...[
                          SizedBox(
                            width: cardWidth,
                            height: cardHeight,
                            child: _TreeCard(
                              member: level.members[i],
                              subtitle: subtitleBuilder?.call(level.members[i]),
                              isHighlighted: level.highlightCenter ||
                                  level.members[i].role == LineageRole.self,
                            ),
                          ),
                          if (i != level.members.length - 1)
                            SizedBox(width: spacing),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _TreeCard extends StatelessWidget {
  const _TreeCard({
    required this.member,
    required this.isHighlighted,
    required this.subtitle,
  });

  final LineageMember member;
  final bool isHighlighted;
  final String? subtitle;

  Color get _stripeColor {
    switch (member.role) {
      case LineageRole.ancestor:
        return Colors.blueAccent.withAlpha(190);
      case LineageRole.sponsee:
        return Colors.tealAccent.withAlpha(190);
      case LineageRole.sibling:
        return Colors.pinkAccent.withAlpha(190);
      case LineageRole.tag:
        return AppTheme.accentPurple.withAlpha(200);
      case LineageRole.self:
        return AppTheme.accentPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isHighlighted
              ? [
                  AppTheme.accentPurple.withAlpha(48),
                  AppTheme.surfaceColor.withAlpha(230),
                ]
              : [
                  AppTheme.surfaceColor,
                  AppTheme.surfaceColor.withAlpha(220),
                ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.accentPurple.withAlpha(isHighlighted ? 140 : 80),
          width: isHighlighted ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(32),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: _stripeColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 10),
          CircleAvatar(
            radius: 28,
            backgroundColor: AppTheme.accentPurple.withAlpha(58),
            backgroundImage: (member.photoUrl != null &&
                    member.photoUrl!.isNotEmpty)
                ? NetworkImage(member.photoUrl!)
                : null,
            child: (member.photoUrl == null || member.photoUrl!.isEmpty)
                ? Text(
                    member.initials,
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            member.displayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle ?? _roleLabel(member.role),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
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
        return 'Sibling';
      case LineageRole.tag:
        return 'Tagged';
    }
  }
}

class _RowConnector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      width: double.infinity,
      child: CustomPaint(
        painter: _ConnectorPainter(),
      ),
    );
  }
}

class _ConnectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.accentPurple.withAlpha(140)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final centerX = size.width / 2;
    final top = Offset(centerX, 0);
    final bottom = Offset(centerX, size.height);

    canvas.drawLine(top, bottom, paint);

    // Draw small nodes for visual anchor.
    canvas.drawCircle(Offset(centerX, size.height * 0.25), 3, paint);
    canvas.drawCircle(Offset(centerX, size.height * 0.75), 3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RowConnectionPainter extends CustomPainter {
  _RowConnectionPainter({
    required this.centers,
    required this.cardTop,
    required this.cardHeight,
    required this.connectAbove,
    required this.connectBelow,
  });

  final List<double> centers;
  final double cardTop;
  final double cardHeight;
  final bool connectAbove;
  final bool connectBelow;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.isEmpty) return;

    final paint = Paint()
      ..color = AppTheme.accentPurple.withAlpha(150)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final midX = size.width / 2;
    final cardBottom = cardTop + cardHeight;

    // Vertical spine above and below
    if (connectAbove) {
      canvas.drawLine(
        Offset(midX, 0),
        Offset(midX, cardTop / 2),
        paint,
      );
    }
    if (connectBelow) {
      canvas.drawLine(
        Offset(midX, cardBottom + 6),
        Offset(midX, size.height),
        paint,
      );
    }

    // Horizontal branch to each card top
    final y = cardTop;
    for (final center in centers) {
      canvas.drawLine(
        Offset(midX, y),
        Offset(center, y),
        paint,
      );
      // Small vertical drop into the card
      canvas.drawLine(
        Offset(center, y),
        Offset(center, y + 10),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RowConnectionPainter oldDelegate) {
    return oldDelegate.centers != centers ||
        oldDelegate.cardTop != cardTop ||
        oldDelegate.cardHeight != cardHeight ||
        oldDelegate.connectAbove != connectAbove ||
        oldDelegate.connectBelow != connectBelow;
  }
}
