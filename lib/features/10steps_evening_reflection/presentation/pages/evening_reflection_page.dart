import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import 'package:sober_synq/features/10steps_evening_reflection/presentation/controllers/evening_reflection_controller.dart';
import 'package:sober_synq/core/models/reflection_models.dart';
import 'package:sober_synq/features/10steps_evening_reflection/presentation/pages/reflection_summary_page.dart';

class EveningReflectionPage extends StatelessWidget {
  const EveningReflectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(EveningReflectionController());

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // Animated gradient background
          _AnimatedGradientBackground(),

          SafeArea(
            child: Obx(() {
              // Loading while checking daily status
              if (controller.isLoadingStatus.value) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFFA78BFA),
                  ),
                );
              }

              // Already completed today
              if (controller.isCompletedToday.value &&
                  !controller.isCompleted.value) {
                return _AlreadyCompletedScreen(controller: controller);
              }

              // Locked — before 7 PM
              if (!controller.isAvailableNow.value &&
                  !controller.isCompleted.value) {
                return _LockedScreen(controller: controller);
              }

              // Normal flow
              if (!controller.isCompleted.value &&
                  controller.currentQuestionIndex.value == 0 &&
                  controller.answers.isEmpty) {
                return _LandingScreen(controller: controller);
              }

              if (controller.showAISummary.value) {
                return _AISummaryScreen(controller: controller);
              }

              if (controller.isCompleted.value) {
                return _ClosingScreen(controller: controller);
              }

              return _QuestionScreen(controller: controller);
            }),
          ),
        ],
      ),
    );
  }
}

