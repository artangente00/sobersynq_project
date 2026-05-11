import 'package:flutter/material.dart';
import 'dart:math' as math;

class CustomRingWidget extends StatelessWidget {
  final double size;
  final Widget? child;
  final Color? outerRingColor;
  final Color? innerRingColor;
  final Color? arcColor;
  final double outerRingWidth;
  final double innerRingWidth;
  final double arcWidth;
  final double arcLength;
  final double ringSpacing; // Spacing between outer and inner rings
  final double arcSpacing; // Spacing between inner ring and arcs

  const CustomRingWidget({
    super.key,
    this.size = 200,
    this.child,
    this.outerRingColor,
    this.innerRingColor,
    this.arcColor,
    this.outerRingWidth = 8,
    this.innerRingWidth = 6,
    this.arcWidth = 8,
    this.arcLength = 60, // degrees
    this.ringSpacing = 8, // pixels between outer and inner rings
    this.arcSpacing = 6, // pixels between inner ring and arcs
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Custom painted ring
          CustomPaint(
            size: Size(size, size),
            painter: RingPainter(
              outerRingColor: outerRingColor ?? const Color(0xFF664D99),
              innerRingColor: innerRingColor ?? const Color(0xFF332E4D),
              arcColor: arcColor ?? Colors.white,
              outerRingWidth: outerRingWidth,
              innerRingWidth: innerRingWidth,
              arcWidth: arcWidth,
              arcLength: arcLength,
              ringSpacing: ringSpacing,
              arcSpacing: arcSpacing,
            ),
          ),
          // Content inside the ring
          if (child != null) child!,
        ],
      ),
    );
  }
}

class RingPainter extends CustomPainter {
  final Color outerRingColor;
  final Color innerRingColor;
  final Color arcColor;
  final double outerRingWidth;
  final double innerRingWidth;
  final double arcWidth;
  final double arcLength;
  final double ringSpacing;
  final double arcSpacing;

  RingPainter({
    required this.outerRingColor,
    required this.innerRingColor,
    required this.arcColor,
    required this.outerRingWidth,
    required this.innerRingWidth,
    required this.arcWidth,
    required this.arcLength,
    required this.ringSpacing,
    required this.arcSpacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw outer ring
    _drawRing(
      canvas,
      center,
      radius,
      outerRingWidth,
      outerRingColor,
    );

    // Draw inner ring with proper spacing
    final innerRingRadius = radius - outerRingWidth - ringSpacing;
    _drawRing(
      canvas,
      center,
      innerRingRadius,
      innerRingWidth,
      innerRingColor,
    );

    // Draw four white arc segments with proper positioning
    final arcRadius = innerRingRadius - innerRingWidth - arcSpacing;
    _drawArcSegments(
      canvas,
      center,
      arcRadius,
    );
  }

  void _drawRing(
    Canvas canvas,
    Offset center,
    double radius,
    double strokeWidth,
    Color color,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, paint);
  }

  void _drawArcSegments(
    Canvas canvas,
    Offset center,
    double radius,
  ) {
    final paint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = arcWidth
      ..strokeCap = StrokeCap.round;

    // Draw four arcs at cardinal points (top, right, bottom, left)
    final angles = [0, 90, 180, 270]; // degrees

    for (final angle in angles) {
      final startAngle = (angle - arcLength / 2) * math.pi / 180;
      final sweepAngle = arcLength * math.pi / 180;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

// Example usage widget
class RingWithContent extends StatelessWidget {
  final Widget child;
  final double size;
  final Color? backgroundColor;

  const RingWithContent({
    super.key,
    required this.child,
    this.size = 200,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomRingWidget(
      size: size,
      child: Container(
        width: size * 0.6, // 60% of ring size for content area
        height: size * 0.6,
        decoration: BoxDecoration(
          color: backgroundColor ?? Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
  }
}
