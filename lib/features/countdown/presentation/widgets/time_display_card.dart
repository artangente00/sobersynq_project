import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';

class TimeDisplayCard extends StatelessWidget {
  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final String milestoneMessage;
  final String milestoneDescription;

  const TimeDisplayCard({
    super.key,
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.milestoneMessage,
    required this.milestoneDescription,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Title
          Text(
            'Time Since Last Relapse',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          
          const SizedBox(height: 4),
          
          // Subtitle
          Text(
            'Every moment is a victory',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 14,
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Time Display Grid
          Row(
            children: [
              Expanded(child: _buildTimeBox('DAYS', days.toString())),
              const SizedBox(width: 12),
              Expanded(child: _buildTimeBox('HOURS', hours.toString())),
              const SizedBox(width: 12),
              Expanded(child: _buildTimeBox('MINUTES', minutes.toString(), isHighlighted: true)),
              const SizedBox(width: 12),
              Expanded(child: _buildTimeBox('SECONDS', seconds.toString())),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Milestone Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.accentPurple.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.accentPurple.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Trophy Icon
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.emoji_events,
                        color: AppTheme.textPrimary,
                        size: 24,
                      ),
                    ),
                    Text(
                      milestoneMessage,
                      style: AppTheme.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 16),

                // Milestone Text
                const SizedBox(height: 4),
                Text(
                  milestoneDescription,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBox(String label, String value, {bool isHighlighted = false}) {
    return Column(
      children: [
        Container(
          width: 90,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: isHighlighted ? AppTheme.accentPurple.withOpacity(0.1) : AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isHighlighted ? AppTheme.accentPurple : const Color(0xFF463C25),
              width: isHighlighted ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              value,
              style: AppTheme.headingLarge.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isHighlighted ? AppTheme.accentPurple : AppTheme.textPrimary.withOpacity(0.4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: AppTheme.caption.copyWith(
            color: isHighlighted ? AppTheme.accentPurple : AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
