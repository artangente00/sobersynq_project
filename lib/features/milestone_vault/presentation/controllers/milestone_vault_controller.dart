import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';

class MilestoneVaultEntry {
  MilestoneVaultEntry({
    required this.id,
    required this.sourceId,
    required this.sourceType,
    required this.content,
    required this.capturedAt,
    required this.visibility,
    required this.media,
    required this.aiStatus,
    required this.tags,
    this.authorName,
    this.authorPhotoUrl,
    this.aiInsights,
    this.aiStatusDetail,
  });

  final String id;
  final String sourceId;
  final String sourceType;
  final String content;
  final DateTime capturedAt;
  final String visibility;
  final List<MilestoneVaultMedia> media;
  final Map<String, dynamic>? aiInsights;
  final String aiStatus;
  final String? aiStatusDetail;
  final List<String> tags;
  final String? authorName;
  final String? authorPhotoUrl;

  String get primaryTheme =>
      (aiInsights?['primary_theme']?.toString() ?? '').trim();

  String get emotionalTone =>
      (aiInsights?['emotional_tone']?.toString() ?? '').trim();

  String get supportiveAffirmation =>
      (aiInsights?['supportive_affirmation']?.toString() ?? '').trim();

  String get suggestedMicroStep =>
      (aiInsights?['suggested_micro_step']?.toString() ?? '').trim();

  List<String> get celebrations =>
      _ensureStringList(aiInsights?['celebrations']);

  List<String> get growthEdges =>
      _ensureStringList(aiInsights?['growth_edges']);

  static List<String> _ensureStringList(dynamic value) {
    if (value == null) return <String>[];
    if (value is List) {
      return value.map((item) => item.toString()).toList();
    }
    if (value is String && value.isNotEmpty) {
      return <String>[value];
    }
    return <String>[];
  }

  factory MilestoneVaultEntry.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? <String, dynamic>{};
    final mediaList = (data['media'] as List<dynamic>? ?? [])
        .map(
          (item) => MilestoneVaultMedia.fromMap(
            item as Map<String, dynamic>? ?? <String, dynamic>{},
          ),
        )
        .toList();

    DateTime parseDate(dynamic value, {DateTime? fallback}) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
      return fallback ?? DateTime.now();
    }

    final createdAt = parseDate(data['createdAt']);

    return MilestoneVaultEntry(
      id: doc.id,
      sourceId: (data['sourceId'] ?? '').toString(),
      sourceType: (data['sourceType'] ?? 'unknown').toString(),
      content: (data['content'] ?? '').toString(),
      capturedAt: parseDate(
        data['capturedAt'],
        fallback: createdAt,
      ),
      visibility: (data['visibility'] ?? 'private').toString(),
      media: mediaList,
      aiInsights:
          (data['aiInsights'] as Map<String, dynamic>?)?.map((key, value) {
        return MapEntry(key.toString(), value);
      }),
      aiStatus: (data['aiInsightsStatus'] ?? 'pending').toString(),
      aiStatusDetail: data['aiInsightsError']?.toString(),
      tags: (data['tags'] as List<dynamic>? ?? [])
          .map((tag) => tag.toString())
          .toList(),
      authorName: data['authorName']?.toString(),
      authorPhotoUrl: data['authorPhotoUrl']?.toString(),
    );
  }
}

class MilestoneVaultMedia {
  const MilestoneVaultMedia({
    required this.url,
    required this.type,
    this.storagePath,
    this.thumbnailUrl,
  });

  final String url;
  final String type;
  final String? storagePath;
  final String? thumbnailUrl;

  factory MilestoneVaultMedia.fromMap(Map<String, dynamic> map) {
    return MilestoneVaultMedia(
      url: (map['url'] ?? '').toString(),
      type: (map['type'] ?? 'image').toString(),
      storagePath: map['storagePath']?.toString(),
      thumbnailUrl: map['thumbnailUrl']?.toString(),
    );
  }
}

class MilestoneTimelineSection {
  const MilestoneTimelineSection({
    required this.date,
    required this.entries,
  });

  final DateTime date;
  final List<MilestoneVaultEntry> entries;
}

class MilestoneVaultController extends GetxController {
  MilestoneVaultController({
    FirestoreService? firestoreService,
    FirebaseAuthService? authService,
  })  : _firestoreService = firestoreService ?? Get.find<FirestoreService>(),
         _authService = authService ?? Get.find<FirebaseAuthService>();

  final FirestoreService _firestoreService;
  final FirebaseAuthService _authService;

  final RxList<MilestoneVaultEntry> entries = <MilestoneVaultEntry>[].obs;
  final RxList<MilestoneVaultEntry> filteredEntries =
      <MilestoneVaultEntry>[].obs;
  final RxList<MilestoneTimelineSection> timelineSections =
      <MilestoneTimelineSection>[].obs;

