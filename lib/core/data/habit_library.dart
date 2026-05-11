// lib/data/habit_library.dart

import '../models/daily_challenge_models.dart';

class HabitLibrary {
  static final List<Habit> bodyHabits = [
    Habit(
      id: 'body_1',
      text: 'Drink 8 oz of water with presence',
      chakra: 'Root',
      frequency: '396 Hz',
      category: HabitCategory.body,
    ),
    Habit(
      id: 'body_2',
      text: 'Take 3 conscious breaths before eating',
      chakra: 'Solar Plexus',
      frequency: '528 Hz',
      category: HabitCategory.body,
    ),
    Habit(
      id: 'body_3',
      text: 'Stretch for 60 seconds with gratitude',
      chakra: 'Root',
      frequency: '396 Hz',
      category: HabitCategory.body,
    ),
    Habit(
      id: 'body_4',
      text: 'Walk outside for 5 minutes mindfully',
      chakra: 'Heart',
      frequency: '639 Hz',
      category: HabitCategory.body,
    ),
  ];

  static final List<Habit> mindHabits = [
    Habit(
      id: 'mind_1',
      text: '3 deep breaths before speaking',
      chakra: 'Throat',
      frequency: '741 Hz',
      category: HabitCategory.mind,
    ),
    Habit(
      id: 'mind_2',
      text: 'Pause and notice one thought pattern',
      chakra: 'Third Eye',
      frequency: '852 Hz',
      category: HabitCategory.mind,
    ),
    Habit(
      id: 'mind_3',
      text: 'Read one page of recovery literature',
      chakra: 'Third Eye',
      frequency: '852 Hz',
      category: HabitCategory.mind,
    ),
    Habit(
      id: 'mind_4',
      text: 'Journal 3 sentences about today',
      chakra: 'Throat',
      frequency: '741 Hz',
      category: HabitCategory.mind,
    ),
  ];

  static final List<Habit> spiritHabits = [
    Habit(
      id: 'spirit_1',
      text: 'Name one thing I\'m grateful for',
      chakra: 'Heart',
      frequency: '639 Hz',
      category: HabitCategory.spirit,
    ),
    Habit(
      id: 'spirit_2',
      text: 'Speak a prayer or affirmation',
      chakra: 'Crown',
      frequency: '963 Hz',
      category: HabitCategory.spirit,
    ),
    Habit(
      id: 'spirit_3',
      text: 'Light a candle with intention',
      chakra: 'Crown',
      frequency: '963 Hz',
      category: HabitCategory.spirit,
    ),
    Habit(
      id: 'spirit_4',
      text: 'Sit in silence for 2 minutes',
      chakra: 'Crown',
      frequency: '963 Hz',
      category: HabitCategory.spirit,
    ),
  ];

  static final List<Habit> shadowHabits = [
    Habit(
      id: 'shadow_1',
      text: 'Notice one fear, speak peace to it',
      chakra: 'Solar Plexus',
      frequency: '528 Hz',
      category: HabitCategory.shadow,
    ),
    Habit(
      id: 'shadow_2',
      text: 'Acknowledge one difficult emotion',
      chakra: 'Heart',
      frequency: '639 Hz',
      category: HabitCategory.shadow,
    ),
    Habit(
      id: 'shadow_3',
      text: 'Forgive myself for one small thing',
      chakra: 'Heart',
      frequency: '639 Hz',
      category: HabitCategory.shadow,
    ),
    Habit(
      id: 'shadow_4',
      text: 'Name one truth I\'ve been avoiding',
      chakra: 'Throat',
      frequency: '741 Hz',
      category: HabitCategory.shadow,
    ),
  ];

  static final List<Habit> serviceHabits = [
    Habit(
      id: 'service_1',
      text: 'Send one message of kindness',
      chakra: 'Heart',
      frequency: '639 Hz',
      category: HabitCategory.service,
    ),
    Habit(
      id: 'service_2',
      text: 'Offer help to someone without expecting return',
      chakra: 'Heart',
      frequency: '639 Hz',
      category: HabitCategory.service,
    ),
    Habit(
      id: 'service_3',
      text: 'Share recovery hope with one person',
      chakra: 'Throat',
      frequency: '741 Hz',
      category: HabitCategory.service,
    ),
    Habit(
      id: 'service_4',
      text: 'Pick up one piece of litter mindfully',
      chakra: 'Root',
      frequency: '396 Hz',
      category: HabitCategory.service,
    ),
  ];

  static List<Habit> getAllHabits() {
    return [
      ...bodyHabits,
      ...mindHabits,
      ...spiritHabits,
      ...shadowHabits,
      ...serviceHabits,
    ];
  }

  static List<Habit> getHabitsByCategory(HabitCategory category) {
    switch (category) {
      case HabitCategory.body:
        return bodyHabits;
      case HabitCategory.mind:
        return mindHabits;
      case HabitCategory.spirit:
        return spiritHabits;
      case HabitCategory.shadow:
        return shadowHabits;
      case HabitCategory.service:
        return serviceHabits;
    }
  }

  static final List<String> blessings = [
    'This small act just shifted the field.',
    'Well done. The light remembers.',
    'Your consistency becomes your compass.',
    'One step closer to who you\'re becoming.',
    'The universe witnesses your courage.',
    'This moment matters more than you know.',
    'You\'re building sacred muscle memory.',
    'Each choice rewrites your story.',
  ];

  static final List<OraclePrompt> oraclePrompts = [
    OraclePrompt(
      text: 'What frequency are you holding today?',
      responses: ['528 Hz — Transformation', '432 Hz — Earth Alignment', '639 Hz — Connection'],
    ),
    OraclePrompt(
      text: 'What is your guiding word today?',
      responses: ['Peace', 'Courage', 'Trust', 'Release', 'Love'],
    ),
    OraclePrompt(
      text: 'What does your soul need most right now?',
      responses: ['Rest', 'Movement', 'Connection', 'Solitude', 'Expression'],
    ),
    OraclePrompt(
      text: 'Where is your attention being called?',
      responses: ['Body', 'Relationships', 'Purpose', 'Healing', 'Creativity'],
    ),
  ];
}
