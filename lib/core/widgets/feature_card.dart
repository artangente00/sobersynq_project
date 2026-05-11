import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';
import 'custom_card.dart';
import 'glass_ring.dart';

class FeatureCard extends StatelessWidget {
  final String title;
  final String description;
  final String icon; // asset path (.svg or .png/.jpg)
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
                // ───── Icon in glass ring ─────
                GlassRing(
                  size: 50,
                  stroke: 0.8,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: _buildIcon(),
                  ),
                ),
                const SizedBox(width: 12),

                // ───── Text + button ─────
                Expanded(
                  child: Column(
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
                      Text(
                        description,
                        style: AppTheme.bodyMedium.copyWith(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        child: CustomCard(
                          padding: const EdgeInsets.all(7),
                          borderRadius: 100,
                          border: Border.all(
                            color: const Color(0xFF463C25),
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
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Chooses SVG vs raster image automatically based on file extension
  Widget _buildIcon() {
    if (icon.toLowerCase().endsWith('.svg')) {
      return SvgPicture.asset(
        icon,
        width: 30,
        height: 30,
        color: Colors.white, // optional tint
      );
    } else {
      return Image.asset(icon, width: 30, height: 30, fit: BoxFit.cover);
    }
  }
}