  final RxBool isLoading = true.obs;
  final RxString selectedType = 'all'.obs;
  final RxString searchQuery = ''.obs;
  final Rx<DateTimeRange?> selectedDateRange = Rx<DateTimeRange?>(null);
  final RxMap<String, int> themeCounts = <String, int>{}.obs;
  final RxList<String> availableTypes = <String>['all'].obs;

  StreamSubscription<QuerySnapshot>? _subscription;
  bool _didAttemptGratitudeBackfill = false;

  @override
  void onInit() {
    super.onInit();
    _subscribeToEntries();
    unawaited(_backfillGratitudePostsToVault());

    everAll(
      [entries, selectedType, searchQuery, selectedDateRange],
      (_) => _applyFilters(),
    );
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }

  void _subscribeToEntries() {
    final user = _authService.currentUser;
    if (user == null) {
      isLoading.value = false;
      entries.clear();
      filteredEntries.clear();
      return;
    }

    _subscription = _firestoreService
        .getMilestoneVaultEntries(user.uid)
        .listen((snapshot) {
      final docs = snapshot.docs;
      final parsed =
          docs.map(MilestoneVaultEntry.fromDocument).toList(growable: false);
      entries.assignAll(parsed);
      availableTypes.assignAll(
        [
          'all',
          ...parsed
              .map((entry) => entry.sourceType)
              .toSet()
              .toList()
              ..sort(),
        ],
      );
      isLoading.value = false;
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint('Failed to load milestone vault entries: $error');
      isLoading.value = false;
    });
  }

  Future<void> _backfillGratitudePostsToVault() async {
    if (_didAttemptGratitudeBackfill) return;
    _didAttemptGratitudeBackfill = true;

    final user = _authService.currentUser;
    if (user == null) return;

    DateTime parseDate(dynamic value, {DateTime? fallback}) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
      return fallback ?? DateTime.now();
    }

    List<Map<String, dynamic>> coerceMedia(dynamic raw) {
      if (raw is! Iterable) return <Map<String, dynamic>>[];
      return raw
          .map((item) => item is Map ? Map<String, dynamic>.from(item) : null)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }

