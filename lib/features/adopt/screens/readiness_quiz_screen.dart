// lib/features/adopt/screens/readiness_quiz_screen.dart

import 'package:flutter/material.dart';
import '../models/quiz.dart';
import '../theme/adopt_theme.dart';
import 'animal_listing_screen.dart';

class ReadinessQuizScreen extends StatefulWidget {
  const ReadinessQuizScreen({super.key});

  @override
  State<ReadinessQuizScreen> createState() => _ReadinessQuizScreenState();
}

class _ReadinessQuizScreenState extends State<ReadinessQuizScreen> {
  int _currentIndex = 0;
  final List<int?> _answers = List.filled(readinessQuiz.length, null);
  QuizResult? _result;

  void _selectAnswer(int score) {
    setState(() {
      _answers[_currentIndex] = score;
    });
  }

  void _next() {
    if (_answers[_currentIndex] == null) return;

    if (_currentIndex < readinessQuiz.length - 1) {
      setState(() => _currentIndex++);
    } else {
      final scores = _answers.map((a) => a ?? 0).toList();
      setState(() => _result = QuizResult.calculate(scores));
    }
  }

  void _prev() {
    if (_currentIndex > 0) setState(() => _currentIndex--);
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _answers.fillRange(0, _answers.length, null);
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdoptTheme.background,
      appBar: AppBar(
        backgroundColor: AdoptTheme.navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Fur-Paw Readiness Quiz',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
      ),
      body: _result != null
          ? _ResultView(result: _result!, onRestart: _restart)
          : _QuizView(
              question: readinessQuiz[_currentIndex],
              questionIndex: _currentIndex,
              totalQuestions: readinessQuiz.length,
              selectedScore: _answers[_currentIndex],
              onSelect: _selectAnswer,
              onNext: _next,
              onPrev: _currentIndex > 0 ? _prev : null,
            ),
    );
  }
}

class _QuizView extends StatelessWidget {
  final QuizQuestion question;
  final int questionIndex;
  final int totalQuestions;
  final int? selectedScore;
  final ValueChanged<int> onSelect;
  final VoidCallback onNext;
  final VoidCallback? onPrev;

  const _QuizView({
    required this.question,
    required this.questionIndex,
    required this.totalQuestions,
    required this.selectedScore,
    required this.onSelect,
    required this.onNext,
    this.onPrev,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (questionIndex + 1) / totalQuestions;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress
            Row(
              children: [
                Text(
                  'Question ${questionIndex + 1} of $totalQuestions',
                  style: const TextStyle(
                    color: AdoptTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  '${((progress) * 100).round()}%',
                  style: const TextStyle(
                    color: AdoptTheme.teal,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation(AdoptTheme.teal),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 36),
            // Question
            Text(question.emoji, style: const TextStyle(fontSize: 52)),
            const SizedBox(height: 16),
            Text(
              question.question,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AdoptTheme.navy,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 28),
            // Options
            ...question.options.asMap().entries.map((entry) {
              final option = entry.value;
              final isSelected = selectedScore == option.score;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OptionTile(
                  text: option.text,
                  isSelected: isSelected,
                  onTap: () => onSelect(option.score),
                ),
              );
            }),
            const Spacer(),
            // Navigation
            Row(
              children: [
                if (onPrev != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onPrev,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AdoptTheme.navy),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Back',
                        style: TextStyle(
                          color: AdoptTheme.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (onPrev != null) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: selectedScore != null ? onNext : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdoptTheme.teal,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade200,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      questionIndex == readinessQuiz.length - 1
                          ? 'See My Result'
                          : 'Next',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.text,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AdoptTheme.navy : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AdoptTheme.navy : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AdoptTheme.navy.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isSelected ? AdoptTheme.teal : Colors.grey.shade400,
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? Colors.white : AdoptTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final QuizResult result;
  final VoidCallback onRestart;

  const _ResultView({required this.result, required this.onRestart});

  @override
  Widget build(BuildContext context) {
    final Color cardColor = result.level == ReadinessLevel.ready
        ? AdoptTheme.teal
        : result.level == ReadinessLevel.almost
        ? AdoptTheme.gold
        : AdoptTheme.navy;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [cardColor, cardColor.withOpacity(0.8)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Text(
                    result.level.emoji,
                    style: const TextStyle(fontSize: 64),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    result.level.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    result.level.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Score bar
                  Column(
                    children: [
                      Text(
                        '${result.totalScore} / ${result.maxScore} points',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: result.percentage,
                          backgroundColor: Colors.white.withOpacity(0.3),
                          valueColor: const AlwaysStoppedAnimation(
                            Colors.white,
                          ),
                          minHeight: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AnimalListingScreen(),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdoptTheme.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  '🐾  Meet the Animals',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRestart,
              child: const Text(
                'Retake the Quiz',
                style: TextStyle(
                  color: AdoptTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
