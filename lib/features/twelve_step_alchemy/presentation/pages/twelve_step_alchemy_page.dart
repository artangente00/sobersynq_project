// =============================================================================
// FILE: lib/features/twelve_step_alchemy/pages/twelve_step_alchemy_page.dart
// INTEGRATED WITH SUBSCRIPTION SUPPORT
// =============================================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:sober_synq/core/models/celion_models.dart';
import 'package:sober_synq/core/services/config_service.dart';
import 'package:sober_synq/core/services/grok_service.dart';
import 'package:sober_synq/features/celion_chat/presentation/controllers/celion_chat_controller.dart';
import 'package:sober_synq/core/utils/grok_consent_helper.dart';

// ✅ Import subscription services
import 'package:sober_synq/features/subscription/services/subscription_manager.dart';
import 'package:sober_synq/features/subscription/services/iap_service.dart';
import 'package:sober_synq/features/subscription/screens/paywall_screen.dart';
import 'package:sober_synq/features/subscription/models/subscription_models.dart';

// ✅ Import 12 Step services
import '../controllers/twelve_step_alchemy_controller.dart';
import '../../services/twelve_step_subscription_service.dart';
import 'all_steps_questions.dart';
import 'step_question_page.dart';
import 'step4_question_page_updated.dart';

/// When true, hub "Chat with Celion" has no free-tier message cap (no paywall).
const bool _twelveStepHubCelionChatUnlimited = true;

enum StepStatus { completed, inProgress, notStarted }

class StepItem {
  final int number;
  final String title;
  final String subtitle;
  final StepStatus status;
  final double progress;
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

int _celionQuickReplyStepNumber(List<StepItem> steps) {
  if (steps.isEmpty) return 1;
  final inProgress = steps
      .where((s) => s.status == StepStatus.inProgress)
      .map((s) => s.number)
      .toList()
    ..sort();
  if (inProgress.isNotEmpty) return inProgress.first;
  final notCompleted = steps
      .where((s) => s.status != StepStatus.completed)
      .map((s) => s.number)
      .toList()
    ..sort();
  if (notCompleted.isNotEmpty) return notCompleted.first;
  return 12;
}

List<String> _celionQuickReplySecondaryTertiary(int step) {
  final s = step.clamp(1, 12);
  return switch (s) {
    1 => ["I'm struggling with powerlessness", "What does unmanageability mean for me?"],
    2 => ["I'm not sure about a Higher Power", "How do I find hope today?"],
    3 => ["I'm afraid to turn my will over", "What does surrender look like for me?"],
    4 => ["The inventory feels overwhelming", "How do I write my fourth step honestly?"],
    5 => ["I'm scared to share my inventory", "How do I know what to admit?"],
    6 => ["I'm willing but don't know how to change", "What does being 'entirely ready' mean?"],
    7 => ["I can't let go of my defects", "How do I ask my Higher Power for help?"],
    8 => ["I'm anxious about my amends list", "Who should I approach first?"],
    9 => ["I'm scared to make direct amends", "What if they won't forgive me?"],
    10 => ["I keep catching new resentments", "How do I practice a daily tenth step?"],
    11 => ["I'm not sure how to deepen conscious contact", "How do I listen for guidance?"],
    12 => ["How do I carry this message when I'm struggling?", "What does practicing these principles look like daily?"],
    _ => ["I'm feeling overwhelmed", "How do I stay motivated?"],
  };
}

class TwelveStepAlchemyPage extends StatefulWidget {
  const TwelveStepAlchemyPage({super.key});

  @override
  State<TwelveStepAlchemyPage> createState() => _TwelveStepAlchemyPageState();
}

class _TwelveStepAlchemyPageState extends State<TwelveStepAlchemyPage> {
  late final TwelveStepAlchemyController controller;
  late final SubscriptionManager subscriptionManager;
  late final TwelveStepSubscriptionService twelveStepService;

  int? _expandedStep;

