import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/widgets/custom_card.dart';
import 'package:sober_synq/core/widgets/glass_ring.dart';

enum StepStatus { completed, inProgress, notStarted }

class StepItem {
  final int number;
  final String title;
  final String subtitle;
  final StepStatus status;
  final double progress; // 0–1 (for card mini progress)
  final bool isStep4;

  const StepItem({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.status,
    this.progress = 0,
    this.isStep4 = false,
  });
}

class Step4Section {
  final String label;
  final int completed;
  final int total;

  const Step4Section({
    required this.label,
    required this.completed,
    required this.total,
  });

  double get progress => total == 0 ? 0 : completed / total;
}

class TwelveStepAlchemyPage extends StatefulWidget {
  const TwelveStepAlchemyPage({super.key});

  @override
  State<TwelveStepAlchemyPage> createState() => _TwelveStepAlchemyPageState();
}

class _TwelveStepAlchemyPageState extends State<TwelveStepAlchemyPage> {
  bool _step4Expanded = true;

  // Pretend data – wire these to your backend / Milestone Vault later.
  final double _overallProgress = 0.25; // 25%
  final int _completedSteps = 3;

  final String _resumeLabel =
      'Step 4 — Question 12: "What relationship did your parents have with each other?"';

  // Placeholder – later load from onboarding profile.
  final String _primaryAddictionLabel = 'Alcohol';

  late final List<StepItem> _steps = [
    const StepItem(
      number: 1,
      title: 'Powerlessness & Unmanageability',
      subtitle: 'We admitted we were powerless over our addiction…',
      status: StepStatus.completed,
      progress: 1.0,
    ),
    const StepItem(
      number: 2,
      title: 'Belief in Higher Power',
      subtitle: 'Came to believe that a Power greater than ourselves…',
      status: StepStatus.completed,
      progress: 1.0,
    ),
    const StepItem(
      number: 3,
      title: 'Decision to Turn Over Will',
      subtitle: 'Made a decision to turn our will and our lives…',
      status: StepStatus.completed,
      progress: 1.0,
    ),
    const StepItem(
      number: 4,
      title: 'Searching & Fearless Inventory',
      subtitle: 'Made a searching and fearless moral inventory of ourselves…',
      status: StepStatus.inProgress,
      progress: 0.12,
      isStep4: true,
    ),
    const StepItem(
      number: 5,
      title: 'Admit Exact Nature of Wrongs',
      subtitle: 'Admitted the exact nature of our wrongs…',
      status: StepStatus.notStarted,
    ),
    const StepItem(
      number: 6,
      title: 'Entirely Ready for Change',
      subtitle: 'Were entirely ready to have our patterns removed…',
      status: StepStatus.notStarted,
    ),
    // Add 7–12 here as needed
  ];

  final List<Step4Section> _step4Sections = const [
    Step4Section(label: 'Childhood', completed: 12, total: 36),
    Step4Section(label: 'Adolescence', completed: 0, total: 32),
    Step4Section(label: 'Adulthood', completed: 0, total: 105),
  ];

