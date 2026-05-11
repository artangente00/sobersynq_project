import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sober_synq/core/widgets/glass_ring.dart';
import '../theme/app_theme.dart';
import 'custom_card.dart';

class DailyInspirationCard extends StatelessWidget {
  final String quote;
  final String author;

  const DailyInspirationCard({
    super.key,
    required this.quote,
    this.author = '',
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        children: [
          GlassRing(
            size: 50,   // diameter of the circle
            stroke: 0.8, // thickness of the glass ring
            child: Padding(
              padding: const EdgeInsets.all(23.0),
              child: SvgPicture.asset( 'assets/icons/settings.svg',
                width: 50,
                height: 50,
                color: Colors.white, // optional, applies tint
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Daily Inspiration',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '"$quote"',
            style: AppTheme.bodyLarge.copyWith(
              fontSize: 16,
              color: AppTheme.textPrimary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
} 