  final List<StepItem> _defaultSteps = const [
    StepItem(
      number: 1,
      title: 'Powerlessness & Unmanageability',
      subtitle: 'We admitted we were powerless over our addiction…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 2,
      title: 'Belief in Higher Power',
      subtitle: 'Came to believe that a Power greater than ourselves…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 3,
      title: 'Decision to Turn Over Will',
      subtitle: 'Made a decision to turn our will and our lives…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 4,
      title: 'Searching & Fearless Inventory',
      subtitle: 'Made a searching and fearless moral inventory of ourselves…',
      status: StepStatus.notStarted,
      isStep4: true,
    ),
    StepItem(
      number: 5,
      title: 'Admit Exact Nature of Wrongs',
      subtitle: 'Admitted to God, ourselves, and another human being…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 6,
      title: 'Entirely Ready for Change',
      subtitle: 'Were entirely ready to have God remove all these defects…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 7,
      title: 'Humility',
      subtitle: 'Humbly asked Him to remove our shortcomings.',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 8,
      title: 'Willingness to Make Amends',
      subtitle: 'Made a list of all persons we had harmed…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 9,
      title: 'Direct Amends',
      subtitle: 'Made direct amends wherever possible…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 10,
      title: 'Continued Inventory',
      subtitle: 'Continued to take personal inventory…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 11,
      title: 'Prayer & Meditation',
      subtitle: 'Sought through prayer and meditation…',
      status: StepStatus.notStarted,
    ),
    StepItem(
      number: 12,
      title: 'Spiritual Awakening',
      subtitle: 'Having had a spiritual awakening…',
      status: StepStatus.notStarted,
    ),
  ];

  final List<Step4Section> _fallbackStep4Sections = const [
    Step4Section(label: 'Childhood (Ages 0–12)', completed: 0, total: 36),
    Step4Section(label: 'Adolescence (Ages 13–18)', completed: 0, total: 32),
    Step4Section(label: 'Adulthood (Ages 18+)', completed: 0, total: 105),
  ];

  @override
  void initState() {
    super.initState();

    // ✅ Initialize controller
    if (Get.isRegistered<TwelveStepAlchemyController>()) {
      controller = Get.find<TwelveStepAlchemyController>();
    } else {
      controller = Get.put(TwelveStepAlchemyController());
    }

    // ✅ Initialize subscription services
    subscriptionManager = Get.find<SubscriptionManager>();
    twelveStepService = Get.find<TwelveStepSubscriptionService>();
  }

  void _toggleExpanded(int stepNumber) {
    setState(() {
      _expandedStep = (_expandedStep == stepNumber) ? null : stepNumber;
    });
  }

  /// ✅ UPDATED: Check access before starting step
  Future<void> _startStep(StepItem step) async {
    // Check if user can access this step
    final canAccess = await twelveStepService.canAccessStep(step.number);

    if (!canAccess) {
      // Show paywall with context
      if (!mounted) return;
      await twelveStepService.showStepLockedPaywall(context, step.number);
      return;
    }

    // Navigate to appropriate page
    if (step.number == 4) {
      Get.to(() => const Step4QuestionPage());
    } else {
      Get.to(() => StepQuestionPage(stepNumber: step.number));
    }
  }

