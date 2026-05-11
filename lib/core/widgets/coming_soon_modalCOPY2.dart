import 'package:flutter/material.dart';

/// A modal dialog that displays a "Coming Soon" message for features under development
class ComingSoonModal extends StatelessWidget {
  final String? featureName;
  final String? customMessage;

  const ComingSoonModal({Key? key, this.featureName, this.customMessage})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF2A3A4F), width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close button
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.close,
                    color: Color(0xFF4FC3F7),
                    size: 24,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Phone illustration with syncing animation
            _buildPhoneIllustration(),

            const SizedBox(height: 24),

            // Progress indicator
            _buildProgressIndicator(),

            const SizedBox(height: 16),

            // "SYNQING SOON" text
            Text(
              'SYNQING SOON',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            // Main subtitle
            Text(
              customMessage ?? "We're still building this feature",
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 15,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            // Additional info
            Text(
              "You can still use other tools while this one is in progress.",
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneIllustration() {
    return Container(
      width: 120,
      height: 180,
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF2A3A4F), width: 2),
      ),
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer circle - Purple
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF9C27B0), width: 2),
              ),
            ),
            // Middle circle - Cyan
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF4FC3F7), width: 2),
              ),
            ),
            // Inner circle - Green/Teal
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00BCD4), width: 2),
              ),
            ),
            // Center dot
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF4FC3F7), Color(0xFF9C27B0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x664FC3F7),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      width: 100,
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: const Color(0xFF2A3A4F),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: 0.4,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              colors: [Color(0xFF7E57C2), Color(0xFF4FC3F7)],
            ),
          ),
        ),
      ),
    );
  }

  /// Static method to show the modal
  static Future<void> show(
    BuildContext context, {
    String? featureName,
    String? customMessage,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) => ComingSoonModal(
        featureName: featureName,
        customMessage: customMessage,
      ),
    );
  }
}

/// Alternative version with animation
class AnimatedComingSoonModal extends StatefulWidget {
  final String? featureName;
  final String? customMessage;

  const AnimatedComingSoonModal({
    Key? key,
    this.featureName,
    this.customMessage,
  }) : super(key: key);

  @override
  State<AnimatedComingSoonModal> createState() =>
      _AnimatedComingSoonModalState();

  static Future<void> show(
    BuildContext context, {
    String? featureName,
    String? customMessage,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) => AnimatedComingSoonModal(
        featureName: featureName,
        customMessage: customMessage,
      ),
    );
  }
}

class _AnimatedComingSoonModalState extends State<AnimatedComingSoonModal>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF2A3A4F), width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close button
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.close,
                    color: Color(0xFF4FC3F7),
                    size: 24,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Animated phone illustration
            _buildAnimatedPhoneIllustration(),

            const SizedBox(height: 24),

            // Progress indicator
            _buildProgressIndicator(),

            const SizedBox(height: 16),

            // "SYNQING SOON" text
            Text(
              'SYNQING SOON',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            // Main subtitle
            Text(
              widget.customMessage ?? "We're still building this feature",
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 15,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            // Additional info
            Text(
              "You can still use other tools while this one is in progress.",
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedPhoneIllustration() {
    return Container(
      width: 120,
      height: 180,
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF2A3A4F), width: 2),
      ),
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Outer circle - Purple (rotating and pulsing)
                Transform.scale(
                  scale: _pulseAnimation.value,
                  child: RotationTransition(
                    turns: _rotationAnimation,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF9C27B0),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
                // Middle circle - Cyan (rotating opposite direction)
                Transform.scale(
                  scale: 1.05 - (_pulseAnimation.value - 1.0),
                  child: RotationTransition(
                    turns: Tween<double>(begin: 1, end: 0).animate(_controller),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF4FC3F7),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
                // Inner circle - Green/Teal (pulsing)
                Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF00BCD4),
                        width: 2,
                      ),
                    ),
                  ),
                ),
                // Center dot (glowing)
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4FC3F7), Color(0xFF9C27B0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x664FC3F7),
                        blurRadius: 12 * _pulseAnimation.value,
                        spreadRadius: 2 * _pulseAnimation.value,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      width: 100,
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: const Color(0xFF2A3A4F),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: 0.4,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              colors: [Color(0xFF7E57C2), Color(0xFF4FC3F7)],
            ),
          ),
        ),
      ),
    );
  }
}
