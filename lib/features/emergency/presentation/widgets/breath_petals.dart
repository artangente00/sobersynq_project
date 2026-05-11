import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

class BreathPetals extends StatelessWidget {
  final double petalSize;
  final double separation;
  final double canvasSize;
  final double rotationOffsetDeg;
  final double opacityFactor;

  final double ghostSize;
  final double ghostBlur;
  final double ghostOpacity;

  const BreathPetals({
    super.key,
    required this.petalSize,
    required this.separation,
    this.canvasSize = 220,
    this.rotationOffsetDeg = 0,
    this.opacityFactor = 1,
    this.ghostSize = 0,
    this.ghostBlur = 0,
    this.ghostOpacity = 0,
  });

  static const Color _gradientStart = Color(0xFF75F3FF);
  static const Color _gradientEnd = Color(0xFF1BA6FF);

  static const int _numberOfPetals = 4;
  static const double _bigAngleDeg = 360 / _numberOfPetals;
  static const double _smallAngleDeg = _bigAngleDeg / 2;

  @override
  Widget build(BuildContext context) {
    final t = separation.clamp(0.0, 1.0);
    final rotationDeg = lerpDouble(-_smallAngleDeg, _bigAngleDeg, t) ?? _bigAngleDeg;

    return Opacity(
      opacity: opacityFactor.clamp(0.0, 1.0),
      child: Transform.rotate(
        angle: (rotationDeg + rotationOffsetDeg) * (math.pi / 180.0),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (ghostOpacity > 0 && ghostSize > 0)
              Opacity(
                opacity: ghostOpacity.clamp(0.0, 1.0),
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: ghostBlur,
                    sigmaY: ghostBlur,
                  ),
                  child: _PetalsPaint(
                    canvasSize: canvasSize,
                    size: ghostSize,
                    separation: t,
                    gradientStart: _gradientStart,
                    gradientEnd: _gradientEnd,
                    useScreenBlend: true,
                  ),
                ),
              ),

            // Mask layer helps stabilize perceived color/alpha during transitions.
            _PetalsPaint(
              canvasSize: canvasSize,
              size: petalSize,
              separation: t,
              gradientStart: Colors.black,
              gradientEnd: Colors.black,
              useScreenBlend: false,
            ),

            _PetalsPaint(
              canvasSize: canvasSize,
              size: petalSize,
              separation: t,
              gradientStart: _gradientStart,
              gradientEnd: _gradientEnd,
              useScreenBlend: true,
            ),
            Opacity(
              opacity: (0.6 + 0.2 * t).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: _smallAngleDeg * (math.pi / 180.0),
                child: _PetalsPaint(
                  canvasSize: canvasSize,
                  size: petalSize,
                  separation: t,
                  gradientStart: _gradientStart,
                  gradientEnd: _gradientEnd,
                  useScreenBlend: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetalsPaint extends StatelessWidget {
  final double size;
  final double separation;
  final Color gradientStart;
  final Color gradientEnd;
  final bool useScreenBlend;
  final double canvasSize;

  const _PetalsPaint({
    required this.size,
    required this.separation,
    required this.gradientStart,
    required this.gradientEnd,
    required this.useScreenBlend,
    required this.canvasSize,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: canvasSize,
      child: CustomPaint(
        painter: _PetalsPainter(
          petalSize: size,
          separation: separation,
          gradientStart: gradientStart,
          gradientEnd: gradientEnd,
          useScreenBlend: useScreenBlend,
        ),
      ),
    );
  }
}

class _PetalsPainter extends CustomPainter {
  final double petalSize;
  final double separation;
  final Color gradientStart;
  final Color gradientEnd;
  final bool useScreenBlend;

  static const int _numberOfPetals = 4;

  const _PetalsPainter({
    required this.petalSize,
    required this.separation,
    required this.gradientStart,
    required this.gradientEnd,
    required this.useScreenBlend,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;

    final paint = Paint()..blendMode = useScreenBlend ? BlendMode.screen : BlendMode.srcOver;

    // Similar to the SwiftUI version: offset the circle outwards (but smoothly).
    final offsetX = petalSize * 0.5 * separation.clamp(0.0, 1.0);
    final radius = petalSize / 2.0;

    // In the SwiftUI implementation, the gradient is NOT rotated; only the mask is rotated.
    // To mimic that, we rotate to apply the clip, then counter-rotate before drawing the
    // gradient so its orientation stays fixed.
    final shader = LinearGradient(
      colors: [gradientStart, gradientEnd],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(rect);
    paint.shader = shader;

    // Isolate blending so "screen" doesn't affect the rest of the overlay.
    canvas.saveLayer(rect, Paint());
    for (var index = 0; index < _numberOfPetals; index++) {
      final angle = (2 * math.pi / _numberOfPetals) * index;

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.translate(-center.dx, -center.dy);

      final circlePath = Path()
        ..addOval(
          Rect.fromCircle(
            center: Offset(center.dx + offsetX, center.dy),
            radius: radius,
          ),
        );
      canvas.clipPath(circlePath);

      // Counter-rotate so the gradient doesn't rotate with the clip.
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-angle);
      canvas.translate(-center.dx, -center.dy);

      canvas.drawRect(rect, paint);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PetalsPainter oldDelegate) {
    return oldDelegate.petalSize != petalSize ||
        oldDelegate.separation != separation ||
        oldDelegate.gradientStart != gradientStart ||
        oldDelegate.gradientEnd != gradientEnd ||
        oldDelegate.useScreenBlend != useScreenBlend;
  }
}
