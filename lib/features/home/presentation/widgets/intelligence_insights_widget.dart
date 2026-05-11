// lib/features/home/presentation/widgets/intelligence_insights_widget.dart
//
// IntelligenceInsightsWidget — Phase 4
//
// Home screen card showing Celion's current risk assessment and active
// population pattern count. Only visible when riskScore > 0.
//
// Taps through to Celion Chat in support mode.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/intelligence_service.dart';
import '../../../../routes/app_routes.dart';

class IntelligenceInsightsWidget extends StatelessWidget {
  const IntelligenceInsightsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<IntelligenceService>();

    return Obx(() {
      final score = service.riskScore.value;
      final patterns = service.activePatternCount.value;

      // Hidden until first risk score is available
      if (score <= 0) return const SizedBox.shrink();

      final (label, color, icon) = _riskLevel(score);

      return GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.celionChat),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Celion Intelligence',
                      style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$label risk${patterns > 0 ? ' · $patterns pattern${patterns > 1 ? 's' : ''} active' : ''}',
                      style: AppTheme.caption.copyWith(
                          color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary, size: 18),
            ],
          ),
        ),
      );
    });
  }

  (String, Color, IconData) _riskLevel(double score) {
    if (score >= 8.0) {
      return ('High', Colors.red.shade400, Icons.warning_amber_rounded);
    } else if (score >= 6.0) {
      return ('Moderate', Colors.orange.shade400, Icons.info_outline_rounded);
    } else if (score >= 3.0) {
      return ('Low', AppTheme.accentPurple, Icons.shield_outlined);
    } else {
      return ('Minimal', Colors.green.shade400, Icons.check_circle_outline_rounded);
    }
  }
}
