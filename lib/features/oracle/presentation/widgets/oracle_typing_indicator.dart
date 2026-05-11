import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class OracleTypingIndicator extends StatefulWidget {
  const OracleTypingIndicator({super.key});

  @override
  State<OracleTypingIndicator> createState() => _OracleTypingIndicatorState();
}

class _OracleTypingIndicatorState extends State<OracleTypingIndicator>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIcon(),
          const SizedBox(width: 10),
          _buildBubble(),
        ],
      ),
    );
  }

  Widget _buildIcon() {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [
            Color(0xFF10305D),
            Color(0xFF0B1D3B),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BDF0).withOpacity(0.35),
            blurRadius: 10,
            spreadRadius: 0.5,
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Image.asset(
        'assets/icons/CelionClean.png',
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildBubble() {
    return Container(
      padding: const EdgeInsets.all(1.2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEAF183),
            Color(0xFF00BDF0),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF111F35),
              Color(0xFF0B1325),
            ],
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDot(0),
            const SizedBox(width: 6),
            _buildDot(1),
            const SizedBox(width: 6),
            _buildDot(2),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(int index) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final delay = index * 0.2;
        final animationValue = (_animation.value + delay) % 1.0;
        final opacity = (animationValue * 2).clamp(0.0, 1.0);

        return Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: AppTheme.accentPurple.withOpacity(0.6 + (opacity * 0.4)),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}