  // ----------------- ACTION HANDLERS (stubbed) -----------------
  void _onExportPressed() {
    // TODO: connect to export engine / modal sheet
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF050816).withOpacity(0.96),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(
                'Export Your Work',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Export completed steps (with optional AI reflections) '
                'to share with your sponsor, therapist, or peers.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 12),
              _exportOption(
                title: 'Export Current Step',
                subtitle: 'Download only the step you are viewing.',
                onTap: () {
                  // TODO
                  Navigator.pop(context);
                },
              ),
              _exportOption(
                title: 'Export All Completed Steps',
                subtitle:
                    'Includes all completed steps with answers and insights.',
                onTap: () {
                  // TODO
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.shield_moon_outlined,
                    size: 18,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sponsor Mode – hide AI reflections in the export.',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                  ),
                  Switch(
                    value: true,
                    onChanged: (v) {
                      // TODO: toggle sponsor mode
                    },
                    activeColor: Colors.deepPurpleAccent,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Format',
                style: AppTheme.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: [
                  _pill('PDF'),
                  _pill('Word (.docx)'),
                  _pill('Text (.txt)'),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Exports follow SOBERSYNQ_STEP[#]_[UserID]_[YYYY-MM-DD] '
                'and are downloadable on all devices.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.78),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurpleAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    // TODO: perform export
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Generate Export',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _exportOption({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              size: 20,
              color: Colors.white.withOpacity(0.9),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.75),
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

  Widget _pill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.45)),
        color: Colors.white.withOpacity(0.04),
      ),
      child: Text(
        label,
        style: AppTheme.bodyMedium.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _onContinueJourney() {
    // TODO: Go to current step / resume flow
    // Should route to the next unanswered question per AC 1.4 & 4.3.
  }

  void _onOpenStep(StepItem step) {
    // TODO: route into per-step question engine
  }

  // ----------------- UI -----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _hero(),
                      const SizedBox(height: 14),
                      _featureHighlightsCard(), // <- maps the 7 features
                      const SizedBox(height: 18),
                      _overallProgressCard(),
                      const SizedBox(height: 10),
                      _privacyNote(),
                      const SizedBox(height: 8),
                      _autoSaveNote(),
                      const SizedBox(height: 16),
                      ..._steps.map(_buildStepCard),
                      const SizedBox(height: 24),
                      _continueButton(),
                      const SizedBox(height: 24),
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

  // ---------- HEADER ----------
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: Get.back,
            child: GlassRing(
              stroke: 0.8,
              size: 40,
              child: const Icon(
                Icons.arrow_back,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '12-Step Alchemy',
                  style: AppTheme.headingMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  'Transform with honesty and care',
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: 12,
                    color: AppTheme.textPrimary.withValues(alpha: 0.9),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _onExportPressed,
            child: GlassRing(
              stroke: 0.8,
              size: 40,
              child: const Icon(
                Icons.download_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- HERO ----------
  Widget _hero() {
    return Column(
      children: [
        const SizedBox(height: 4),
        GlassRing(
          stroke: 1.4,
          size: 84,
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Color(0xFFB385FF),
                  Color(0xFF7B5CFF),
                  Color(0xFF4C3EE3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Your Sacred Journey',
          style: AppTheme.headingMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'One question at a time — depth over speed.',
          style: AppTheme.bodyMedium.copyWith(
            fontSize: 13,
            color: AppTheme.textPrimary.withValues(alpha: 0.9),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_fix_high_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'AI Sober Companion Active',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Focus: $_primaryAddictionLabel',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- FEATURE HIGHLIGHTS (maps to 1–7) ----------
  Widget _featureHighlightsCard() {
    return CustomCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Workbook Highlights',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            _featureRow(
              'Guided 12-Step journey',
              'Move through all 12 Steps with clear progress and step navigation.',
            ),
            _featureRow(
              'Deep Step 4 inventory',
              '173 questions across Childhood, Adolescence, and Adulthood.',
            ),
            _featureRow(
              'AI Sober Companion',
              'Compassionate, recovery-focused reflections after each answer.',
            ),
            _featureRow(
              'Auto-save & resume',
              'Your work saves as you type so you can pause anytime.',
            ),
            _featureRow(
              'Export your work',
              'Download PDF, Word, or Text, with optional AI insights.',
            ),
            _featureRow(
              'Substance-neutral language',
              'All statements adapt to your chosen addiction.',
            ),
            _featureRow(
              'Secure Milestone Vault',
              'End-to-end encrypted storage with full delete control.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureRow(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: Color(0xFFE7B5FF),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: 11.2,
                    color: Colors.white.withOpacity(0.78),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- OVERALL PROGRESS ----------
  Widget _overallProgressCard() {
    return CustomCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Overall Progress',
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                const Spacer(),
                Text(
                  '${(_overallProgress * 100).round()}%',
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: const Color(0xFFE7B5FF),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _progressBar(_overallProgress, height: 7),
            const SizedBox(height: 6),
            Text(
              '$_completedSteps of 12 steps completed',
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12,
                color: Colors.white.withOpacity(0.75),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withOpacity(0.04),
                border: Border.all(color: Colors.white.withOpacity(0.16)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFBC8CFF), Color(0xFF7C5BFF)],
                      ),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resume where you left off',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _resumeLabel,
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: _onContinueJourney,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.white.withOpacity(0.08),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Continue',
                            style: AppTheme.bodyMedium.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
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

  Widget _progressBar(double value, {double height = 6}) {
    value = value.clamp(0, 1);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withOpacity(0.08),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: constraints.maxWidth * value,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFDA9FFF),
                    Color(0xFF9F7CFF),
                    Color(0xFF5F4BFF),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------- PRIVACY NOTE ----------
  Widget _privacyNote() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.shield_outlined, size: 18, color: Colors.white70),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Your answers are stored in your encrypted Milestone Vault. '
            'You can export or permanently delete this work at any time.',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 12,
              color: Colors.white.withOpacity(0.78),
            ),
          ),
        ),
      ],
    );
  }

  Widget _autoSaveNote() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.sync_rounded, size: 18, color: Colors.white70),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Auto-save is on. Progress bars and completion markers update in real-time.',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 12,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- STEP CARDS ----------
  Widget _buildStepCard(StepItem step) {
    if (step.isStep4) {
      return _buildStep4Card(step);
    }

    final Color statusColor;
    final String statusLabel;

    switch (step.status) {
      case StepStatus.completed:
        statusColor = const Color(0xFF4CAF50);
        statusLabel = 'Completed';
        break;
      case StepStatus.inProgress:
        statusColor = const Color(0xFFFFC107);
        statusLabel = 'In Progress';
        break;
      case StepStatus.notStarted:
        statusColor = Colors.white.withOpacity(0.6);
        statusLabel = 'Not Started';
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => _onOpenStep(step),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.18), width: 1),
          ),
          child: CustomCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stepCircle(step.number, step.status),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Step ${step.number}',
                              style: AppTheme.bodyMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                step.title,
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 11,
                                  color: Colors.white.withOpacity(0.78),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: statusColor.withOpacity(0.08),
                              ),
                              child: Text(
                                statusLabel,
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          step.subtitle,
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.8),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        if (step.status != StepStatus.notStarted)
                          _progressBar(step.progress, height: 5),
                        if (step.status == StepStatus.completed)
                          Align(
                            alignment: Alignment.bottomRight,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 0),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _onOpenStep(step),
                              child: Text(
                                'Review Answers',
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 11.5,
                                  color: Colors.white.withOpacity(0.9),
                                  decoration: TextDecoration.underline,
                                ),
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
        ),
      ),
    );
  }

  Widget _stepCircle(int number, StepStatus status) {
    IconData? icon;
    if (status == StepStatus.completed) {
      icon = Icons.check_rounded;
    } else if (status == StepStatus.inProgress) {
      icon = Icons.edit_rounded;
    }

    return Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFB88CFF), Color(0xFF6A4FFF)],
        ),
      ),
      child: Center(
        child: icon != null
            ? Icon(icon, size: 18, color: Colors.white)
            : Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }

  // ---------- STEP 4 SPECIAL CARD ----------
  Widget _buildStep4Card(StepItem step) {
    final overallProgress = step.progress;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _step4Expanded = !_step4Expanded),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.22), width: 1),
          ),
          child: CustomCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _stepCircle(step.number, StepStatus.inProgress),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Step ${step.number}',
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    step.title,
                                    style: AppTheme.bodyMedium.copyWith(
                                      fontSize: 11,
                                      color: Colors.white.withOpacity(0.78),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: const Color(
                                      0xFFFFC107,
                                    ).withOpacity(0.08),
                                  ),
                                  child: Text(
                                    'In Progress',
                                    style: AppTheme.bodyMedium.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFFFC107),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.subtitle,
                              style: AppTheme.bodyMedium.copyWith(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.85),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '173-question moral inventory split into '
                              'Childhood, Adolescence, and Adulthood.',
                              style: AppTheme.bodyMedium.copyWith(
                                fontSize: 11,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _step4Expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Overall Step 4 Progress',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 11.5,
                      color: Colors.white.withOpacity(0.78),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _progressBar(overallProgress, height: 5),
                  const SizedBox(height: 4),
                  Text(
                    '${(overallProgress * 100).round()}% of inventory complete',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.72),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_step4Expanded) _step4SectionsView(),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => _onOpenStep(step),
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Continue Step 4',
                            style: AppTheme.bodyMedium.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _step4SectionsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sections',
          style: AppTheme.bodyMedium.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Column(
          children: _step4Sections.map((s) {
            final double progress = s.progress;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      s.label,
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 11.5,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _progressBar(progress, height: 4)),
                  const SizedBox(width: 8),
                  Text(
                    '${s.completed}/${s.total}',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.74),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          'Next Question: "Describe the emotional environment of your childhood home."',
          style: AppTheme.bodyMedium.copyWith(
            fontSize: 11.5,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  // ---------- CONTINUE BUTTON ----------
  Widget _continueButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.play_arrow_rounded, size: 20),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7B5BFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: _onContinueJourney,
        label: const Text(
          'Continue Journey',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }
}
