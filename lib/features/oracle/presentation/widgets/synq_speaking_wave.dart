import 'dart:math';

import 'package:flutter/material.dart';

class SynqSpeakingWave extends StatefulWidget {
  final bool isSpeaking;
  final double level; // 0.0 to 1.0
  final double size;
  final ImageProvider logo;

  const SynqSpeakingWave({
    super.key,
    required this.isSpeaking,
    required this.logo,
    this.level = 0.5,
    this.size = 300,
  });

  @override
  State<SynqSpeakingWave> createState() => _SynqSpeakingWaveState();
}

class _SynqSpeakingWaveState extends State<SynqSpeakingWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.isSpeaking) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant SynqSpeakingWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpeaking && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isSpeaking && _controller.isAnimating) {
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
    final coreSize = widget.size * 0.44;
    final levelBoost = widget.isSpeaking ? (0.97 + widget.level * 0.06) : 1.0;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Radial bars
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RadialBarsPainter(
                  progress: _controller.value,
                  level: widget.level,
                  isSpeaking: widget.isSpeaking,
                ),
              ),
              // Core sphere with logo
              AnimatedScale(
                scale: levelBoost,
                duration: const Duration(milliseconds: 110),
                curve: Curves.easeOut,
                child: Container(
                  width: coreSize,
                  height: coreSize,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color(0xFF1DE9FF),
                        Color(0xFF7C4DFF),
                        Color(0xFF25104F),
                      ],
                      stops: [0.0, 0.55, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromRGBO(29, 233, 255, 0.50),
                        blurRadius: 28,
                        spreadRadius: 6,
                      ),
                      BoxShadow(
                        color: Color.fromRGBO(124, 77, 255, 0.40),
                        blurRadius: 50,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Image(
                      image: widget.logo,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RadialBarsPainter extends CustomPainter {
  final double progress;
  final double level;
  final bool isSpeaking;

  static const int _barCount = 44;
  static const double _twoPi = 2 * pi;

  const _RadialBarsPainter({
    required this.progress,
    required this.level,
    required this.isSpeaking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = size.width / 2;

    // Core occupies 44% of radius; bars fill from just outside core to near edge
    final coreRadius = radius * 0.44;
    final innerR = coreRadius + radius * 0.03;
    final maxBarLen = radius * 0.52; // extends to ~99% of total radius
    final minBarLen = radius * 0.06;

    // Thicker bars for a more dramatic presence
    final barWidth = (size.width * pi / _barCount * 0.52).clamp(5.0, 14.0);

    final p = progress * _twoPi;

    for (int i = 0; i < _barCount; i++) {
      final angle = (i / _barCount) * _twoPi - pi / 2; // start from top

      double t; // 0–1 normalised bar height
      if (isSpeaking) {
        final barPhase = i / _barCount * _twoPi;
        // Three overlapping sine waves → organic, non-repetitive motion
        final w1 = sin(p * 2.0 + barPhase * 3.1);
        final w2 = sin(p * 3.7 - barPhase * 2.0);
        final w3 = sin(p * 1.3 + barPhase * 4.5);
        final wave = w1 * 0.5 + w2 * 0.3 + w3 * 0.2; // –1 … 1
        // Always at least 25% tall; level boosts amplitude — bars stay prominent
        t = (0.25 + level * 0.60 + wave * 0.35).clamp(0.0, 1.0);
      } else {
        t = 0.0; // idle: bars collapse to minimum
      }

      final barLen = minBarLen + (maxBarLen - minBarLen) * t;
      final sx = cx + cos(angle) * innerR;
      final sy = cy + sin(angle) * innerR;
      final ex = cx + cos(angle) * (innerR + barLen);
      final ey = cy + sin(angle) * (innerR + barLen);

      // Colour shifts blue→purple with height; opacity breathes with t
      final color = Color.lerp(
        const Color(0xFF5568FF),
        const Color(0xFFAB60FF),
        t,
      )!.withValues(alpha: isSpeaking ? (0.60 + t * 0.40) : 0.38);

      canvas.drawLine(
        Offset(sx, sy),
        Offset(ex, ey),
        Paint()
          ..color = color
          ..strokeWidth = barWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RadialBarsPainter old) =>
      old.progress != progress ||
      old.level != level ||
      old.isSpeaking != isSpeaking;
}
