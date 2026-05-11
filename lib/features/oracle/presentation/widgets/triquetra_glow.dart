import 'dart:math';
import 'package:flutter/material.dart';

class TriquetraGlow extends StatefulWidget {
  final double size;
  final bool isActive;
  const TriquetraGlow({super.key, required this.size, required this.isActive});

  @override
  State<TriquetraGlow> createState() => _TriquetraGlowState();
}

class _TriquetraGlowState extends State<TriquetraGlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    if (!widget.isActive) {
      _controller.stop();
    }
  }

  @override
  void didUpdateWidget(covariant TriquetraGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isActive && _controller.isAnimating) {
      _controller.stop();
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
        final pulse = widget.isActive ? _pulse.value : 0.0;
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _TriquetraPainter(pulse: pulse, isActive: widget.isActive),
        );
      },
    );
  }
}

class _TriquetraPainter extends CustomPainter {
  final double pulse;
  final bool isActive;
  _TriquetraPainter({required this.pulse, required this.isActive});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.25;
    final glowStrength = isActive ? (0.65 + 0.35 * pulse) : 0.3;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = const Color(0xFFFFE89A).withOpacity(glowStrength)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = const Color(0xFFFFF2C7).withOpacity(isActive ? 0.9 : 0.6)
      ..strokeCap = StrokeCap.round;

    final path = _triquetraPath(center, radius);
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);
  }

  Path _triquetraPath(Offset c, double r) {
    // Approximate a triquetra with three interlocking arcs.
    final path = Path();
    for (int i = 0; i < 3; i++) {
      final angle = -pi / 2 + i * (2 * pi / 3);
      final start = Offset(
        c.dx + r * cos(angle),
        c.dy + r * sin(angle),
      );
      final ctrl1 = Offset(
        c.dx + r * 1.6 * cos(angle + 0.35),
        c.dy + r * 1.6 * sin(angle + 0.35),
      );
      final ctrl2 = Offset(
        c.dx + r * 1.6 * cos(angle - 0.35),
        c.dy + r * 1.6 * sin(angle - 0.35),
      );
      final end = Offset(
        c.dx + r * cos(angle + 2 * pi / 3),
        c.dy + r * sin(angle + 2 * pi / 3),
      );
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.cubicTo(ctrl1.dx, ctrl1.dy, ctrl2.dx, ctrl2.dy, end.dx, end.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _TriquetraPainter oldDelegate) {
    return oldDelegate.pulse != pulse || oldDelegate.isActive != isActive;
  }
}
