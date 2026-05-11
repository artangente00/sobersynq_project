import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../models/quote_model.dart';
import '../../services/quote_of_day_service.dart';

class QuoteOfDayController extends GetxController with WidgetsBindingObserver {
  final QuoteOfDayService _service = QuoteOfDayService();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();

  final Rxn<QuoteModel> quote = Rxn<QuoteModel>();
  final RxBool isLoading = false.obs;
  final RxString dailyImageUrl = ''.obs;

  Timer? _midnightRefreshTimer;
  String? _lastLoadedYmd;

  static const QuoteModel _fallbackQuote = QuoteModel(
    id: 'fallback',
    text:
        "You can't go back and change the beginning, but you can start where you are and change the ending.",
    author: 'C.S. Lewis',
    themes: <String>['hope-healing'],
    emotionalContext: <String>['hopeful'],
    recoveryStage: <String>['all'],
    intensity: 'medium',
    imageUrl: null,
    isPremium: false,
  );

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    loadForToday();
    _scheduleMidnightRefresh();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightRefreshTimer?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    final today = _yyyyMmDd(DateTime.now());
    if (_lastLoadedYmd != today) {
      loadForToday();
      _scheduleMidnightRefresh();
    }
  }

  Future<void> loadForToday() async {
    await _loadOrSelectForDate(DateTime.now());
  }

  Future<void> shareQuote() async {
    final current = quote.value;
    if (current == null) return;

    final author = (current.author ?? '').trim();
    final attribution = author.isEmpty ? 'Anonymous' : author;
    final text = '"${current.text.trim()}"\n— $attribution';
    await Share.share(text);
  }

  Future<void> _loadOrSelectForDate(DateTime date) async {
    isLoading.value = true;
    try {
      final today = _yyyyMmDd(date);
      final prefix = _storagePrefix();
      final prefs = await SharedPreferences.getInstance();

      final storedDate = prefs.getString('${prefix}qotd_date');
      final storedId = prefs.getString('${prefix}qotd_quote_id');
      final storedImageUrl = prefs.getString('${prefix}qotd_image_url') ?? '';

      if (storedDate == today && storedId != null && storedId.isNotEmpty) {
        final storedQuote = await _service.getById(storedId);
        if (storedQuote != null) {
          quote.value = storedQuote;
          dailyImageUrl.value = storedImageUrl.isNotEmpty
              ? storedImageUrl
              : buildDailyImageUrl(date, storedQuote);
          _lastLoadedYmd = today;
          return;
        }
      }

      final selected = await _service.getDeterministicDailyQuote(date);
      quote.value = selected;
      dailyImageUrl.value = buildDailyImageUrl(date, selected);
      await _persistToday(forcedDate: today);
      _lastLoadedYmd = today;
    } catch (e) {
      // ignore: avoid_print
      print('QuoteOfDay load failed: $e');
      _setFallback(date);
    } finally {
      isLoading.value = false;
      if (quote.value == null) _setFallback(date);
    }
  }

  void _setFallback(DateTime date) {
    quote.value = _fallbackQuote;
    dailyImageUrl.value = buildDailyImageUrl(date, _fallbackQuote);
    _lastLoadedYmd = _yyyyMmDd(date);
  }

  Future<void> _persistToday({String? forcedDate}) async {
    final prefix = _storagePrefix();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '${prefix}qotd_date',
      forcedDate ?? _yyyyMmDd(DateTime.now()),
    );
    await prefs.setString('${prefix}qotd_quote_id', quote.value?.id ?? '');
    await prefs.setString('${prefix}qotd_image_url', dailyImageUrl.value);
  }

  String _storagePrefix() {
    final userId = _authService.currentUser?.uid;
    if (userId == null || userId.isEmpty) return 'anon_';
    return '${userId}_';
  }

  String _yyyyMmDd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void _scheduleMidnightRefresh() {
    _midnightRefreshTimer?.cancel();

    final now = DateTime.now();
    final nextMidnight = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);

    _midnightRefreshTimer = Timer(delay, () async {
      await loadForToday();
      _scheduleMidnightRefresh();
    });
  }

  /// Builds a daily-stable background image URL.
  ///
  /// Uses Picsum (no API key) with a deterministic seed so the photo changes
  /// each day but stays stable throughout the day.
  static String buildDailyImageUrl(DateTime date, QuoteModel quote) {
    final sig = _dailySig(date, quote.id);
    return 'https://picsum.photos/seed/$sig/900/700';
  }

  static int _dailySig(DateTime date, String quoteId) {
    // Simple deterministic hash: YYYYMMDD mixed with quoteId chars.
    final ymd = date.year * 10000 + date.month * 100 + date.day;
    var hash = ymd;
    for (final unit in quoteId.codeUnits) {
      hash = 0x1fffffff & (hash + unit);
      hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
      hash ^= (hash >> 6);
    }
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    hash ^= (hash >> 11);
    hash = 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
    return hash.abs();
  }
}
