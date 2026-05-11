// lib/features/relapse_report/presentation/pages/relapse_report_screen.dart
//
// RelapseReportScreen — Phase 4
//
// A compassionate, non-judgmental 3-step flow for logging a relapse.
// Tone: Celion's voice — warm, clinical-level grounded, free of shame.
//
// Adapted from reference (Riverpod/go_router/flutter_animate) to GetX +
// manual AnimationController animations.
//
// Step 0: Acknowledgment — "Coming back takes courage."
// Step 1: Location opt-in (anonymous hot zone correlation)
// Step 2: Confirmation — "Logged." + Talk to Celion

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/intelligence_service.dart';
import '../../../../core/services/hot_zone_proximity_monitor.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../routes/app_routes.dart';

class RelapseReportScreen extends StatefulWidget {
  const RelapseReportScreen({super.key});

  @override
  State<RelapseReportScreen> createState() => _RelapseReportScreenState();
}

class _RelapseReportScreenState extends State<RelapseReportScreen>
    with SingleTickerProviderStateMixin {
  bool _shareLocation = false;
  bool _isSubmitting = false;
  int _step = 0; // 0 = acknowledgment, 1 = location opt-in, 2 = confirmation

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  final _hotZoneMonitor = HotZoneProximityMonitor();

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _nextStep(int step) {
    _fadeCtrl.reverse().then((_) {
      setState(() => _step = step);
      _fadeCtrl.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildStep(),
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _AcknowledgmentStep(
          key: const ValueKey('step0'),
          onContinue: () => _nextStep(1),
          onClose: () => Get.back(),
        );
      case 1:
        return _LocationStep(
          key: const ValueKey('step1'),
          shareLocation: _shareLocation,
          onToggle: (val) => setState(() => _shareLocation = val),
          onSubmit: _submit,
          isSubmitting: _isSubmitting,
        );
      case 2:
        return _ConfirmationStep(
          key: const ValueKey('step2'),
          onTalkToCelion: () => Get.toNamed(AppRoutes.celionChat),
          onClose: () => Get.toNamed(AppRoutes.home),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);

    final user = Get.find<FirebaseAuthService>().currentUser;
    if (user == null) {
      setState(() => _isSubmitting = false);
      return;
    }

    try {
      double? lat;
      double? lng;

      if (_shareLocation) {
        final granted = await _hotZoneMonitor.requestPermission();
        if (granted) {
          final position = await _hotZoneMonitor.getCurrentPosition();
          if (position != null) {
            lat = position.latitude;
            lng = position.longitude;
          }
        }
      }

      await Get.find<IntelligenceService>().reportRelapse(
        userId: user.uid,
        timestamp: DateTime.now(),
        lat: lat,
        lng: lng,
      );

      _nextStep(2);
    } catch (_) {
      // Silent fail — don't add friction to an already difficult moment
    } finally {
      setState(() => _isSubmitting = false);
    }
  }
}

// ─── Step 0: Acknowledgment ───────────────────────────────────────────────

class _AcknowledgmentStep extends StatelessWidget {
  final VoidCallback onContinue;
  final VoidCallback onClose;

  const _AcknowledgmentStep({
    super.key,
    required this.onContinue,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onClose,
          child: const Icon(Icons.close, color: AppTheme.textSecondary),
        ),
        const Spacer(),
        Text(
          'Coming back takes courage.',
          style: AppTheme.headingLarge,
        ),
        const SizedBox(height: 20),
        Text(
          'A relapse is not the end of your story. It is part of many people\'s recovery — '
          'and logging it helps Celion protect you better going forward.',
          style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textSecondary, height: 1.7),
        ),
        const SizedBox(height: 16),
        Text(
          'This information stays private. It is never shared with anyone.',
          style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.favIconColor, height: 1.6),
        ),
        const Spacer(),
        const _CrisisResourcesBar(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: onContinue,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPurple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: Text(
              'Log this moment',
              style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Step 1: Location Opt-In ──────────────────────────────────────────────

class _LocationStep extends StatelessWidget {
  final bool shareLocation;
  final ValueChanged<bool> onToggle;
  final VoidCallback onSubmit;
  final bool isSubmitting;

  const _LocationStep({
    super.key,
    required this.shareLocation,
    required this.onToggle,
    required this.onSubmit,
    required this.isSubmitting,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(),
        Text('One optional step.', style: AppTheme.headingLarge),
        const SizedBox(height: 20),
        Text(
          'Sharing your approximate location helps Celion learn which places '
          'carry higher risk — not just for you, but for everyone in recovery.',
          style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textSecondary, height: 1.7),
        ),
        const SizedBox(height: 12),
        Text(
          'Your location is never stored. It is processed once to detect '
          'risk patterns and then permanently discarded.',
          style: AppTheme.caption.copyWith(
              color: AppTheme.favIconColor, height: 1.6),
        ),
        const SizedBox(height: 32),
        GestureDetector(
          onTap: () => onToggle(!shareLocation),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: shareLocation
                    ? AppTheme.accentPurple.withValues(alpha: 0.4)
                    : Colors.white12,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: shareLocation
                      ? AppTheme.accentPurple
                      : AppTheme.textSecondary,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Share approximate location',
                        style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Helps protect others in recovery',
                        style: AppTheme.caption
                            .copyWith(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 26,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    color: shareLocation
                        ? AppTheme.accentPurple
                        : AppTheme.cardColor,
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: shareLocation
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: isSubmitting ? null : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPurple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
              disabledBackgroundColor:
                  AppTheme.accentPurple.withValues(alpha: 0.5),
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    'Done',
                    style: AppTheme.bodyLarge.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ],
    );
  }
}

// ─── Step 2: Confirmation ─────────────────────────────────────────────────

class _ConfirmationStep extends StatelessWidget {
  final VoidCallback onTalkToCelion;
  final VoidCallback onClose;

  const _ConfirmationStep({
    super.key,
    required this.onTalkToCelion,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(),
        Text('Logged.', style: AppTheme.headingLarge),
        const SizedBox(height: 20),
        Text(
          'Celion has recorded this moment and will use it to watch for '
          'early warning signs going forward.',
          style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textSecondary, height: 1.7),
        ),
        const SizedBox(height: 12),
        Text(
          'Recovery is not linear. You are still here. That matters.',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.accentPurple,
            height: 1.6,
            fontStyle: FontStyle.italic,
          ),
        ),
        const Spacer(),
        const _CrisisResourcesBar(),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: onTalkToCelion,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPurple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: Text(
              'Talk to Celion now',
              style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: onClose,
            child: Text(
              'Return home',
              style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Crisis Resources Bar ─────────────────────────────────────────────────

class _CrisisResourcesBar extends StatelessWidget {
  const _CrisisResourcesBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'If you\'re in crisis',
            style: AppTheme.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _ResourceChip(
                label: '988 Crisis Line',
                icon: Icons.phone_outlined,
                onTap: () => launchUrl(Uri.parse('tel:988')),
              ),
              const SizedBox(width: 10),
              _ResourceChip(
                label: 'SAMHSA 1-800-662-4357',
                icon: Icons.support_agent_outlined,
                onTap: () => launchUrl(Uri.parse('tel:18006624357')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResourceChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ResourceChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: AppTheme.accentPurple),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  style: AppTheme.caption.copyWith(
                      fontSize: 10, color: AppTheme.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
