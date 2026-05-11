import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sober_synq/core/widgets/glass_ring.dart';
import '../../../../core/theme/app_theme.dart';

class StatisticsCardWidget extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  final Color? iconColor;

  const StatisticsCardWidget({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.buttonColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF463C25),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            // Icon
            GlassRing(
              size: 40,   // diameter of the circle
              stroke: 0.8,
              child: Center(
                child: SvgPicture.asset(
                  icon,
                  color: iconColor ?? AppTheme.accentPurple,
                  height: 20,
                  width: 20,
                ),
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Value
            Text(
              value,
              style: AppTheme.headingLarge.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Label
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
