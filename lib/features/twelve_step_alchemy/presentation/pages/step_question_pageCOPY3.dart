import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';

import '../controllers/twelve_step_alchemy_controller.dart';
import 'all_steps_questions.dart';

class StepQuestionPage extends StatefulWidget {
  final int stepNumber;
  final String? initialQuestionId;

  const StepQuestionPage({
    super.key,
    required this.stepNumber,
    this.initialQuestionId,
  });

  @override
  State<StepQuestionPage> createState() => _StepQuestionPageState();
}

class _StepQuestionPageState extends State<StepQuestionPage> {
  late final TwelveStepAlchemyController controller;
  late final TextEditingController _textController;

  bool get _hasAnswer => _textController.text.trim().isNotEmpty;

  late final List questions;
  int _index = 0;
  bool _loading = true;

  bool _showSaved = false;
  Timer? _savedTimer;

  @override
  void initState() {
    super.initState();

    if (Get.isRegistered<TwelveStepAlchemyController>()) {
      controller = Get.find<TwelveStepAlchemyController>();
    } else {
      controller = Get.put(TwelveStepAlchemyController());
    }

    _textController = TextEditingController();
    questions = getQuestionsForStep(widget.stepNumber);

    if (questions.isEmpty) {
      // Nothing to show; close gracefully.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.back();
        Get.snackbar(
          'Coming soon',
          'Questions for Step ${widget.stepNumber} are not yet available.',
          snackPosition: SnackPosition.BOTTOM,
        );
      });
      return;
    }

    if (widget.initialQuestionId != null) {
      final idx = questions.indexWhere((q) => q.id == widget.initialQuestionId);
      if (idx != -1) _index = idx;
    }

    _loadExisting();
  }

  @override
  void dispose() {
    _savedTimer?.cancel();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);

    final q = questions[_index];
    final existing = await controller.loadAnswer(
      stepNumber: widget.stepNumber,
      questionId: q.id,
      section: 'general',
    );

    if (!mounted) return;

    _textController.text = existing ?? '';
    setState(() => _loading = false);
  }

  void _onChanged(String value) {
    setState(() {}); // ✅ refresh Next button enabled state
    final q = questions[_index];

    controller.queueAutoSave(
      stepNumber: widget.stepNumber,
      questionId: q.id,
      section: 'general',
      text: value,
    );

    controller.updateResumePosition(
      stepNumber: widget.stepNumber,
      questionId: q.id,
      questionLabel: q.label,
    );

    // "Saved automatically" UX mirror (shows after typing pauses)
    _savedTimer?.cancel();
    _savedTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _showSaved = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        setState(() => _showSaved = false);
      });
    });
  }

  Future<void> _goTo(int newIndex) async {
    if (newIndex < 0 || newIndex >= questions.length) return;
    setState(() => _index = newIndex);
    await _loadExisting();
  }

  void _demoListen() {
    final q = questions[_index];
    Get.snackbar(
      '🔊 Listen (demo)',
      'Celion would read this question aloud:\n\n${q.prompt}',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1E1236),
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 3),
    );
  }

  void _demoSpeak() {
    Get.snackbar(
      '🎤 Speak (demo)',
      'You would speak your answer and it would be transcribed to text.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1E1236),
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 2),
    );
  }

  void _demoTalk() {
    Get.snackbar(
      '💬 Talk with Celion (demo)',
      'In production this opens a two-way voice conversation.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1E1236),
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return const SizedBox.shrink();

    final q = questions[_index];
    final canPrev = _index > 0;
    final canNext = _index < questions.length - 1;

    return CustomBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: Colors.white,
            onPressed: () => Get.back(),
          ),
          title: Text(
            'Step ${widget.stepNumber}',
            style: AppTheme.headingMedium.copyWith(color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(8),
              UiScale.s(20),
              UiScale.s(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Question label + progress
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${q.label}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: UiScale.s(12),
                      ),
                    ),
                    Text(
                      '${_index + 1} / ${questions.length}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: UiScale.s(12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  q.prompt.split('\n').first.trim(),
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  q.prompt,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withOpacity(0.9),
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 16),

                // Voice controls row
                Row(
                  children: [
                    Expanded(
                      child: _VoiceButton(
                        icon: Icons.volume_up_rounded,
                        label: 'Listen',
                        onTap: _demoListen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _VoiceButton(
                        icon: Icons.mic_rounded,
                        label: 'Speak',
                        onTap: _demoSpeak,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _VoiceButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Talk',
                        onTap: _demoTalk,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Answer box
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: TextField(
                      controller: _textController,
                      onChanged: _onChanged,
                      maxLines: null,
                      minLines: 10,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Write your answer here…',
                      ),
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white,
                        fontSize: 14.5,
                        height: 1.45,
                      ),
                    ),
                  ),

                const SizedBox(height: 8),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: _showSaved ? 1.0 : 0.0,
                  child: Text(
                    '✓ Saved automatically',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 12,
                      color: const Color(0xFF4ADE80),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Navigation
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: canPrev ? () => _goTo(_index - 1) : null,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withOpacity(
                          canPrev ? 0.95 : 0.35,
                        ),
                      ),
                      child: const Text('← Previous'),
                    ),
                    Text(
                      'Step ${widget.stepNumber} • ${_index + 1}/${questions.length}',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: (canNext && _hasAnswer)
                          ? () => _goTo(_index + 1)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B5BFF),
                        disabledBackgroundColor: const Color(
                          0xFF7B5BFF,
                        ).withOpacity(0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Next →',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _VoiceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12,
                color: Colors.white.withOpacity(0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
