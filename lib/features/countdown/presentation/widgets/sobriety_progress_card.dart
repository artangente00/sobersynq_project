import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';

class SobrietyProgressCard extends StatelessWidget {
  final String shieldStatus;
  final String shieldDescription;
  final bool isShieldActive;
  final String currentBadge; // still passed but not visually used now
  final String timeDisplay; // e.g. "69 Days Clean"
  final String? realTimeDisplay; // no longer shown, kept for API compatibility
  final VoidCallback? onTap;

  const SobrietyProgressCard({
    super.key,
    required this.shieldStatus,
    required this.shieldDescription,
    required this.isShieldActive,
    required this.currentBadge,
    required this.timeDisplay,
    this.realTimeDisplay,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: CustomCard(
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: Column(
            children: [
              const SizedBox(height: 8),

              // Title only (top tagline removed)
              Text(
                'Sobriety Journey',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 20),

              // Main circle with days clean text only
              Center(
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF392A68), Color(0xFF150C2E)],
                    ),
                    border: Border.all(
                      color: const Color(0xFF8E5EB8).withOpacity(0.5),
                      width: 4,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        color: const Color(0xFF050516).withOpacity(0.9),
                        border: Border.all(
                          color: const Color(0xFF8E5EB8).withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _extractPrimaryNumber(timeDisplay),
                              style: AppTheme.headingLarge.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                                fontSize: 40,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _extractSecondaryLabel(timeDisplay),
                              style: AppTheme.bodyMedium.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary.withOpacity(0.85),
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // New helper text for editing sobriety date
              Text(
                'Tap to edit or enter your sobriety date',
                style: AppTheme.caption.copyWith(
                  fontSize: 11,
                  color: AppTheme.textPrimary.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 14),

              // Encouragement line
              Text(
                "You're doing amazing! Keep going strong.",
                style: AppTheme.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary.withOpacity(0.85),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 10),

              // Shield Status + Description
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isShieldActive ? Icons.shield : Icons.shield_outlined,
                    color: isShieldActive
                        ? const Color(0xFF8E5EB8)
                        : AppTheme.textPrimary.withOpacity(0.6),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    shieldStatus,
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              Text(
                shieldDescription,
                style: AppTheme.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary.withOpacity(0.7),
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // If you pass "69 Days Clean" this returns "69"
  String _extractPrimaryNumber(String value) {
    final parts = value.split(' ');
    if (parts.isEmpty) return value;
    return parts.first;
  }

  // If you pass "69 Days Clean" this returns "Days Clean"
  String _extractSecondaryLabel(String value) {
    final parts = value.split(' ');
    if (parts.length <= 1) return '';
    return parts.sublist(1).join(' ');
  }
}
