import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';

class SobrietyProgressCard extends StatelessWidget {
  final String shieldStatus;
  final String shieldDescription;
  final bool isShieldActive;
  final String currentBadge;
  final String timeDisplay; // e.g. "127 Days Clean" or "1y 2mo 5d"
  final String? realTimeDisplay; // HH:MM:SS live clock (optional)
  final VoidCallback? onTap; // Opens date picker / detail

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
    return GestureDetector(
      onTap: onTap,
      child: CustomCard(
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: Column(
            children: [
              const SizedBox(height: 4),

              // Top tagline
              Text(
                'Your transformation continues today',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 13,
                  color: AppTheme.textPrimary.withOpacity(0.75),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Title
              Text(
                'Sobriety Journey',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 20),

              // Badge Circle
              Center(
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppTheme.buttonColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: AppTheme.buttonColor.withOpacity(0.1),
                      width: 5,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        color: AppTheme.buttonColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: const Color(0xFF8E5EB8).withOpacity(0.5),
                          width: 6,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Badge Image Container
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              color: AppTheme.buttonColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: const Color(0xFF463C25),
                                width: 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: Image.asset(
                                'assets/images/$currentBadge.png',
                                width: 70,
                                height: 70,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.shield,
                                    color: AppTheme.textPrimary,
                                    size: 35,
                                  );
                                },
                              ),
                            ),
                          ),

                          // Time Display (big value in the center)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 25.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    // if you pass "127 Days Clean", we split for nicer layout
                                    _extractPrimaryNumber(timeDisplay),
                                    style: AppTheme.headingLarge.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                      fontSize: 32,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _extractSecondaryLabel(timeDisplay),
                                    style: AppTheme.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textPrimary.withOpacity(
                                        0.8,
                                      ),
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // NEW: Real-time HH:MM:SS display below the circle
              if (realTimeDisplay != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8E5EB8).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF8E5EB8).withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        color: AppTheme.textPrimary.withOpacity(0.8),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        realTimeDisplay!,
                        style: AppTheme.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontFamily: 'monospace',
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Encouragement line (matches screenshot)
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

              const SizedBox(height: 8),

              Text(
                shieldDescription,
                style: AppTheme.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary.withOpacity(0.7),
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // If you pass "127 Days Clean" this returns "127"
  String _extractPrimaryNumber(String value) {
    final parts = value.split(' ');
    if (parts.isEmpty) return value;
    return parts.first;
  }

  // If you pass "127 Days Clean" this returns "Days Clean"
  String _extractSecondaryLabel(String value) {
    final parts = value.split(' ');
    if (parts.length <= 1) return '';
    return parts.sublist(1).join(' ');
  }
}
