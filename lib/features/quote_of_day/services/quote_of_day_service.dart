import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/quote_model.dart';

class QuoteOfDayService {
  QuoteOfDayService({AssetBundle? bundle, Random? random})
      : _bundle = bundle ?? rootBundle,
        _random = random;

  static const String assetPath = 'quote/sobersynq_quotes_complete.json';

  final AssetBundle _bundle;
  final Random? _random;

  List<QuoteModel>? _quotes;
  Map<String, QuoteModel>? _quotesById;

  Future<List<QuoteModel>> getAllQuotes() async {
    await _ensureLoaded();
    return _quotes!;
  }

  Future<QuoteModel?> getById(String id) async {
    await _ensureLoaded();
    return _quotesById![id];
  }

  Future<QuoteModel> getDeterministicDailyQuote(DateTime date) async {
    await _ensureLoaded();
    final quotes = _quotes!;
    final index = _dayOfYear(date) % quotes.length;
    return quotes[index];
  }

  Future<QuoteModel> getRandomQuote({String? excludingId}) async {
    await _ensureLoaded();
    final quotes = _quotes!;
    if (quotes.isEmpty) {
      throw StateError('Quote database is empty.');
    }

    final rng = _random ?? Random(DateTime.now().microsecondsSinceEpoch);
    if (excludingId == null) return quotes[rng.nextInt(quotes.length)];

    for (var i = 0; i < 6; i++) {
      final candidate = quotes[rng.nextInt(quotes.length)];
      if (candidate.id != excludingId) return candidate;
    }

    // Fallback: stable "next" quote to avoid returning the same one.
    final currentIndex =
        quotes.indexWhere((quote) => quote.id == excludingId);
    if (currentIndex == -1) return quotes[rng.nextInt(quotes.length)];
    return quotes[(currentIndex + 1) % quotes.length];
  }

  int _dayOfYear(DateTime date) {
    final startOfYear = DateTime(date.year, 1, 1);
    return date.difference(startOfYear).inDays;
  }

  Future<void> _ensureLoaded() async {
    if (_quotes != null && _quotesById != null) return;

    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid quote database format.');
    }

    final list = decoded['quotes'];
    if (list is! List) {
      throw FormatException('Missing "quotes" array in quote database.');
    }

    final quotes = list
        .whereType<Map>()
        .map((e) => QuoteModel.fromJson(Map<String, dynamic>.from(e)))
        .where((q) => q.id.isNotEmpty && q.text.trim().isNotEmpty)
        .toList(growable: false);

    _quotes = quotes;
    _quotesById = <String, QuoteModel>{
      for (final q in quotes) q.id: q,
    };
  }
}
