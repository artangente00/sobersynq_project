// lib/models/daily_challenge_models.dart

class Habit {
  final String id;
  final String text;
  final String chakra;
  final String frequency;
  final HabitCategory category;
  final bool isCustom;

  Habit({
    required this.id,
    required this.text,
    required this.chakra,
    required this.frequency,
    required this.category,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'chakra': chakra,
      'frequency': frequency,
      'category': category.name,
      'isCustom': isCustom,
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'],
      text: json['text'],
      chakra: json['chakra'],
      frequency: json['frequency'],
      category: HabitCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => HabitCategory.body,
      ),
      isCustom: json['isCustom'] ?? false,
    );
  }
}

enum HabitCategory {
  body,
  mind,
  spirit,
  shadow,
  service,
}

class OraclePrompt {
  final String text;
  final List<String> responses;

  OraclePrompt({
    required this.text,
    required this.responses,
  });
}

class DailyData {
  final String date;
  final List<Habit> habits;
  final List<String> completed;
  final int streak;

  DailyData({
    required this.date,
    required this.habits,
    required this.completed,
    required this.streak,
  });

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'habits': habits.map((h) => h.toJson()).toList(),
      'completed': completed,
      'streak': streak,
    };
  }

  factory DailyData.fromJson(Map<String, dynamic> json) {
    return DailyData(
      date: json['date'],
      habits: (json['habits'] as List)
          .map((h) => Habit.fromJson(h))
          .toList(),
      completed: List<String>.from(json['completed']),
      streak: json['streak'],
    );
  }
}