    try {
      final snap = await _firestoreService.fetchRecentUserGratitudePosts(
        user.uid,
        limit: 100,
      );

      for (final doc in snap.docs) {
        final data = doc.data();
        final content = (data['content'] ?? '').toString();
        final createdAt = parseDate(data['createdAt']);
        final isPublic = data['isPublic'] == true;
        final media = coerceMedia(data['media']);
        final authorName = (data['authorName'] ?? 'You').toString();
        final authorPhotoUrl = (data['authorPhotoUrl'] ?? '').toString().trim();

        final trimmedContent = content.trim();
        final hasText = trimmedContent.isNotEmpty;

        final entry = <String, dynamic>{
          'sourceType': 'gratitude_post',
          'sourceId': doc.id,
          'content': trimmedContent,
          'capturedAt': createdAt,
          'visibility': isPublic ? 'public' : 'private',
          'media': media,
          'authorName': authorName,
          if (authorPhotoUrl.isNotEmpty) 'authorPhotoUrl': authorPhotoUrl,
          'tags': ['gratitude', if (isPublic) 'community'],
          'sourceMetadata': {'mediaCount': media.length, 'hasText': hasText},
          'aiInsightsStatus': hasText ? 'queued' : 'skipped',
        };

        if (!hasText) {
          entry['aiInsightsReason'] = 'no_content';
        }

        await _firestoreService.upsertMilestoneVaultEntryForSource(
          uid: user.uid,
          sourceType: 'gratitude_post',
          sourceId: doc.id,
          entry: entry,
        );
      }
    } catch (e) {
      debugPrint('Milestone vault backfill failed: $e');
    }
  }

  void setSelectedType(String type) {
    selectedType.value = type;
  }

  void clearFilters() {
    selectedType.value = 'all';
    searchQuery.value = '';
    selectedDateRange.value = null;
  }

  void setSearchQuery(String value) {
    searchQuery.value = value;
  }

  void setDateRange(DateTimeRange? range) {
    selectedDateRange.value = range;
  }

  void _applyFilters() {
    final query = searchQuery.value.toLowerCase().trim();
    final type = selectedType.value;
    final range = selectedDateRange.value;

    var results = entries.toList(growable: false);

    if (type != 'all') {
      results =
          results.where((entry) => entry.sourceType == type).toList(growable: false);
    }

    if (range != null) {
      final start = DateTime(range.start.year, range.start.month, range.start.day);
      final end = DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59);
      results = results
          .where(
            (entry) =>
                entry.capturedAt.isAfter(start) &&
                entry.capturedAt.isBefore(end),
          )
          .toList(growable: false);
    }

    if (query.isNotEmpty) {
      results = results.where((entry) {
        final contentMatch = entry.content.toLowerCase().contains(query);
        final themeMatch = entry.primaryTheme.toLowerCase().contains(query);
        final celebrationMatch = entry.celebrations
            .any((item) => item.toLowerCase().contains(query));
        final growthMatch = entry.growthEdges
            .any((item) => item.toLowerCase().contains(query));
        final tagMatch =
            entry.tags.any((tag) => tag.toLowerCase().contains(query));
        return contentMatch ||
            themeMatch ||
            celebrationMatch ||
            growthMatch ||
            tagMatch;
      }).toList(growable: false);
    }

    results.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));

    filteredEntries.assignAll(results);
    _recalculateThemeCounts();
    _rebuildTimelineSections();
  }

  void _recalculateThemeCounts() {
    final Map<String, int> counts = <String, int>{};
    for (final entry in filteredEntries) {
      final theme = entry.primaryTheme.isEmpty
          ? (entry.celebrations.isNotEmpty ? 'Celebration' : 'Reflection')
          : entry.primaryTheme;
      counts.update(theme, (value) => value + 1, ifAbsent: () => 1);
    }
    themeCounts.assignAll(counts);
  }

  void _rebuildTimelineSections() {
    final Map<String, List<MilestoneVaultEntry>> grouped =
        <String, List<MilestoneVaultEntry>>{};

    for (final entry in filteredEntries) {
      final local = entry.capturedAt.toLocal();
      final key = '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => <MilestoneVaultEntry>[]).add(entry);
    }

    final sections = grouped.entries.map((item) {
      final entriesForDay = List<MilestoneVaultEntry>.from(item.value)
        ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
      final referenceDate = entriesForDay.first.capturedAt;
      return MilestoneTimelineSection(
        date: referenceDate,
        entries: entriesForDay,
      );
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    timelineSections.assignAll(sections);
  }

  Future<void> shareEntry(MilestoneVaultEntry entry) async {
    final buffer = StringBuffer()
      ..writeln('Milestone Reflection')
      ..writeln('Date: ${_formatDate(entry.capturedAt)}')
      ..writeln('Theme: ${entry.primaryTheme.isEmpty ? 'Growth' : entry.primaryTheme}')
      ..writeln('Mood: ${entry.emotionalTone.isEmpty ? 'Reflective' : entry.emotionalTone}')
      ..writeln('')
      ..writeln(entry.content.trim());

    if (entry.celebrations.isNotEmpty) {
      buffer
        ..writeln('')
        ..writeln('Celebrations:')
        ..writeln('• ${entry.celebrations.join('\n• ')}');
    }

    if (entry.supportiveAffirmation.isNotEmpty) {
      buffer
        ..writeln('')
        ..writeln('Affirmation: ${entry.supportiveAffirmation}');
    }

    if (entry.suggestedMicroStep.isNotEmpty) {
      buffer
        ..writeln('')
        ..writeln('Next Step: ${entry.suggestedMicroStep}');
    }

    await Share.share(buffer.toString());
  }

  Future<void> shareCurrentProgress() async {
    if (filteredEntries.isEmpty) {
      Get.snackbar(
        'Milestone Vault',
        'No entries to share yet. Write a gratitude post to begin!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFFA000),
        colorText: Colors.white,
      );
      return;
    }

    final entriesToShare =
        filteredEntries.length > 5 ? filteredEntries.take(5) : filteredEntries;

    final themesSummary = themeCounts.entries
        .map((entry) => '${entry.key} (${entry.value})')
        .join(', ');

    final buffer = StringBuffer()
      ..writeln('Milestone Vault Progress Report')
      ..writeln('Entries Considered: ${filteredEntries.length}')
      ..writeln('Date Range: ${_describeDateRange()}')
      ..writeln('Themes: ${themesSummary.isEmpty ? 'Discovering new patterns' : themesSummary}')
      ..writeln('')
      ..writeln('Highlights:');

    for (final entry in entriesToShare) {
      buffer
        ..writeln('- ${_formatDate(entry.capturedAt)} • ${entry.primaryTheme.isEmpty ? 'Growth' : entry.primaryTheme}')
        ..writeln('  ${entry.supportiveAffirmation.isNotEmpty ? entry.supportiveAffirmation : entry.content.trim()}')
        ..writeln('');
    }

    await Share.share(buffer.toString().trim());
  }

  String _describeDateRange() {
    final range = selectedDateRange.value;
    if (range == null) {
      if (entries.isEmpty) {
        return 'No entries archived yet';
      }
      final newest = entries.first.capturedAt;
      final oldest = entries.last.capturedAt;
      if (_isSameDay(newest, oldest)) {
        return _formatDate(newest);
      }
      return '${_formatDate(oldest)} - ${_formatDate(newest)}';
    }
    if (_isSameDay(range.start, range.end)) {
      return _formatDate(range.start);
    }
    return '${_formatDate(range.start)} - ${_formatDate(range.end)}';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDate(DateTime dateTime) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dateTime.toLocal();
    final month = monthNames[local.month - 1];
    final day = local.day.toString().padLeft(2, '0');
    return '$month $day, ${local.year}';
  }
}
