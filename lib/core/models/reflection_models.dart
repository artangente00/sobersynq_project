class ReflectionQuestion {
  final int id;
  final String question;
  final QuestionType type;
  final List<String>? options;
  final bool hasFollowup;
  final String? followupPlaceholder;
  final int? maxLength;

  const ReflectionQuestion({
    required this.id,
    required this.question,
    required this.type,
    this.options,
    this.hasFollowup = false,
    this.followupPlaceholder,
    this.maxLength,
  });
}

enum QuestionType {
  multipleChoice,
  yesNoSomewhat,
  textInput,
  affirmations,
}

class ReflectionAnswer {
  final int questionId;
  final List<String> selectedOptions;
  final String? textInput;

  ReflectionAnswer({
    required this.questionId,
    this.selectedOptions = const [],
    this.textInput,
  });
}

class ReflectionData {
  static const List<ReflectionQuestion> questions = [
    // Question 1: How was your day?
    ReflectionQuestion(
      id: 1,
      question: 'How was your day today?',
      type: QuestionType.multipleChoice,
      options: [
        'Productive & clear',
        'Challenging but okay',
        'Heavy or draining',
        'Peaceful & fulfilling',
        'Anxious or restless',
      ],
    ),

    // Question 2: Did you honor your boundaries?
    ReflectionQuestion(
      id: 2,
      question: 'Did you honor your boundaries today?',
      type: QuestionType.yesNoSomewhat,
      hasFollowup: true,
      followupPlaceholder: 'Where did you lose sight of them?',
      maxLength: 280,
    ),

    // Question 3: Gratitude moment
    ReflectionQuestion(
      id: 3,
      question: 'What moment or person brought you gratitude today?',
      type: QuestionType.textInput,
      followupPlaceholder: 'Even small moments matter...',
      maxLength: 280,
    ),

    // Question 4: Do you owe anyone an amend?
    ReflectionQuestion(
      id: 4,
      question: 'Do you owe anyone an amend from today?',
      type: QuestionType.yesNoSomewhat,
      hasFollowup: true,
      followupPlaceholder: 'Briefly note what happened...',
      maxLength: 280,
    ),

    // Question 5: Anything unfinished?
    ReflectionQuestion(
      id: 5,
      question: 'Is there anything left unfinished that weighs on you?',
      type: QuestionType.multipleChoice,
      options: [
        'Yes, but not tonight',
        'No, I\'m at peace',
      ],
      hasFollowup: true,
      followupPlaceholder: 'What needs attention tomorrow?',
      maxLength: 280,
    ),

    // Question 6: How did you navigate challenges?
    ReflectionQuestion(
      id: 6,
      question: 'How did you navigate challenges or difficulty today?',
      type: QuestionType.multipleChoice,
      options: [
        'I stayed grounded',
        'I struggled but kept going',
        'I avoided them',
        'I asked for help',
        'They overwhelmed me',
      ],
    ),

    // Question 7: Cravings or triggers?
    ReflectionQuestion(
      id: 7,
      question: 'Did you experience any cravings, triggers, or emotional urges today?',
      type: QuestionType.yesNoSomewhat,
      hasFollowup: true,
      followupPlaceholder: 'What triggered them, and how did you respond?',
      maxLength: 280,
    ),

    // Question 8: What would you change?
    ReflectionQuestion(
      id: 8,
      question: 'If you could change one thing about how you showed up today, what would it be?',
      type: QuestionType.textInput,
      followupPlaceholder: 'Be gentle with yourself...',
      maxLength: 280,
    ),

    // Question 9: How are you feeling right now?
    ReflectionQuestion(
      id: 9,
      question: 'How are you feeling right now, in this present moment?',
      type: QuestionType.multipleChoice,
      options: [
        'Peaceful',
        'Grateful',
        'Tired but okay',
        'Still processing',
        'Restless',
        'Hopeful',
      ],
    ),

    // Question 10: Closing intention (was Q6)
    ReflectionQuestion(
      id: 10,
      question: 'Choose your closing intention for tonight:',
      type: QuestionType.affirmations,
      options: [
        'Peace',
        'Grace',
        'Rest now',
        'I am enough',
        'Release',
        'Gratitude',
        'Surrender',
      ],
    ),
  ];

  static List<String> get affirmations => questions
      .firstWhere((q) => q.type == QuestionType.affirmations)
      .options!;
}
