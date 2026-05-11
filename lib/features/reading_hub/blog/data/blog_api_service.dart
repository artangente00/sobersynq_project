import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'wp_post.dart';

class BlogApiService {
  static const String _endpoint = 'https://sobersynq.org/wp-json/wp/v2/posts?_embed';

  final http.Client _client;

  BlogApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<WpPost>> fetchPosts() async {
    try {
      final response = await _client.get(Uri.parse(_endpoint));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded
              .whereType<Map<String, dynamic>>()
              .map(WpPost.fromWpJson)
              .toList();
        }
      }
    } catch (_) {
      // fall through to local fallback
    }
    return _loadFallback();
  }

  Future<List<WpPost>> _loadFallback() async {
    try {
      final jsonString = await rootBundle.loadString(
        'lib/features/reading_hub/blog/data/blog_posts.json',
      );
      final decoded = jsonDecode(jsonString);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(WpPost.fromFallbackJson)
            .toList();
      }
    } catch (_) {
      // ignore and return empty
    }
    return const <WpPost>[];
  }
}
