// lib/features/adopt/models/quiz.dart

class QuizQuestion {
  final String id;
  final String question;
  final String emoji;
  final List<QuizOption> options;

  const QuizQuestion({
    required this.id,
    required this.question,
    required this.emoji,
    required this.options,
  });
}

class QuizOption {
  final String text;
  final int score; // 0=not ready, 1=almost, 2=ready

  const QuizOption({required this.text, required this.score});
}

class QuizResult {
  final int totalScore;
  final int maxScore;
  final ReadinessLevel level;

  const QuizResult({
    required this.totalScore,
    required this.maxScore,
    required this.level,
  });

  double get percentage => totalScore / maxScore;

  static QuizResult calculate(List<int> scores) {
    final total = scores.fold(0, (a, b) => a + b);
    final max = scores.length * 2;
    ReadinessLevel level;
    final pct = total / max;
    if (pct >= 0.75) {
      level = ReadinessLevel.ready;
    } else if (pct >= 0.45) {
      level = ReadinessLevel.almost;
    } else {
      level = ReadinessLevel.notYet;
    }
    return QuizResult(totalScore: total, maxScore: max, level: level);
  }
}

enum ReadinessLevel { ready, almost, notYet }

extension ReadinessLevelExt on ReadinessLevel {
  String get title {
    switch (this) {
      case ReadinessLevel.ready:
        return 'You\'re a Fur-Paw Parent! 🐾';
      case ReadinessLevel.almost:
        return 'Almost There! 🌟';
      case ReadinessLevel.notYet:
        return 'Keep Learning! 💙';
    }
  }

  String get subtitle {
    switch (this) {
      case ReadinessLevel.ready:
        return 'You\'ve got the love, the space, and the commitment. Time to meet your new best friend!';
      case ReadinessLevel.almost:
        return 'You\'re close! A little more prep and you\'ll be ready. Don\'t let that stop you from browsing!';
      case ReadinessLevel.notYet:
        return 'Pet ownership is a big commitment — it\'s great you\'re being thoughtful. You can still fall in love!';
    }
  }

  String get emoji {
    switch (this) {
      case ReadinessLevel.ready:
        return '🐾';
      case ReadinessLevel.almost:
        return '⭐';
      case ReadinessLevel.notYet:
        return '💙';
    }
  }
}

// The 5-question readiness quiz
final List<QuizQuestion> readinessQuiz = [
  QuizQuestion(
    id: 'q1',
    emoji: '🏠',
    question: 'Where do you live?',
    options: [
      QuizOption(text: 'House with a yard', score: 2),
      QuizOption(text: 'Apartment or condo', score: 1),
      QuizOption(text: 'I\'m figuring that out', score: 0),
    ],
  ),
  QuizQuestion(
    id: 'q2',
    emoji: '⏰',
    question: 'How many hours a day are you home?',
    options: [
      QuizOption(text: 'Most of the day (6+ hours)', score: 2),
      QuizOption(text: 'A few hours (3–6 hours)', score: 1),
      QuizOption(text: 'Rarely home (under 3 hours)', score: 0),
    ],
  ),
  QuizQuestion(
    id: 'q3',
    emoji: '💰',
    question: 'Are you prepared for pet expenses?',
    options: [
      QuizOption(text: 'Yes — food, vet, supplies, emergencies', score: 2),
      QuizOption(text: 'Mostly — for routine costs', score: 1),
      QuizOption(text: 'Not sure about the budget yet', score: 0),
    ],
  ),
  QuizQuestion(
    id: 'q4',
    emoji: '🧡',
    question: 'Why do you want to adopt?',
    options: [
      QuizOption(text: 'I\'m ready for a lifelong companion', score: 2),
      QuizOption(text: 'I\'d love company and activity', score: 1),
      QuizOption(text: 'It seemed like a fun idea recently', score: 0),
    ],
  ),
  QuizQuestion(
    id: 'q5',
    emoji: '🌍',
    question: 'What happens to your pet when you travel?',
    options: [
      QuizOption(text: 'I have a trusted pet-sitter or family', score: 2),
      QuizOption(text: 'I\'d figure it out as needed', score: 1),
      QuizOption(text: 'I haven\'t thought about that', score: 0),
    ],
  ),
];
