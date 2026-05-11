import 'dart:math';
import 'package:flutter/material.dart';

class SpeechWaveform extends StatefulWidget {
  final double width;
  final double height;
  final double level; // 0..1 amplitude
  final bool isActive;
  const SpeechWaveform({super.key, required this.width, required this.height, required this.level, required this.isActive});

  @override
  State<SpeechWaveform> createState() => _SpeechWaveformState();
}

class _SpeechWaveformState extends State<SpeechWaveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant SpeechWaveform oldWidget) {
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
        return CustomPaint(
          size: Size(widget.width, widget.height),
          painter: _WaveformPainter(
            progress: _controller.value,
            level: widget.level,
            isActive: widget.isActive,
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  final double level;
  final bool isActive;
  _WaveformPainter({required this.progress, required this.level, required this.isActive});

  @override
  void paint(Canvas canvas, Size size) {
    if (!isActive) return;
    final paint = Paint()
      ..color = const Color(0xFF7B6BFF).withOpacity(0.8)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width / 80;

    final int bars = 24;
    final double barWidth = size.width / bars;
    for (int i = 0; i < bars; i++) {
      final double phaseOffset = i * 0.35;
      final double pulse = 0.5 + 0.5 * sin((progress * 2 * pi * 1.6) + phaseOffset);
      final double amp = (0.2 + 0.8 * level) * pulse;
      final double barHeight = (size.height * 0.2) + amp * (size.height * 0.8);
      final double x = i * barWidth + barWidth / 2;
      final double yMid = size.height / 2;
      canvas.drawLine(Offset(x, yMid - barHeight / 2), Offset(x, yMid + barHeight / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.level != level ||
        oldDelegate.isActive != isActive;
  }
}
