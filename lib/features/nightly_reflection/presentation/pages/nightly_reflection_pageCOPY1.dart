// lib/features/nightly_reflection/presentation/pages/nightly_reflection_page.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/theme/app_theme.dart';

class NightlyReflectionPage extends StatelessWidget {
  const NightlyReflectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeroCard(),
                      const SizedBox(height: 24),
                      _buildInfoSection(),
                      const SizedBox(height: 24),
                      _buildKeyPoints(),
                      const SizedBox(height: 32),
                      _buildPrimaryButton(context),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────── HEADER ─────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: Get.back,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.arrow_back,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Nightly Reflection',
                  textAlign: TextAlign.center,
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'End your day with calm, honest check-in',
                  textAlign: TextAlign.center,
                  style: AppTheme.caption.copyWith(
                    fontSize: 11,
                    color: AppTheme.textSecondary.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 40), // keeps title centered vs back icon
        ],
      ),
    );
  }

  // ─────────────── HERO CARD ───────────────

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF463C25).withValues(alpha: 0.6),
          width: 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.surfaceColor.withValues(alpha: 0.85),
            AppTheme.surfaceColor.withValues(alpha: 0.45),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFB39DDB), Color(0xFF7E57C2)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFB39DDB).withValues(alpha: 0.55),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.nights_stay_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nightly Accountability Gateway',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'A calm, private 7-question check-in to unwind your day and stay aligned with your recovery.',
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── INFO SECTION ─────────────

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.black.withValues(alpha: 0.18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Why this matters',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Use this nightly space to reflect on your day, notice where you struggled, release stress, and go to sleep with a clearer mind.',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 13,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── KEY POINTS GRID ─────────────

  Widget _buildKeyPoints() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What you can expect',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        _KeyPointRow(
          icon: Icons.mic_rounded,
          title: 'Voice or Text',
          body:
              'Answer each question by speaking or typing — you can switch anytime.',
        ),
        const SizedBox(height: 10),
        _KeyPointRow(
          icon: Icons.lock_rounded,
          title: 'Private & Encrypted',
          body:
              'Your reflections are stored in the Memory Archive and can be deleted whenever you choose.',
        ),
        const SizedBox(height: 10),
        _KeyPointRow(
          icon: Icons.bedtime_rounded,
          title: 'Sleep with a Clear Mind',
          body:
              'Gently review where you struggled, what you’re letting go of, and what support you need tonight.',
        ),
      ],
    );
  }

  // ───────────── PRIMARY CTA BUTTON ─────────────

  Widget _buildPrimaryButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accentPurple, // using existing accent color
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        onPressed: () {
          // TODO: hook into your nightly flow (start / resume session)
          // e.g. Get.toNamed(AppRoutes.nightlyReflectionFlow);
        },
        child: Text(
          'Begin Tonight’s Reflection',
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ───────────────── SMALL HELPER ROW ─────────────────

class _KeyPointRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _KeyPointRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.accentPurple.withValues(alpha: 0.18),
          ),
          child: Icon(icon, size: 18, color: AppTheme.accentPurple),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 12,
                  height: 1.4,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
