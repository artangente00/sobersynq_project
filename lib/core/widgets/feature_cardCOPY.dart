
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import '../theme/app_theme.dart';
import 'custom_card.dart';
import 'glass_ring.dart';

class FeatureCard extends StatelessWidget {
  final String title;
  final String description;
  final String icon;
  final String buttonText;
  final VoidCallback? onButtonPressed;
  final Color? iconColor;

  const FeatureCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.buttonText,
    this.onButtonPressed,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onButtonPressed,
      child: CustomCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GlassRing(
                  size: 50,   // diameter of the circle
                  stroke: 0.8, // thickness of the glass ring
                  child: Padding(
                    padding: const EdgeInsets.all(23.0),
                    child: SvgPicture.asset(icon,
                      width: 50,
                      height: 50,
                      color: Colors.white, // optional, applies tint
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      width: 210,
                      child: Text(
                        description,
                        style: AppTheme.bodyMedium.copyWith(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 3,
                      ),
                    ),
                    const SizedBox(height: 20),
                     SizedBox(
                        child: CustomCard(
                          padding: EdgeInsets.all(7),
                            borderRadius: 100,
                              border: Border.all(
                                color: const Color(0xFF463C25), // Golden border
                                width: 1,
                          ),
                          child: Center(
                            child: Text(
                              buttonText,
                              style: AppTheme.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
} 