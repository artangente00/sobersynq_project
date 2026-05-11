import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';
import '../screens/dating_intro_screen.dart'; // ✅ Add this import
import '../utils/ui_scale.dart'; // ✅ ADDED - for responsive sizing

class CustomBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        border: Border(top: BorderSide(color: AppTheme.surfaceColor, width: 1)),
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
                onTap: () => onTap(0),
              ),
              _NavigationItem(
                icon: 'assets/images/DatingVector1.svg',
                label: 'Dating',
                isSelected: currentIndex == 1,
                onTap: () {
                  // Navigate to dating intro screen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DatingIntroScreen(),
                    ),
                  );
                },
              ),
              _NavigationItem(
                icon: 'assets/images/CelionVector1.svg',
                label: 'Oracle',
                isSelected: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              _NavigationItem(
                icon: 'assets/images/GratitudeVector1.svg',
                label: 'Gratitude',
                isSelected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavigationItem(
                icon: 'assets/icons/Profile.svg',
                label: 'Profile',
                isSelected: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  final String icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  /// Visual box size (same for all)
  static const double _boxSize = 36;
  static const double _iconSize = 22;

  /// Base scale that works for MOST icons
  static const double _baseScale = 1.25;

  /// Per-icon scale correction (ONLY where needed)
  static const Map<String, double> _scaleOverrides = {
    'assets/images/HomeVector1.svg': 0.70,
    'assets/images/CelionVector1.svg': 0.70,
    'assets/images/DatingVector1.svg': 1.0,
    'assets/images/GratitudeVector1.svg': 1.0,
    'assets/icons/Profile.svg': 1.0,
  };

  static const Color _iconColor = Color(0xFF00E5FF);

  double get _finalScale => _scaleOverrides[icon] ?? _baseScale;

  @override
  Widget build(BuildContext context) {
    final boxSize = UiScale.s(_boxSize);
    final iconSize = UiScale.s(_iconSize);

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
              child: Transform.scale(
                scale: _finalScale,
                child: SvgPicture.asset(
                  icon,
                  width: iconSize,
                  height: iconSize,
                  colorFilter: const ColorFilter.mode(
                    _iconColor,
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
              color: Colors.white,
              fontSize: UiScale.s(12),
              height: 1.1,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
