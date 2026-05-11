class QuoteModel {
  final String id;
  final String text;
  final String? author;
  final List<String> themes;
  final List<String> emotionalContext;
  final List<String> recoveryStage;
  final String intensity;
  final String? imageUrl;
  final bool isPremium;

  const QuoteModel({
    required this.id,
    required this.text,
    this.author,
    required this.themes,
    required this.emotionalContext,
    required this.recoveryStage,
    required this.intensity,
    this.imageUrl,
    required this.isPremium,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    return QuoteModel(
      id: (json['id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      author: (json['author'] as Object?)?.toString(),
      themes: _stringList(json['themes']),
      emotionalContext: _stringList(json['emotionalContext']),
      recoveryStage: _stringList(json['recoveryStage']),
      intensity: (json['intensity'] ?? 'medium').toString(),
      imageUrl: (json['imageUrl'] as Object?)?.toString(),
      isPremium: json['isPremium'] == true,
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value
          .where((e) => e != null)
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }
}

