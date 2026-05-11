import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/countdown_controller.dart';

class MilestoneConfettiOverlay extends StatelessWidget {
  final CountdownController controller;

  const MilestoneConfettiOverlay({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // If no milestone to celebrate, render nothing
      if (!controller.showMilestoneConfetti.value) {
        return const SizedBox.shrink();
      }

      return Positioned.fill(
        child: IgnorePointer(
          child: _SimpleCelebration(onFinish: controller.markConfettiShown),
        ),
      );
    });
  }
}

class _SimpleCelebration extends StatefulWidget {
  final VoidCallback onFinish;

  const _SimpleCelebration({required this.onFinish});

  @override
  State<_SimpleCelebration> createState() => _SimpleCelebrationState();
}

class _SimpleCelebrationState extends State<_SimpleCelebration> {
  double _opacity = 1.0;

  @override
  void initState() {
    super.initState();

    // Show for ~1.2s, then fade out and notify controller
    Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _opacity = 0);

      Timer(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        widget.onFinish();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _opacity,
      duration: const Duration(milliseconds: 500),
      child: Container(
        color: Colors.black.withOpacity(0.35),
        child: Stack(
          children: [
            // Little "confetti" sparkles
            ...List.generate(24, (i) {
              final dx = (i * 37) % 100;
              final dy = (i * 59) % 100;
              return Align(
                alignment: Alignment((dx - 50) / 50, (dy - 50) / 50),
                child: Icon(
                  Icons.auto_awesome,
                  color: Colors.amberAccent.withOpacity(0.9),
                  size: 20 + (i % 4) * 6,
                ),
              );
            }),

            // Center celebration message
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.celebration, size: 72, color: Colors.amberAccent),
                  SizedBox(height: 8),
                  Text(
                    'Milestone unlocked!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
