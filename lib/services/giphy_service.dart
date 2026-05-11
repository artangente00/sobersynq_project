import 'dart:convert';

import 'package:http/http.dart' as http;

class GiphyGif {
  final String id;
  final String title;
  final String previewUrl;
  final String originalUrl;

  const GiphyGif({
    required this.id,
    required this.title,
    required this.previewUrl,
    required this.originalUrl,
  });
}

class GiphyService {
  static const String _apiKeyFromEnv = String.fromEnvironment('GIPHY_API_KEY');
  static const List<int> _fallbackKeyBytes = <int>[
    52, 111, 50, 49, 76, 72, 106, 75, 71, 55, 90, 70, 111, 112, 110, 81,
    50, 108, 65, 77, 112, 85, 118, 102, 120, 110, 69, 52, 52, 74, 86, 106,
  ];
  static const String _base = 'https://api.giphy.com/v1/gifs';

  String get _apiKey {
    final env = _apiKeyFromEnv.trim();
    if (env.isNotEmpty) return env;
    return String.fromCharCodes(_fallbackKeyBytes);
  }

  bool get isConfigured => _apiKey.trim().isNotEmpty;

  Future<List<GiphyGif>> trending({int limit = 30}) {
    return _fetch(
      '$_base/trending?api_key=$_apiKey&limit=$limit&rating=pg-13',
    );
  }

  Future<List<GiphyGif>> search(String query, {int limit = 30}) {
    final q = Uri.encodeQueryComponent(query.trim());
    return _fetch(
      '$_base/search?api_key=$_apiKey&q=$q&limit=$limit&rating=pg-13&lang=en',
    );
  }

  Future<List<GiphyGif>> _fetch(String url) async {
    if (!isConfigured) {
      throw Exception('Missing GIPHY_API_KEY.');
    }

    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) {
      throw Exception('GIPHY request failed (${res.statusCode}).');
    }

    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final raw = map['data'] as List<dynamic>? ?? const [];
    final items = <GiphyGif>[];

    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final images = item['images'] as Map<String, dynamic>? ?? const {};
      final fixedWidth = images['fixed_width'] as Map<String, dynamic>? ?? const {};
      final original = images['original'] as Map<String, dynamic>? ?? const {};

      final preview = (fixedWidth['url'] ?? '').toString().trim();
      final full = (original['url'] ?? '').toString().trim();
      if (preview.isEmpty || full.isEmpty) continue;

      items.add(
        GiphyGif(
          id: (item['id'] ?? '').toString(),
          title: (item['title'] ?? '').toString(),
          previewUrl: preview,
          originalUrl: full,
        ),
      );
    }

    return items;
  }
}
