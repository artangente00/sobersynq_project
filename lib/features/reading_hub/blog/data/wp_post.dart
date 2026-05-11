/// Data model for posts coming from the public WordPress endpoint:
/// https://sobersynq.org/wp-json/wp/v2/posts?_embed
class WpPost {
  final int id;
  final String date;
  final String title;
  final String description;
  final String displayStatement;
  final String audioUrl;
  final String author;
  final String category;

  const WpPost({
    required this.id,
    required this.date,
    required this.title,
    required this.description,
    required this.displayStatement,
    required this.audioUrl,
    required this.author,
    required this.category,
  });

  /// Primary factory for the WordPress REST payload with _embed=true.
  factory WpPost.fromWpJson(Map<String, dynamic> json) {
    final embedded = json['_embedded'] as Map<String, dynamic>? ?? {};
    return WpPost(
      id: (json['id'] as num?)?.toInt() ?? 0,
      date: json['date']?.toString() ?? '',
      title: _stripHtml(json['title']?['rendered']?.toString() ?? ''),
      description: json['content']?['rendered']?.toString() ?? '',
      displayStatement: _extractDisplayStatement(json),
      audioUrl: _extractAudioUrl(json),
      author: _extractAuthor(embedded),
      category: _extractCategory(embedded),
    );
  }

  /// Fallback factory to map the existing local JSON structure into the new shape.
  factory WpPost.fromFallbackJson(Map<String, dynamic> json) => WpPost(
    id: (json['id'] as num?)?.toInt() ?? 0,
    date: json['date']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    description: json['excerpt']?.toString() ?? '',
    displayStatement:
        json['display_statement']?.toString() ??
        json['excerpt']?.toString() ??
        '',
    audioUrl: json['audioUrl']?.toString() ?? '',
    author: json['author']?.toString() ?? '',
    category: json['tag']?.toString() ?? json['cat']?.toString() ?? '',
  );

  String get plainDescription => _stripHtml(description);
  String get plainDisplayStatement =>
      _stripHtml(displayStatement.isNotEmpty ? displayStatement : description);

  static String _stripHtml(String value) => value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _extractDisplayStatement(Map<String, dynamic> json) {
    final excerpt = json['excerpt'];
    if (excerpt is Map && excerpt['rendered'] is String) {
      final rendered = excerpt['rendered']?.toString() ?? '';
      if (rendered.isNotEmpty) return rendered;
    }

    final possibleKeys = [
      json['display_statement'],
      (json['acf'] as Map?)?['display_statement'],
      (json['meta'] as Map?)?['display_statement'],
      json['excerpt']?['raw'],
    ];

    for (final value in possibleKeys) {
      if (value is String && value.isNotEmpty) return value;
    }

    return json['content']?['rendered']?.toString() ?? '';
  }

  static String _extractAudioUrl(Map<String, dynamic> json) {
    final possibleKeys = [
      json['audio_url'],
      (json['meta'] as Map?)?['audio_url'],
      (json['acf'] as Map?)?['audio_url'],
      (json['custom_fields'] as Map?)?['audio_url'],
    ];

    for (final value in possibleKeys) {
      if (value is String && value.isNotEmpty) return value;
      if (value is List && value.isNotEmpty && value.first is String) {
        return value.first as String;
      }
    }
    return '';
  }

  static String _extractAuthor(Map<String, dynamic> embedded) {
    final authors = embedded['author'];
    if (authors is List && authors.isNotEmpty) {
      final name = (authors.first as Map?)?['name'];
      if (name is String && name.isNotEmpty) return name;
    }
    return 'SOBERSYNQ';
  }

  static String _extractCategory(Map<String, dynamic> embedded) {
    final terms = embedded['wp:term'];
    if (terms is List && terms.isNotEmpty) {
      for (final group in terms) {
        if (group is List && group.isNotEmpty) {
          final name = (group.first as Map?)?['name'];
          if (name is String && name.isNotEmpty) return name;
        }
      }
    }
    return 'Uncategorized';
  }
}
