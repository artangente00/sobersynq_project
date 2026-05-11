import 'dart:math' as math;
import 'package:flutter/material.dart';

class FlowingBorder extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final double strokeWidth;
  final List<Color> colors;
  final Duration duration;
  final Color glowColor;
  final EdgeInsetsGeometry padding;

  const FlowingBorder({
    super.key,
    required this.child,
    required this.colors,
    this.borderRadius = 16,
    this.strokeWidth = 1.6,
    this.duration = const Duration(milliseconds: 2200),
    this.glowColor = Colors.transparent,
    this.padding = const EdgeInsets.all(1.6),
  });

  @override
  State<FlowingBorder> createState() => _FlowingBorderState();
}

class _FlowingBorderState extends State<FlowingBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void didUpdateWidget(covariant FlowingBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller
        ..duration = widget.duration
        ..reset()
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _FlowingBorderPainter(
            t: _controller.value,
            radius: widget.borderRadius,
            strokeWidth: widget.strokeWidth,
            colors: widget.colors,
            glowColor: widget.glowColor,
          ),
          child: Padding(
            padding: widget.padding,
            child: ClipRRect(
              borderRadius: radius,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _FlowingBorderPainter extends CustomPainter {
  final double t;
  final double radius;
  final double strokeWidth;
  final List<Color> colors;
  final Color glowColor;

  const _FlowingBorderPainter({
    required this.t,
    required this.radius,
    required this.strokeWidth,
    required this.colors,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth * 0.5),
      Radius.circular(radius),
    );

    final shader = SweepGradient(
      colors: [
        ...colors,
        colors.first,
      ],
      stops: List<double>.generate(
        colors.length + 1,
        (i) => i / colors.length,
      ),
      transform: GradientRotation(2 * math.pi * t),
    ).createShader(rect);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = shader;

    if (glowColor != Colors.transparent) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = shader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      canvas.drawRRect(rrect, glowPaint);
    }

    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _FlowingBorderPainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.colors != colors;
  }
}

