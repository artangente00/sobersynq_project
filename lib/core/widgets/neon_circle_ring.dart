import 'dart:math' as math;
import 'package:flutter/material.dart';

class NeonCircleRing extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final List<Color> colors;
  final List<double>? stops;
  final double rotationTurns;
  final double glowBlur;
  final double glowOpacity;
  final Color glowColor;

  final double haloBlur;
  final double haloOpacity;
  final Color haloColor;
  final Widget? child;

  const NeonCircleRing({
    super.key,
    required this.size,
    required this.strokeWidth,
    required this.colors,
    this.stops,
    this.rotationTurns = 0,
    this.glowBlur = 14,
    this.glowOpacity = 0.55,
    this.glowColor = const Color(0xFFFFFFFF),
    this.haloBlur = 22,
    this.haloOpacity = 0.0,
    this.haloColor = const Color(0x00000000),
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _NeonCircleRingPainter(
          strokeWidth: strokeWidth,
          colors: colors,
          stops: stops,
          rotationTurns: rotationTurns,
          glowBlur: glowBlur,
          glowOpacity: glowOpacity,
          glowColor: glowColor,
          haloBlur: haloBlur,
          haloOpacity: haloOpacity,
          haloColor: haloColor,
        ),
        child: child == null ? null : Center(child: child),
      ),
    );
  }
}

class _NeonCircleRingPainter extends CustomPainter {
  final double strokeWidth;
  final List<Color> colors;
  final List<double>? stops;
  final double rotationTurns;
  final double glowBlur;
  final double glowOpacity;
  final Color glowColor;

  final double haloBlur;
  final double haloOpacity;
  final Color haloColor;

  const _NeonCircleRingPainter({
    required this.strokeWidth,
    required this.colors,
    required this.stops,
    required this.rotationTurns,
    required this.glowBlur,
    required this.glowOpacity,
    required this.glowColor,
    required this.haloBlur,
    required this.haloOpacity,
    required this.haloColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.shortestSide * 0.5) - (strokeWidth * 0.5);

    final shader = SweepGradient(
      colors: [
        ...colors,
        if (colors.isNotEmpty) colors.first,
      ],
      stops: stops,
      transform: GradientRotation(2 * math.pi * rotationTurns),
    ).createShader(rect);

    if (haloOpacity > 0 && haloColor.opacity > 0) {
      final haloPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = haloColor.withOpacity(haloOpacity.clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, haloBlur);
      canvas.drawCircle(center, radius, haloPaint);
    }

    if (glowOpacity > 0 && glowColor.opacity > 0) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = glowColor.withOpacity(glowOpacity.clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur);
      canvas.drawCircle(center, radius, glowPaint);
    }

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = shader;

    canvas.drawCircle(center, radius, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _NeonCircleRingPainter oldDelegate) {
    return oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.rotationTurns != rotationTurns ||
        oldDelegate.glowBlur != glowBlur ||
        oldDelegate.glowOpacity != glowOpacity ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.haloBlur != haloBlur ||
        oldDelegate.haloOpacity != haloOpacity ||
        oldDelegate.haloColor != haloColor ||
        oldDelegate.stops != stops ||
        oldDelegate.colors != colors;
  }
}
