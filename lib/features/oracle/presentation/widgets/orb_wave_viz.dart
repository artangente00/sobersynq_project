import 'dart:math';
import 'package:flutter/material.dart';

class OrbWaveViz extends StatefulWidget {
  final double size;
  final bool isActive;
  final double level; // 0..1 speech level for reactive bars
  const OrbWaveViz({
    super.key,
    required this.size,
    required this.isActive,
    this.level = 0.0,
  });

  @override
  State<OrbWaveViz> createState() => _OrbWaveVizState();
}

class _OrbWaveVizState extends State<OrbWaveViz>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  // Moderate bar count for smoothness without lag.
  final int _barCount = 56;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    if (widget.isActive) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant OrbWaveViz oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat();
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
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: widget.isActive ? 1 : 0,
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _RadialBarsPainter(
                progress: _controller.value,
                barCount: _barCount,
                isActive: widget.isActive,
                level: widget.level,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RadialBarsPainter extends CustomPainter {
  final double progress;
  final int barCount;
  final bool isActive;
  final double level;
  final List<double> _angles;
  _RadialBarsPainter({
    required this.progress,
    required this.barCount,
    required this.isActive,
    required this.level,
  }) : _angles = List<double>.generate(
         barCount,
         (i) => (2 * pi / barCount) * i,
         growable: false,
       );

  @override
  void paint(Canvas canvas, Size size) {
    if (!isActive) return;
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    const Color baseColor = Color(0xFF8D70FF); // brighter violet-blue
    final barPaintBase = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.6
      ..style = PaintingStyle.stroke;
    final glowPaintBase = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    final double phase = progress % 1.0;
    final double breath =
        0.6 + 0.4 * sin(phase * 2 * pi - pi / 2); // smooth in/out, min > 0
    final double levelDrive = max(level, 0.15); // keep motion when quiet
    final double envelope = (0.3 + 0.7 * breath * levelDrive).clamp(0.0, 1.0);

    final double ringRadius = radius * 0.56; // pull bars closer to icon
    final double baseLen = radius * (0.14 + 0.16 * envelope);
    final double waveAmp = radius * (0.28 + 0.18 * envelope);

    // Full ring of bars, even when quiet.
    final double levelBoost = (0.35 + 0.65 * level).clamp(0.0, 1.0);

    for (int i = 0; i < barCount; i++) {
      final double angle = _angles[i];
      final double offsetPhase = i * 0.15;
      final double syllablePulse =
          0.5 + 0.5 * sin((phase * 2 * pi * 2.0) + offsetPhase * 1.2);
      final double slowBed =
          0.5 + 0.5 * sin((phase * 2 * pi * 0.6) + offsetPhase * 0.4);
      final double jitter =
          0.15 *
          sin(
            (phase * 2 * pi * 3.0) + offsetPhase * 2.5,
          ); // micro noise per bar
      final double intensity =
          (0.2 +
                  0.8 *
                      envelope *
                      (0.5 * syllablePulse + 0.4 * slowBed + 0.1 * jitter))
              .clamp(0.0, 1.0);

      final double barLen = baseLen + waveAmp * intensity;
      final Offset inner = Offset(
        center.dx + ringRadius * cos(angle),
        center.dy + ringRadius * sin(angle),
      );
      final Offset outer = Offset(
        center.dx + (ringRadius + barLen) * cos(angle),
        center.dy + (ringRadius + barLen) * sin(angle),
      );

      final double finalIntensity = (intensity * levelBoost).clamp(0.0, 1.0);
      final Color barColor = baseColor.withOpacity(0.3 + 0.7 * finalIntensity);
      final Color glowColor = baseColor.withOpacity(
        0.18 + 0.32 * finalIntensity,
      );
      final barPaint = barPaintBase..color = barColor;
      final glowPaint = glowPaintBase..color = glowColor;
      canvas.drawLine(inner, outer, glowPaint);
      canvas.drawLine(inner, outer, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadialBarsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isActive != isActive ||
        oldDelegate.barCount != barCount ||
        oldDelegate.level != level;
  }
}