// Animated gradient background
class _AnimatedGradientBackground extends StatefulWidget {
  @override
  State<_AnimatedGradientBackground> createState() =>
      _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState
    extends State<_AnimatedGradientBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    )..repeat();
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
      builder: (context, child) {
        return Opacity(
          opacity: 0.05,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: const [
                  Color(0xFF6B46C1),
                  Color(0xFF4F46E5),
                  Color(0xFF38BDF8),
                ],
                transform: GradientRotation(_controller.value * 3.14),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Landing screen
class _LandingScreen extends StatelessWidget {
  final EveningReflectionController controller;

  const _LandingScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _MoonIcon(),
                  const SizedBox(height: 32),
                  const Text(
                    '10 Steps\nEvening Reflection',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Pause at the end of the day to check in with yourself. Reflect on your actions, emotions, and intentions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 48),
                  ElevatedButton(
                    onPressed: controller.startReflection,
                    style:
                        ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 48,
                            vertical: 16,
                          ),
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ).copyWith(
                          backgroundColor: WidgetStateProperty.all(
                            Colors.transparent,
                          ),
                        ),
                    child: Ink(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF6B46C1),
                            Color(0xFF4F46E5),
                            Color(0xFF38BDF8),
                          ],
                        ),
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 50),
                        child: const Text(
                          'Begin Reflection',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () {
                      Get.closeAllSnackbars();
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Get.back(closeOverlays: true);
                      }
                    },
                    child: const Text(
                      'Not tonight',
                      style: TextStyle(fontSize: 12, color: Color(0xFFA78BFA)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Locked screen — shown before 7 PM
class _LockedScreen extends StatelessWidget {
  final EveningReflectionController controller;

  const _LockedScreen({required this.controller});

  String get _timeUntil7PM {
    final now = DateTime.now();
    final sevenPM = DateTime(now.year, now.month, now.day, 19, 0, 0);
    final diff = sevenPM.difference(now);
    if (diff.isNegative) return '';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🌙', style: TextStyle(fontSize: 72)),
                  const SizedBox(height: 32),
                  const Text(
                    'Evening Reflection',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Available at 7:00 PM',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                  if (_timeUntil7PM.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Opens in $_timeUntil7PM',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFA78BFA),
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 48),
                  TextButton(
                    onPressed: () {
                      Get.closeAllSnackbars();
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Get.back(closeOverlays: true);
                      }
                    },
                    child: const Text(
                      'Not tonight',
                      style: TextStyle(fontSize: 12, color: Color(0xFFA78BFA)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Already completed screen — shown when today's reflection is done
class _AlreadyCompletedScreen extends StatelessWidget {
  final EveningReflectionController controller;

  const _AlreadyCompletedScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('✨', style: TextStyle(fontSize: 72)),
                  const SizedBox(height: 32),
                  const Text(
                    'Reflection Complete',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "You've already done tonight's reflection.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Come back tomorrow after 7 PM for your next session.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: controller.navigateToHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6B46C1),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Moon icon with animation
class _MoonIcon extends StatefulWidget {
  @override
  State<_MoonIcon> createState() => _MoonIconState();
}

class _MoonIconState extends State<_MoonIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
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
      builder: (context, child) {
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF38BDF8), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF38BDF8,
                ).withOpacity(0.3 + _controller.value * 0.3),
                blurRadius: 20 + _controller.value * 20,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: const [
              Text('🌙', style: TextStyle(fontSize: 48)),
              Positioned(
                bottom: 10,
                right: 10,
                child: Text('📖', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Question screen
class _QuestionScreen extends StatelessWidget {
  final EveningReflectionController controller;

  const _QuestionScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          _buildHeader(context),
          const SizedBox(height: 40),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuestionText(),
                  const SizedBox(height: 40),
                  _buildQuestionInput(),
                  const SizedBox(height: 24),
                  Obx(() {
                    if (controller.showFollowup.value &&
                        controller.currentQuestion.hasFollowup) {
                      return _buildFollowup();
                    }
                    return const SizedBox.shrink();
                  }),
                  const SizedBox(height: 24),
                  _buildNextButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Obx(() {
      final isFirst = controller.currentQuestionIndex.value == 0;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: isFirst
                ? () {
                    Get.dialog(
                      AlertDialog(
                        backgroundColor: const Color(0xFF1E293B),
                        title: const Text(
                          'Exit Reflection?',
                          style: TextStyle(color: Colors.white),
                        ),
                        content: const Text(
                          'Your progress will not be saved.',
                          style: TextStyle(color: Color(0xFF94A3B8)),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context, rootNavigator: true)
                                    .pop(),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(color: Color(0xFFA78BFA)),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(
                                context,
                                rootNavigator: true,
                              ).pop();
                              Get.closeAllSnackbars();
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              } else {
                                Get.back(closeOverlays: true);
                              }
                            },
                            child: const Text(
                              'Exit',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                : controller.previousQuestion,
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: Colors.white,
              size: 20,
            ),
          ),
          Expanded(
            child: _ProgressIndicator(
              current: controller.currentQuestionIndex.value,
              total: ReflectionData.questions.length,
            ),
          ),
          TextButton(
            onPressed: controller.skipQuestion,
            child: const Text(
              'Skip',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildQuestionText() {
    return Obx(
      () => Text(
        controller.currentQuestion.question,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildQuestionInput() {
    return Obx(() {
      final question = controller.currentQuestion;

      switch (question.type) {
        case QuestionType.multipleChoice:
          return _buildMultipleChoice();

        case QuestionType.yesNoSomewhat:
          return _buildYesNoSomewhat();

        case QuestionType.textInput:
          return _buildTextInput();

        case QuestionType.affirmations:
          return _buildAffirmations();
      }
    });
  }

  Widget _buildMultipleChoice() {
    return Obx(() {
      final question = controller.currentQuestion;
      final isSingleSelect = question.id == 5; // Q5 is single select

      return Column(
        children: question.options!.map((option) {
          final isSelected = controller.isOptionSelected(option);

          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: GestureDetector(
              onTap: () =>
                  controller.selectOption(option, singleSelect: isSingleSelect),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF6B46C1).withOpacity(0.3)
                      : const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFA78BFA)
                        : Colors.white.withOpacity(0.1),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFA78BFA)
                              : Colors.white.withOpacity(0.3),
                          width: 2,
                        ),
                        color: isSelected
                            ? const Color(0xFFA78BFA)
                            : Colors.transparent,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        option,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  Widget _buildYesNoSomewhat() {
    return Obx(() {
      final selected = controller.selectedYesNoSomewhat;

      return Row(
        children: [
          Expanded(
            child: _YNButton(
              label: 'Yes',
              isSelected: selected == 'yes',
              onTap: () => controller.selectYesNoSomewhat('yes'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _YNButton(
              label: 'Somewhat',
              isSelected: selected == 'somewhat',
              onTap: () => controller.selectYesNoSomewhat('somewhat'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _YNButton(
              label: 'No',
              isSelected: selected == 'no',
              onTap: () => controller.selectYesNoSomewhat('no'),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildTextInput() {
    final question = controller.currentQuestion;
    final textController = controller.textControllers[question.id]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: TextField(
            controller: textController,
            maxLines: 5,
            maxLength: question.maxLength,
            style: const TextStyle(fontSize: 12, color: Colors.white),
            decoration: InputDecoration(
              hintText: question.followupPlaceholder,
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(20),
              counterStyle: const TextStyle(color: Color(0xFF94A3B8)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAffirmations() {
    return Obx(() {
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: ReflectionData.affirmations.map((affirmation) {
          final isSelected =
              controller.selectedAffirmation.value == affirmation;

          return GestureDetector(
            onTap: () => controller.selectAffirmationOption(affirmation),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF6B46C1), Color(0xFF38BDF8)],
                      )
                    : null,
                color: isSelected ? null : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : Colors.white.withOpacity(0.1),
                ),
              ),
              child: Text(
                affirmation,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  Widget _buildFollowup() {
    final question = controller.currentQuestion;
    final textController = controller.textControllers[question.id]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFA78BFA).withOpacity(0.3)),
          ),
          child: TextField(
            controller: textController,
            maxLines: 3,
            maxLength: question.maxLength,
            style: const TextStyle(fontSize: 12, color: Colors.white),
            decoration: InputDecoration(
              hintText: question.followupPlaceholder,
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(20),
              counterStyle: const TextStyle(color: Color(0xFF94A3B8)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNextButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: controller.nextQuestion,
        style:
            ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.all(Colors.transparent),
            ),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6B46C1), Color(0xFF4F46E5), Color(0xFF38BDF8)],
            ),
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 50),
            child: const Text(
              'Next',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Progress indicator
class _ProgressIndicator extends StatelessWidget {
  final int current;
  final int total;

  const _ProgressIndicator({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(total, (index) {
        final isActive = index == current;
        final isComplete = index < current;

        return Container(
          width: isActive ? 12 : 8,
          height: isActive ? 12 : 8,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isComplete || isActive
                ? const Color(0xFFA78BFA)
                : Colors.white.withOpacity(0.3),
            border: isActive ? Border.all(color: Colors.white, width: 2) : null,
          ),
        );
      }),
    );
  }
}

// Yes/No/Somewhat button
class _YNButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _YNButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF34D399).withOpacity(0.2)
              : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF34D399)
                : Colors.white.withOpacity(0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? const Color(0xFF34D399) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// Closing screen
class _ClosingScreen extends StatelessWidget {
  final EveningReflectionController controller;

  const _ClosingScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('✨ 🌙 ✨', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 32),
                  const Text(
                    'You\'ve closed your day.\n\nMay peace settle into your field.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 48),
                  ElevatedButton(
                    onPressed: () {
                      controller.showAISummary.value = true;
                    },
                    style:
                        ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 48,
                            vertical: 16,
                          ),
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ).copyWith(
                          backgroundColor: WidgetStateProperty.all(
                            Colors.transparent,
                          ),
                        ),
                    child: Ink(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF6B46C1),
                            Color(0xFF4F46E5),
                            Color(0xFF38BDF8),
                          ],
                        ),
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 50),
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
        ),
      ],
    );
  }
}

// AI Summary screen
class _AISummaryScreen extends StatelessWidget {
  final EveningReflectionController controller;

  const _AISummaryScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Share button top-right
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Align(
            alignment: Alignment.topRight,
            child: Obx(
              () => controller.aiSummary.value.isNotEmpty
                  ? IconButton(
                      onPressed: () => Share.share(
                        controller.aiSummary.value,
                        subject: 'My Evening Reflection — SoberSynq',
                      ),
                      icon: const Icon(
                        Icons.share,
                        color: Colors.white,
                        size: 22,
                      ),
                    )
                  : const SizedBox(width: 48),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🤖', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 24),
                  const Text(
                    'Based on today\'s reflection, here\'s your gentle intention for tomorrow:',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFA78BFA).withOpacity(0.3),
                      ),
                    ),
                    child: Obx(
                      () => Text(
                        '"${controller.aiSummary.value.isNotEmpty ? controller.aiSummary.value : controller.generateAISummary()}"',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ReflectionSummaryPage(),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFFA78BFA)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'View Full Reflection',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFA78BFA),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: controller.navigateToHome,
                          style:
                              ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                backgroundColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ).copyWith(
                                backgroundColor: WidgetStateProperty.all(
                                  Colors.transparent,
                                ),
                              ),
                          child: Ink(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF6B46C1),
                                  Color(0xFF4F46E5),
                                  Color(0xFF38BDF8),
                                ],
                              ),
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                            child: Container(
                              alignment: Alignment.center,
                              constraints: const BoxConstraints(minHeight: 50),
                              child: const Text(
                                'Done',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
