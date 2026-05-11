import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';
import '../utils/ui_scale.dart';

class CustomBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  void _handleNavigation(BuildContext context, int index) {
    onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor.withOpacity(0.86),
        border: Border(
          top: BorderSide(
            color: AppTheme.surfaceColor.withOpacity(0.55),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(top: UiScale.s(10), bottom: UiScale.s(8)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavigationItem(
                icon: 'assets/images/HomeVector1.svg',
                label: 'Home',
                isSelected: currentIndex == 0,
                onTap: () => _handleNavigation(context, 0),
              ),
              _NavigationItem(
                icon: 'assets/images/CelionVector1.svg',
                label: 'Celion',
                isSelected: currentIndex == 1,
                onTap: () => _handleNavigation(context, 1),
              ),
              _NavigationItem(
                icon: 'assets/images/GratitudeVector1.svg',
                label: 'Gratitude',
                isSelected: currentIndex == 2,
                onTap: () => _handleNavigation(context, 2),
              ),
              _NavigationItem(
                icon: 'assets/icons/Profile.svg',
                label: 'Profile',
                isSelected: currentIndex == 3,
                onTap: () => _handleNavigation(context, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  final String? icon;
  final IconData? materialIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavigationItem({
    this.icon,
    this.materialIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  }) : assert(
         icon != null || materialIcon != null,
         'Either icon or materialIcon must be provided.',
       );

  /// Visual box size (same for all)
  static const double _boxSize = 36;
  static const double _iconSize = 22;
  static const double _materialIconScale = 0.8;

  /// Base scale that works for MOST icons
  static const double _baseScale = 1.25;

  /// Per-icon scale correction (ONLY where needed)
  static const Map<String, double> _scaleOverrides = {
    'assets/images/HomeVector1.svg': 0.70,
    'assets/images/CelionVector1.svg': 0.70,
    'assets/images/GratitudeVector1.svg': 1.0,
    'assets/icons/notePageIcon.svg': 1.0,
    'assets/icons/Profile.svg': 1.0,
  };

  double get _finalScale => _scaleOverrides[icon] ?? _baseScale;

  @override
  Widget build(BuildContext context) {
    final boxSize = UiScale.s(_boxSize);
    final iconSize = UiScale.s(_iconSize);

    final Color iconColor = isSelected
        ? const Color(0xFF00E5FF)
        : const Color(0xFF00E5FF).withValues(alpha: 0.35);
    final Color labelColor = isSelected
        ? Colors.white
        : Colors.white.withValues(alpha: 0.4);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: boxSize,
            height: boxSize,
            child: FittedBox(
              fit: BoxFit.cover,
              child: materialIcon != null
                  ? Transform.scale(
                      scale: _materialIconScale,
                      child: Icon(
                        materialIcon,
                        size: iconSize,
                        color: iconColor,
                      ),
                    )
                  : Transform.scale(
                      scale: _finalScale,
                      child: SvgPicture.asset(
                        icon!,
                        width: iconSize,
                        height: iconSize,
                        colorFilter: ColorFilter.mode(
                          iconColor,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
            ),
          ),
          SizedBox(height: UiScale.s(6)),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: labelColor,
              fontSize: UiScale.s(12),
              height: 1.1,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