  /// ✅ NEW: Navigate to paywall
  void _showPaywall() {
    twelveStepService.trackPaywallView('12_steps_main');

    final iapService = Get.find<IAPService>();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PaywallScreen(
          iapService: iapService,
          subscriptionManager: subscriptionManager,
        ),
      ),
    );
  }

  // ============ Feature Button Handlers ============

  void _showQuestionsOverview() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0b2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📝', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                '376 Transformative Questions',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Deep, guided questions across all 12 steps designed to facilitate genuine self-discovery and lasting recovery.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _buildQuestionBreakdown(),
              const SizedBox(height: 20),
              _PrimaryButton(
                label: 'Start Step 1',
                onTap: () {
                  Get.back();
                  _startStep(_defaultSteps[0]);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionBreakdown() {
    final breakdown = [
      ('Step 1-3', '60 questions'),
      ('Step 4', '173 questions'),
      ('Step 5-12', '143 questions'),
    ];
    return Column(
      children: breakdown.map((item) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.$1,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 13,
                ),
              ),
              Text(
                item.$2,
                style: AppTheme.bodyMedium.copyWith(
                  color: const Color(0xFF7B5BFF),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _showVoiceFeature() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0b2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎤', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                'Voice Enabled',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Listen to questions read aloud and speak your answers naturally. Perfect for when typing feels too heavy.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _buildVoiceFeatures(),
              const SizedBox(height: 20),
              _PrimaryButton(
                label: 'Try Voice Input',
                onTap: () {
                  Get.back();
                  _startStep(_defaultSteps[0]);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceFeatures() {
    final features = [
      ('🔊', 'Listen', 'Hear questions read aloud'),
      ('🎙️', 'Speak', 'Voice-to-text responses'),
      ('⏸️', 'Pause', 'Take your time'),
    ];
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      runAlignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 14,
      children: features.map((f) {
        return SizedBox(
          width: 100,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(f.$1, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 4),
              Text(
                f.$2,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                f.$3,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// ✅ UPDATED: Allow 1 free AI conversation (1 message + 1 response)
  void _showAIConversations() async {
    // Show AI Conversations dialog directly (check usage limits inside dialog)
    Get.dialog(_CelionChatDialog(), barrierDismissible: true);
  }

  /// ✅ UPDATED: Remove premium check - all users can export
  void _showPDFExport() async {
    // Show PDF Export dialog directly (no premium check)
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0b2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📄', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                'PDF Export',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Export your completed step work as a beautifully formatted PDF to share with your sponsor or keep for your records.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _buildExportOptions(),
              const SizedBox(height: 20),
              _PrimaryButton(
                label: 'Export My Work',
                onTap: () {
                  Get.back();
                  Get.snackbar(
                    'Export Started',
                    'Complete some questions first to export your work.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: const Color(0xFF7B5BFF),
                    colorText: Colors.white,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExportOptions() {
    final options = [
      ('📋', 'Full Report', 'All completed steps'),
      ('📑', 'Single Step', 'Export one step'),
      ('🔒', 'Private', 'Your eyes only'),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: options.map((o) {
        return Column(
          children: [
            Text(o.$1, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              o.$2,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            Text(
              o.$3,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white.withOpacity(0.5),
                fontSize: 10,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildFloatingBackButton(BuildContext context) {
    return Positioned(
      top: UiScale.s(12),
      left: UiScale.s(12),
      child: GestureDetector(
        onTap: () {
          Get.closeAllSnackbars();
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Get.back(closeOverlays: true);
          }
        },
        child: Container(
          padding: EdgeInsets.all(UiScale.s(10)),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.35),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: UiScale.s(18),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(UiScale.s(20)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ✅ Header (no back button inside)
                        const _HeaderCard(),
                        const SizedBox(height: 24),

                        // ✅ Subscription status banner (for free users)
                        Obx(() => _buildSubscriptionBanner()),

                        const SizedBox(height: 24),

                        // Features grid
                        _FeaturesGrid(
                          onQuestionsPressed: _showQuestionsOverview,
                          onVoicePressed: _showVoiceFeature,
                          onAIConversationsPressed: _showAIConversations,
                          onPDFExportPressed: _showPDFExport,
                        ),

                        const SizedBox(height: 24),

                        // Progress ring + stats
                        Obx(() {
                          final steps = controller.steps.isNotEmpty
                              ? controller.steps
                              : _defaultSteps;
                          final completed = controller.completedSteps.value;
                          final total = steps.length;
                          final ringValue = controller.steps.isNotEmpty
                              ? controller.overallProgress.value
                              : 0.0;

                          return _ProgressCard(
                            completed: completed,
                            total: total,
                            ringValue: ringValue.clamp(0.0, 1.0),
                          );
                        }),

                        const SizedBox(height: 24),

                        // Steps list
                        Obx(() {
                          final items = controller.steps.isNotEmpty
                              ? controller.steps
                              : _defaultSteps;

                          final step4Sections =
                              controller.step4Sections.isNotEmpty
                              ? controller.step4Sections
                              : _fallbackStep4Sections;

                          return Column(
                            children: items.map((s) {
                              final expanded = _expandedStep == s.number;
                              // ✅ Check if step is locked
                              final isLocked =
                                  twelveStepService.isFreeTier() &&
                                  s.number > 1;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _StepCard(
                                  step: s,
                                  expanded: expanded,
                                  questionCount: s.number == 4
                                      ? 173
                                      : getQuestionCountForStep(s.number),
                                  onTap: () => _toggleExpanded(s.number),
                                  onStart: () => _startStep(s),
                                  step4Sections: s.number == 4
                                      ? step4Sections
                                      : const <Step4Section>[],
                                  isLocked: isLocked,
                                ),
                              );
                            }).toList(),
                          );
                        }),

                        const SizedBox(height: 24),

                        _PrimaryButton(
                          label: 'Continue Journey',
                          onTap: () => _startStep(_defaultSteps[0]),
                        ),

                        const SizedBox(height: 8),
                        Text(
                          'Answers auto-save and stay private in your Milestone Vault.',
                          textAlign: TextAlign.center,
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),

              // Floating back button
              _buildFloatingBackButton(context),
            ],
          ),
        ),
      ),
    );
  }

  /// ✅ NEW: Subscription status banner for free users
  Widget _buildSubscriptionBanner() {
    final tier = subscriptionManager.currentSubscription.value.tier;

    if (tier != SubscriptionTier.free) {
      return const SizedBox.shrink();
    }

    final celionRemaining = twelveStepService.getRemainingCelionUses();
    final celionMax = twelveStepService.getMaxCelionUses();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF7B5BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B5BFF).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.stars, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Free Plan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: _showPaywall,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Upgrade',
                  style: TextStyle(
                    color: Color(0xFF7B5BFF),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildLimitRow(
            icon: Icons.chat_bubble_outline,
            label: 'Celion AI',
            value: '$celionRemaining / $celionMax today',
            progress: celionRemaining / celionMax,
          ),
          const SizedBox(height: 8),
          _buildLimitRow(
            icon: Icons.auto_stories,
            label: '12 Steps',
            value: 'Step 1 only',
            progress: 1 / 12,
          ),
          const SizedBox(height: 8),
          _buildLimitRow(
            icon: Icons.psychology_outlined,
            label: 'AI Guidance',
            value: 'Basic only',
            progress: 0.0,
          ),
        ],
      ),
    );
  }

  Widget _buildLimitRow({
    required IconData icon,
    required String label,
    required String value,
    required double progress,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.8), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 3,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// HEADER CARD (✅ NO BACK BUTTON, NO STAR EMOJI)
// ============================================================================

class _HeaderCard extends StatelessWidget {
  const _HeaderCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF7B5BFF), Color(0xFFA78BFA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: Text(
              '12 Step Alchemy',
              textAlign: TextAlign.center,
              style: AppTheme.headingMedium.copyWith(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Voice-Enabled Digital Recovery Platform',
            textAlign: TextAlign.center,
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 14,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// FEATURES GRID
// ============================================================================

class _FeaturesGrid extends StatelessWidget {
  final VoidCallback onQuestionsPressed;
  final VoidCallback onVoicePressed;
  final VoidCallback onAIConversationsPressed;
  final VoidCallback onPDFExportPressed;

  const _FeaturesGrid({
    required this.onQuestionsPressed,
    required this.onVoicePressed,
    required this.onAIConversationsPressed,
    required this.onPDFExportPressed,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      ('📝', '376 Questions', 'Across all 12 steps', onQuestionsPressed),
      ('🎤', 'Voice Enabled', 'Listen & speak answers', onVoicePressed),
      ('💬', 'AI Conversations', 'Talk with Celion', onAIConversationsPressed),
      ('📄', 'PDF Export', 'Share with sponsor', onPDFExportPressed),
    ];

    return LayoutBuilder(
      builder: (_, c) {
        final twoCols = c.maxWidth < 520;
        return GridView.count(
          crossAxisCount: twoCols ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: twoCols ? 1.05 : 1.4,
          children: items.map((it) {
            return _FeatureCard(
              emoji: it.$1,
              title: it.$2,
              subtitle: it.$3,
              onTap: it.$4,
            );
          }).toList(),
        );
      },
    );
  }
}

class _FeatureCard extends StatefulWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _isPressed
              ? const Color(0xFF7B5BFF).withOpacity(0.15)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isPressed
                ? const Color(0xFF7B5BFF)
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(widget.emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 10),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12,
                color: Colors.white.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PROGRESS CARD
// ============================================================================

class _ProgressCard extends StatelessWidget {
  final int completed;
  final int total;
  final double ringValue;

  const _ProgressCard({
    required this.completed,
    required this.total,
    required this.ringValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: ringValue,
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.white.withOpacity(0.1),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF7B5BFF)),
                  ),
                ),
                Text(
                  '$completed',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '$completed of $total Steps Complete',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Keep going - you are doing sacred work 🙏',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 13,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// STEP CARD (✅ WITH LOCK INDICATOR)
// ============================================================================

class _StepCard extends StatelessWidget {
  final StepItem step;
  final bool expanded;
  final int questionCount;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final List<Step4Section> step4Sections;
  final bool isLocked;

  const _StepCard({
    required this.step,
    required this.expanded,
    required this.questionCount,
    required this.onTap,
    required this.onStart,
    required this.step4Sections,
    this.isLocked = false,
  });

  String get _statusText {
    switch (step.status) {
      case StepStatus.completed:
        return 'Completed';
      case StepStatus.inProgress:
        return 'In Progress';
      case StepStatus.notStarted:
        return 'Not Started';
    }
  }

  Color get _statusBg {
    switch (step.status) {
      case StepStatus.completed:
        return const Color(0xFF22C55E).withOpacity(0.2);
      case StepStatus.inProgress:
        return const Color(0xFFFBBF24).withOpacity(0.2);
      case StepStatus.notStarted:
        return Colors.white.withOpacity(0.1);
    }
  }

  Color get _statusFg {
    switch (step.status) {
      case StepStatus.completed:
        return const Color(0xFF4ADE80);
      case StepStatus.inProgress:
        return const Color(0xFFFBBF24);
      case StepStatus.notStarted:
        return Colors.white.withOpacity(0.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: expanded
              ? const Color(0xFF7B5BFF).withOpacity(0.15)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: expanded
                ? const Color(0xFF7B5BFF)
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLocked
                        ? Colors.grey.withOpacity(0.2)
                        : const Color(0xFF7B5BFF).withOpacity(0.2),
                  ),
                  alignment: Alignment.center,
                  child: isLocked
                      ? const Icon(Icons.lock, color: Colors.grey, size: 20)
                      : Text(
                          '${step.number}',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              step.title,
                              style: AppTheme.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: isLocked
                                    ? Colors.white.withOpacity(0.5)
                                    : Colors.white,
                              ),
                            ),
                          ),
                          if (isLocked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Premium',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _statusBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _statusText,
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _statusFg,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step.subtitle,
                        style: AppTheme.bodyMedium.copyWith(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (expanded) ...[
              const SizedBox(height: 16),
              Container(height: 1, color: Colors.white.withOpacity(0.1)),
              const SizedBox(height: 16),
              if (isLocked)
                Column(
                  children: [
                    const Text(
                      '🔒 Upgrade to unlock all 12 steps',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '📝 $questionCount transformative questions',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ),
              if (!isLocked &&
                  step.number == 4 &&
                  step4Sections.isNotEmpty) ...[
                const SizedBox(height: 16),
                Column(
                  children: step4Sections.map((s) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.label,
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Text(
                                '${s.completed}/${s.total}',
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: s.progress.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: Colors.white.withOpacity(0.1),
                              valueColor: const AlwaysStoppedAnimation(
                                Color(0xFF7B5BFF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 10),
              _PrimaryButton(
                label: isLocked
                    ? 'Unlock Step ${step.number}'
                    : 'Start Step ${step.number}',
                onTap: onStart,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PRIMARY BUTTON
// ============================================================================

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7B5BFF),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
    );
  }
}

// ============================================================================
// CELION CHAT DIALOG
// ============================================================================

class _CelionChatDialog extends StatefulWidget {
  @override
  State<_CelionChatDialog> createState() => _CelionChatDialogState();
}

class _CelionChatDialogState extends State<_CelionChatDialog> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;
  int _userMessageCount = 0;
  late final SubscriptionManager _subscriptionManager;
  late final TwelveStepSubscriptionService _twelveStepService;
  late final GrokService _grokService;

  static const String _offTopicReply =
      "I'm Celion — I'm here specifically to support your recovery journey. That question falls outside what I'm built for, but if something's going on with you today, I'm here for that.";

  @override
  void initState() {
    super.initState();
    _subscriptionManager = Get.find<SubscriptionManager>();
    _twelveStepService = Get.find<TwelveStepSubscriptionService>();
    _grokService = Get.find<GrokService>();

    _messages.add(
      _ChatMessage(
        isUser: false,
        text:
            "Hello, dear one. I'm Celion — here to walk with you through recovery, one moment at a time. "
            "What do you need support with right now?\n\n"
            "You're in 12 Step Alchemy — ask about the steps, inventory work, or anything on your heart.",
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  CelionMode _celionToneMode() {
    if (Get.isRegistered<CelionChatController>()) {
      return Get.find<CelionChatController>().activeMode.value;
    }
    if (Get.isRegistered<ConfigService>()) {
      final tone = Get.find<ConfigService>().celionToneMode.value;
      return tone.trim().toLowerCase() == 'direct'
          ? CelionMode.direct
          : CelionMode.clinical;
    }
    return CelionMode.clinical;
  }

  List<Map<String, dynamic>> _buildAlchemyConversationHistory() {
    if (_messages.length <= 1) return [];
    final withoutLast = _messages.sublist(0, _messages.length - 1);
    const max = 20;
    final window = withoutLast.length > max
        ? withoutLast.sublist(withoutLast.length - max)
        : withoutLast;
    return window
        .map(
          (m) => {
            'role': m.isUser ? 'user' : 'assistant',
            'content': m.text,
          },
        )
        .toList();
  }

  void _maybeShowPaywallAfterTurn(SubscriptionTier tier) {
    if (!_twelveStepHubCelionChatUnlimited &&
        tier == SubscriptionTier.free &&
        _userMessageCount >= 1) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _showUpgradePrompt();
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isTyping) return;

    final tier = _subscriptionManager.currentSubscription.value.tier;
    if (!_twelveStepHubCelionChatUnlimited &&
        tier == SubscriptionTier.free &&
        _userMessageCount >= 1) {
      _showUpgradePrompt();
      return;
    }

    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: text));
      _userMessageCount++;
    });
    _messageController.clear();
    _scrollToBottom();

    if (CelionGuardrails.isOffTopic(text)) {
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: _offTopicReply));
      });
      _scrollToBottom();
      _maybeShowPaywallAfterTurn(tier);
      return;
    }

    setState(() => _isTyping = true);

    if (!_grokService.isInitialized) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          _ChatMessage(
            isUser: false,
            text:
                'Celion is not configured yet. Please check your API key in settings.',
          ),
        );
      });
      _scrollToBottom();
      _maybeShowPaywallAfterTurn(tier);
      return;
    }

    final mode = _celionToneMode();

    try {
      final history = _buildAlchemyConversationHistory();
      final response = await _grokService.getOracleResponse(
        userMessage: text,
        userContext:
            '12 Step Alchemy in-app chat. Same recovery companion as main Celion chat. '
            'User is working the twelve steps; topics may include steps, inventory, amends, spirituality, cravings, and emotional support.',
        conversationHistory: history,
        isVoiceMode: false,
        toneMode: mode.toneMode,
        maxTokens: 400,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: response));
        _isTyping = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            isUser: false,
            text:
                "I'm having trouble connecting right now. Please try again in a moment.",
          ),
        );
        _isTyping = false;
      });
    }

    _scrollToBottom();
    _maybeShowPaywallAfterTurn(tier);
  }

  /// ✅ NEW: Show upgrade prompt after free limit
  void _showUpgradePrompt() {
    Get.back(); // Close chat dialog
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0b2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('✨', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                'Continue Your Conversation?',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'You\'ve used your free message with Celion. Upgrade to premium for unlimited AI conversations and support.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Maybe Later',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        _twelveStepService.trackPaywallView(
                          'celion_chat_limit',
                        );
                        final iapService = Get.find<IAPService>();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => PaywallScreen(
                              iapService: iapService,
                              subscriptionManager: _subscriptionManager,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B5BFF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Upgrade Now',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const lightComposerFill = Color(0xFFF5F5F7);
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: lightComposerFill,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F7F8),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.black.withOpacity(0.08)),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      clipBehavior: Clip.antiAlias,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF1a0b2e),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x5538BDF8),
                            blurRadius: 10,
                            spreadRadius: 0,
                          ),
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(2),
                      child: const _AlchemyCelionMiniAvatar(size: 34),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chat with Celion',
                            style: AppTheme.headingMedium.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF111111),
                            ),
                          ),
                          Text(
                            'Your Recovery companion',
                            style: AppTheme.bodyMedium.copyWith(
                              fontSize: 11,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                      onPressed: () {
                        Get.closeAllSnackbars();
                        final nav = Navigator.of(context, rootNavigator: true);
                        if (nav.canPop()) nav.pop();
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isTyping && index == _messages.length) {
                      return _buildTypingIndicator();
                    }
                    return _buildChatBubble(_messages[index]);
                  },
                ),
              ),
              if (_messages.length <= 2)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Obx(() {
                    final list = Get.isRegistered<TwelveStepAlchemyController>()
                        ? List<StepItem>.from(
                            Get.find<TwelveStepAlchemyController>().steps,
                          )
                        : <StepItem>[];
                    final n = _celionQuickReplyStepNumber(list);
                    final extra = _celionQuickReplySecondaryTertiary(n);
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildSuggestionChip('I need help with Step $n'),
                        _buildSuggestionChip(extra[0]),
                        _buildSuggestionChip(extra[1]),
                      ],
                    );
                  }),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Colors.black.withOpacity(0.08)),
                  ),
                ),
                child: Row(
                  children: [
                    _AlchemyComposerCircleButton(
                      icon: Icons.add,
                      onTap: () {},
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: lightComposerFill,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.black.withOpacity(0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                style: const TextStyle(
                                  color: Color(0xFF111111),
                                  fontSize: 16,
                                ),
                                maxLines: null,
                                decoration: const InputDecoration(
                                  hintText: 'Message Celion',
                                  hintStyle: TextStyle(
                                    color: Color(0xFF8A8A8A),
                                    fontSize: 15,
                                  ),
                                  filled: true,
                                  fillColor: lightComposerFill,
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                onSubmitted: (_) => _sendMessage(),
                              ),
                            ),
                            GestureDetector(
                              onTap: _sendMessage,
                              child: const Icon(
                                Icons.arrow_upward_rounded,
                                color: Color(0xFF111111),
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const _AlchemyComposerCircleButton(
                      icon: Icons.mic_none_rounded,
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

  Widget _buildChatBubble(_ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            const _AlchemyCelionMiniAvatar(size: 14),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: message.isUser
                    ? const Color(0xFFE9ECF5)
                    : const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black.withOpacity(0.08)),
              ),
              child: Text(
                message.text,
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 13,
                  color: const Color(0xFF111111),
                  height: 1.4,
                ),
              ),
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 8),
            const Text('👤', style: TextStyle(fontSize: 14)),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AlchemyCelionMiniAvatar(size: 14),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildBouncingDot(0),
                const SizedBox(width: 4),
                _buildBouncingDot(150),
                const SizedBox(width: 4),
                _buildBouncingDot(300),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBouncingDot(int delayMs) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + delayMs),
      builder: (context, value, child) {
        return Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(
                  const Color(0xFF9CA3AF),
                  const Color(0xFFD1D5DB),
                  (1 - value).abs(),
                ) ??
                const Color(0xFF9CA3AF),
          ),
        );
      },
      onEnd: () {
        if (mounted) setState(() {});
      },
    );
  }

  Widget _buildSuggestionChip(String text) {
    return GestureDetector(
      onTap: () {
        _messageController.text = text;
        _sendMessage();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black.withOpacity(0.08)),
        ),
        child: Text(
          text,
          style: AppTheme.bodyMedium.copyWith(
            fontSize: 12,
            color: const Color(0xFF374151),
          ),
        ),
      ),
    );
  }
}

class _AlchemyCelionMiniAvatar extends StatelessWidget {
  final double size;

  const _AlchemyCelionMiniAvatar({required this.size});

  static const String _primaryAsset =
      'assets/icons/oracle_crops/voice_celion_logo_tight.png';
  static const String _fallbackAsset = 'assets/icons/CelionClean.png';

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        _primaryAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Image.asset(
          _fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => Icon(
            Icons.smart_toy_outlined,
            size: size * 0.65,
            color: const Color(0xFF7B5BFF),
          ),
        ),
      ),
    );
  }
}

class _AlchemyComposerCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _AlchemyComposerCircleButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFEDEEF2),
        ),
        child: Icon(icon, color: const Color(0xFF4B5563), size: 20),
      ),
    );
  }
}

class _ChatMessage {
  final bool isUser;
  final String text;

  _ChatMessage({required this.isUser, required this.text});
}
