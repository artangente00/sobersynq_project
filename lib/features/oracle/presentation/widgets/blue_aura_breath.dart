import 'package:flutter/material.dart';

class BlueAuraBreath extends StatefulWidget {
  final double size;
  final bool isActive;
  const BlueAuraBreath({super.key, required this.size, required this.isActive});

  @override
  State<BlueAuraBreath> createState() => _BlueAuraBreathState();
}

class _BlueAuraBreathState extends State<BlueAuraBreath>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    if (widget.isActive) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant BlueAuraBreath oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isActive && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final active = widget.isActive;
        final pulse = active ? _pulse.value : 0.0;
        // Breath: grow a bit, fade a bit on expansion, brighten on contraction.
        final scale = 1.0 + 0.08 * pulse;
        final opacity = active ? (0.55 - 0.25 * pulse) : 0.0;
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: const [
                    Color(0xFF2EC4FF), // bright cyan center
                    Color(0xFF0B245E), // deep blue edge
                  ],
                  stops: const [0.0, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2EC4FF).withOpacity(0.45 * opacity),
                    blurRadius: 36,
                    spreadRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
