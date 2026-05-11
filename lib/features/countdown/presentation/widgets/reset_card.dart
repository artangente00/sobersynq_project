import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_button.dart';

class ResetCard extends StatelessWidget {
  final VoidCallback onResetPressed;

  const ResetCard({
    super.key,
    required this.onResetPressed,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        children: [
          // Title
          Text(
            'Need to Reset?',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 12),
          
          // Description
          Text(
            'Recovery is a journey, not perfection. There\'s no shame in starting again.',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.5,
              color: AppTheme.textPrimary
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 24),
          
          // Reset Button
          SizedBox(
            width: double.infinity,
            child: CustomButton(
              text: 'Reset Clock with Compassion',
              onPressed: onResetPressed,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Supportive Message
          Text(
            'Every restart is a new beginning, not a failure',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 12,
                color: AppTheme.textPrimary
            ),
          ),
        ],
      ),
    );
  }
}
