import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'custom_ring_widget.dart';

class RingDemoWidget extends StatelessWidget {
  const RingDemoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Custom Ring Examples'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Example 1: Ring with Shield Icon (like in countdown)
            _buildExampleCard(
              title: 'Shield Ring',
              description: 'Ring with shield icon and status text',
              child: CustomRingWidget(
                size: 120,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppTheme.accentPurple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.shield,
                        color: AppTheme.textPrimary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Protected & Strong',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 2: Ring with Progress Text
            _buildExampleCard(
              title: 'Progress Ring',
              description: 'Ring with progress percentage',
              child: CustomRingWidget(
                size: 120,
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '85%',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Complete',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 3: Ring with Icon Only
            _buildExampleCard(
              title: 'Icon Ring',
              description: 'Ring with centered icon',
              child: CustomRingWidget(
                size: 120,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.accentPurple.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: AppTheme.accentPurple,
                    size: 24,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 4: Ring with Multiple Elements
            _buildExampleCard(
              title: 'Complex Ring',
              description: 'Ring with multiple elements inside',
              child: CustomRingWidget(
                size: 120,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.favorite,
                      color: AppTheme.accentPurple,
                      size: 20,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '127',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Days',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 5: Ring with Custom Colors
            _buildExampleCard(
              title: 'Custom Colors',
              description: 'Ring with different color scheme',
              child: CustomRingWidget(
                size: 120,
                outerRingColor: const Color(0xFFE91E63),
                innerRingColor: const Color(0xFF9C27B0),
                arcColor: const Color(0xFFFFEB3B),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star,
                      color: Color(0xFFFFEB3B),
                      size: 24,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Premium',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 6: Large Ring
            _buildExampleCard(
              title: 'Large Ring',
              description: 'Bigger ring with more content',
              child: CustomRingWidget(
                size: 180,
                outerRingWidth: 12,
                innerRingWidth: 6,
                arcWidth: 8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppTheme.accentPurple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Icon(
                        Icons.psychology,
                        color: AppTheme.accentPurple,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Mindfulness',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Active',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 7: Ring with Custom Spacing
            _buildExampleCard(
              title: 'Custom Spacing',
              description: 'Ring with adjustable spacing between elements',
              child: CustomRingWidget(
                size: 120,
                outerRingWidth: 6,
                innerRingWidth: 4,
                arcWidth: 4,
                ringSpacing: 15, // Large spacing between rings
                arcSpacing: 10, // Large spacing between inner ring and arcs
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star,
                      color: AppTheme.accentPurple,
                      size: 20,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Spaced',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Example 8: Tight Spacing
            _buildExampleCard(
              title: 'Tight Spacing',
              description: 'Ring with minimal spacing between elements',
              child: CustomRingWidget(
                size: 120,
                outerRingWidth: 10,
                innerRingWidth: 8,
                arcWidth: 6,
                ringSpacing: 4, // Minimal spacing between rings
                arcSpacing: 3, // Minimal spacing between inner ring and arcs
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite,
                      color: AppTheme.accentPurple,
                      size: 20,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tight',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExampleCard({
    required String title,
    required String description,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF463C25),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: AppTheme.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Center(child: child),
        ],
      ),
    );
  }
}
