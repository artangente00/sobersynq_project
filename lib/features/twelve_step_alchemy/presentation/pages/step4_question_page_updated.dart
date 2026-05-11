import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';

import '../controllers/twelve_step_alchemy_controller.dart';

class Step4QuestionPage extends StatefulWidget {
  final int stepNumber;
  final String initialQuestionId;

  const Step4QuestionPage({
    super.key,
    this.stepNumber = 4,
    this.initialQuestionId = 'q1',
  });

  @override
  State<Step4QuestionPage> createState() => _Step4QuestionPageState();
}

class _Step4QuestionPageState extends State<Step4QuestionPage> {
  late final TwelveStepAlchemyController controller;
  late final TextEditingController _textController;

  bool get _hasAnswer => _textController.text.trim().isNotEmpty;

  bool _loading = true;
  late _Step4Question _question;
  late int _questionIndex;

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

    _questionIndex = _step4Questions.indexWhere(
      (q) => q.id == widget.initialQuestionId,
    );
    if (_questionIndex == -1) _questionIndex = 0;

    _question = _step4Questions[_questionIndex];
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

    final existing = await controller.loadAnswer(
      stepNumber: widget.stepNumber,
      questionId: _question.id,
      section: 'childhood',
    );

    if (!mounted) return;

    _textController.text = existing ?? '';
    setState(() => _loading = false);
  }

  void _onChanged(String value) {
    setState(() {}); // ✅ refresh Next button enabled state
    controller.queueAutoSave(
      stepNumber: widget.stepNumber,
      questionId: _question.id,
      section: 'childhood',
      text: value,
    );

    controller.updateResumePosition(
      stepNumber: widget.stepNumber,
      questionId: _question.id,
      questionLabel: _question.label,
    );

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

  Future<void> _goToQuestion(int newIndex) async {
    if (newIndex < 0 || newIndex >= _step4Questions.length) return;

    setState(() {
      _questionIndex = newIndex;
      _question = _step4Questions[_questionIndex];
    });

    await _loadExisting();
  }

  void _demoListen() {
    Get.snackbar(
      '🔊 Listen (demo)',
      'Celion would read this question aloud:\n\n${_question.prompt}',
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
    final bool canGoPrev = _questionIndex > 0;
    final bool canGoNext = _questionIndex < _step4Questions.length - 1;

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
            'Step 4',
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Moral Inventory • ${_question.label}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: UiScale.s(12),
                      ),
                    ),
                    Text(
                      '${_questionIndex + 1} / ${_step4Questions.length}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: UiScale.s(12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Searching & Fearless Inventory',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _question.prompt,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withOpacity(0.9),
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 16),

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
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText:
                            'Write freely… There is no right or wrong way.',
                      ),
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white,
                        fontSize: 12.0,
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

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: canGoPrev
                          ? () => _goToQuestion(_questionIndex - 1)
                          : null,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withOpacity(
                          canGoPrev ? 0.95 : 0.35,
                        ),
                      ),
                      child: const Text('← Previous'),
                    ),
                    Text(
                      'Step 4 • ${_questionIndex + 1}/${_step4Questions.length}',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: (canGoNext && _hasAnswer)
                          ? () => _goToQuestion(_questionIndex + 1)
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

class _Step4Question {
  final String id;
  final String label;
  final String prompt;

  const _Step4Question({
    required this.id,
    required this.label,
    required this.prompt,
  });
}

// Childhood – first 12 moral inventory questions.
const List<_Step4Question> _step4Questions = [
  _Step4Question(
    id: 'q1',
    label: 'Question 1',
    prompt:
        'When you look back at your childhood, what is the first situation where you remember '
        'feeling powerless, unsafe, or “not enough”? Describe what happened and how it felt.',
  ),
  _Step4Question(
    id: 'q2',
    label: 'Question 2',
    prompt:
        'As a child, when did you first feel deeply ashamed or embarrassed about who you were? '
        'Describe the moment and what messages you took from it about yourself.',
  ),
  _Step4Question(
    id: 'q3',
    label: 'Question 3',
    prompt:
        'Think of a time you felt abandoned, ignored, or emotionally alone as a child. '
        'What was happening around you, and how did you cope with those feelings?',
  ),
  _Step4Question(
    id: 'q4',
    label: 'Question 4',
    prompt:
        'What were you most afraid of growing up (people, situations, or consequences)? '
        'How did those fears shape how you behaved at home or at school?',
  ),
  _Step4Question(
    id: 'q5',
    label: 'Question 5',
    prompt:
        'Were there moments where you felt responsible for keeping the peace in your family '
        'or protecting someone else? Describe a situation where you took on more than a child should.',
  ),
  _Step4Question(
    id: 'q6',
    label: 'Question 6',
    prompt:
        'Recall a memory where you felt you had to hide your true feelings to stay safe or accepted. '
        'What did you hide, and what did you show instead?',
  ),
  _Step4Question(
    id: 'q7',
    label: 'Question 7',
    prompt:
        'Think about how adults around you expressed anger or disappointment. '
        'How did this affect the way you see conflict and anger today?',
  ),
  _Step4Question(
    id: 'q8',
    label: 'Question 8',
    prompt:
        'As a child, when did you feel most loved or seen? '
        'What was different about those moments compared to everyday life?',
  ),
  _Step4Question(
    id: 'q9',
    label: 'Question 9',
    prompt:
        'Were there rules (spoken or unspoken) in your home, such as “don’t feel,” “don’t talk,” or “don’t trust”? '
        'Which ones do you remember, and how did they show up in daily life?',
  ),
  _Step4Question(
    id: 'q10',
    label: 'Question 10',
    prompt:
        'Think of a situation where you were blamed, punished, or shamed for something that felt unfair. '
        'What happened, and what story did you tell yourself about it?',
  ),
  _Step4Question(
    id: 'q11',
    label: 'Question 11',
    prompt:
        'Looking back, where did you learn your earliest ideas about your worth (smart, stupid, good, bad, lovable, unlovable)? '
        'Who or what reinforced those beliefs?',
  ),
  _Step4Question(
    id: 'q12',
    label: 'Question 12',
    prompt:
        'When you imagine your childhood self right now, what do you wish the adults around you had known, seen, or done differently? '
        'Write to them or to that younger you as honestly as you can.',
  ),
];
