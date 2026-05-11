import 'package:flutter/material.dart';
import 'package:sober_synq/core/widgets/glass_ring.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';

class AffirmationCard extends StatelessWidget {
  final String affirmation;
  final String subtitle;

  const AffirmationCard({
    super.key,
    required this.affirmation,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        children: [
          // Quote Icon
          GlassRing(
            size: 50,
            stroke: 0.8,
            child: const Icon(
              Icons.format_quote,
              color: AppTheme.textPrimary,
              size: 35,
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Title
          Text(
            "Today's Affirmation",
            style: AppTheme.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Affirmation Text
          Text(
            '"$affirmation"',
            style: AppTheme.bodyLarge.copyWith(
              fontSize: 16,
              color: AppTheme.textPrimary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Subtitle with heart icon
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
               Icon(
                Icons.favorite,
                color: AppTheme.favIconColor.withOpacity(0.4),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                subtitle,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
