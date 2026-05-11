import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import '../../models/user_credits.dart';

class ScholarshipSuccessScreen extends StatefulWidget {
  const ScholarshipSuccessScreen({super.key});

  @override
  State<ScholarshipSuccessScreen> createState() =>
      _ScholarshipSuccessScreenState();
}

class _ScholarshipSuccessScreenState extends State<ScholarshipSuccessScreen> {
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    _confetti.play();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = (Get.arguments as Map?) ?? const {};
    final hoursAwarded = (args['hoursAwarded'] as num?)?.toInt();
    final credits = args['credits'] as UserCredits?;

    final expiresAt = credits?.expiresAt;
    final expiresText = expiresAt == null
        ? '—'
        : '${expiresAt.month}/${expiresAt.day}/${expiresAt.year} ${expiresAt.hour.toString().padLeft(2, '0')}:${expiresAt.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF064E3B), Color(0xFF0F172A)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                emissionFrequency: 0.04,
                numberOfParticles: 20,
                gravity: 0.35,
                colors: const [
                  Color(0xFF00E5FF),
                  Color(0xFFA78BFA),
                  Color(0xFFEC4899),
                  Color(0xFF34D399),
                ],
                createParticlePath: _starPath,
              ),
              Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Column(
                  children: [
                    SizedBox(height: UiScale.s(24)),
                    Icon(
                      Icons.verified,
                      color: const Color(0xFF34D399),
                      size: UiScale.s(72),
                    ),
                    SizedBox(height: UiScale.s(12)),
                    Text(
                      'Success!',
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: UiScale.s(36),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: UiScale.s(8)),
                    Text(
                      hoursAwarded == null
                          ? 'You earned scholarship credits.'
                          : 'You earned $hoursAwarded hour(s) of credits.',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.92),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: UiScale.s(10)),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(UiScale.s(16)),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(UiScale.s(16)),
                        color: Colors.white.withOpacity(0.06),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.12),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Expiration',
                            style: AppTheme.bodyMedium.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: UiScale.s(6)),
                          Text(
                            expiresText,
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: UiScale.s(54),
                      child: ElevatedButton(
                        onPressed: () =>
                            Get.offNamed(AppRoutes.scholarshipHome),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(UiScale.s(14)),
                          ),
                        ),
                        child: Text(
                          'Back to Scholarship',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: UiScale.s(10)),
                    TextButton(
                      onPressed: () => Get.offNamed(AppRoutes.home),
                      child: Text(
                        'Return Home',
                        style: AppTheme.bodyMedium.copyWith(
                          color: Colors.white70,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Path _starPath(Size size) {
    final path = Path();
    final r = math.min(size.width, size.height) / 2;
    final c = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 10; i++) {
      final isEven = i % 2 == 0;
      final radius = isEven ? r : r / 2.4;
      final angle = (math.pi / 5) * i - math.pi / 2;
      final p = Offset(
        c.dx + radius * math.cos(angle),
        c.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }
}
