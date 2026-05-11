import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'custom_card.dart';

class SobrietyProgressCard extends StatelessWidget {
  final int daysClean;
  final String message;

  const SobrietyProgressCard({
    super.key,
    required this.daysClean,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Sobriety Journey',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: 0.85, // 85% progress
                    strokeWidth: 8,
                    backgroundColor: AppTheme.surfaceColor,
                    valueColor:  AlwaysStoppedAnimation<Color>(
                      AppTheme.buttonColor,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      daysClean.toString(),
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      'Days Clean',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
} 