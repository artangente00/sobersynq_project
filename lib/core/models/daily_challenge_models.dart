// lib/models/daily_challenge_models.dart

enum HabitCategory { body, mind, spirit, shadow, service }

/// Parse category from string (for dynamic habits from API)
HabitCategory habitCategoryFromString(String value) {
  switch (value.toLowerCase()) {
    case 'body':
      return HabitCategory.body;
    case 'mind':
      return HabitCategory.mind;
    case 'spirit':
      return HabitCategory.spirit;
    case 'shadow':
      return HabitCategory.shadow;
    case 'service':
      return HabitCategory.service;
    default:
      return HabitCategory.spirit; // Default fallback
  }
}

class Habit {
  final String id;
  final String text;
  final String chakra;
  final String frequency;
  final HabitCategory category;
  final bool isCustom;
  final String? duration;
  final String? benefit;
  final bool isDynamic; // Track if this was AI-generated

  Habit({
    required this.id,
    required this.text,
    required this.chakra,
    required this.frequency,
    required this.category,
    this.isCustom = false,
    this.duration,
    this.benefit,
    this.isDynamic = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'chakra': chakra,
      'frequency': frequency,
      'category': category.name,
      'isCustom': isCustom,
      'duration': duration,
      'benefit': benefit,
      'isDynamic': isDynamic,
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'],
      text: json['text'],
      chakra: json['chakra'] ?? 'Heart',
      frequency: json['frequency'] ?? 'daily',
      category: json['category'] is String
          ? habitCategoryFromString(json['category'] as String)
          : HabitCategory.values.firstWhere(
              (e) => e.name == json['category'],
              orElse: () => HabitCategory.body,
            ),
      isCustom: json['isCustom'] ?? false,
      duration: json['duration'],
      benefit: json['benefit'],
      isDynamic: json['isDynamic'] ?? false,
    );
  }

  /// Create a dynamic habit from OpenAI response
  factory Habit.fromDynamicResponse(Map<String, dynamic> json) {
    return Habit(
      id:
          json['id'] as String? ??
          'dynamic_${DateTime.now().millisecondsSinceEpoch}',
      text: json['text'] as String,
      chakra: json['chakra'] as String? ?? 'Heart',
      frequency: json['frequency'] as String? ?? 'daily',
      category: habitCategoryFromString(
        json['category'] as String? ?? 'spirit',
      ),
      isCustom: false,
      duration: json['duration'] as String?,
      benefit: json['benefit'] as String?,
      isDynamic: true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Habit && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class OraclePrompt {
  final String id;
  final String text;
  final List<String> responses;

  OraclePrompt({String? id, required this.text, List<String>? responses})
    : id = id ?? 'oracle_${DateTime.now().millisecondsSinceEpoch}',
      responses = responses ?? [];

  factory OraclePrompt.fromJson(Map<String, dynamic> json) {
    return OraclePrompt(
      id: json['id'] as String?,
      text: json['text'] as String,
      responses: json['responses'] != null
          ? List<String>.from(json['responses'] as List)
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'text': text, 'responses': responses};
  }
}

class DailyData {
  final String date;
  final List<Habit> habits;
  final List<String> completed;
  final int streak;
  final bool usedDynamicHabits;

  DailyData({
    required this.date,
    required this.habits,
    required this.completed,
    required this.streak,
    this.usedDynamicHabits = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'habits': habits.map((h) => h.toJson()).toList(),
      'completed': completed,
      'streak': streak,
      'usedDynamicHabits': usedDynamicHabits,
    };
  }

  factory DailyData.fromJson(Map<String, dynamic> json) {
    return DailyData(
      date: json['date'],
      habits: (json['habits'] as List)
          .map((h) => Habit.fromJson(h as Map<String, dynamic>))
          .toList(),
      completed: List<String>.from(json['completed']),
      streak: json['streak'] ?? 0,
      usedDynamicHabits: json['usedDynamicHabits'] ?? false,
    );
  }
}
