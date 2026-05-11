import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'growth_summary_service.dart';

class OracleContextService extends GetxService {
  static const int _maxEntries = 10;
  static const int _maxMilestones = 5;
  static const int _maxChars = 200;
  static const Duration _cacheTtl = Duration(minutes: 5);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GrowthSummaryService _growth = Get.find<GrowthSummaryService>();

  // In-memory context cache — keyed by uid.
  final Map<String, String> _contextCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};

  /// Builds a compact context string from recent gratitude posts and milestones.
  /// Result is cached for 5 minutes per user to avoid Firestore reads on every message.
  Future<String> buildContextForQuestion(String uid, String userMessage) async {
    final cached = _contextCache[uid];
    final ts = _cacheTimestamps[uid];
    if (cached != null && ts != null && DateTime.now().difference(ts) < _cacheTtl) {
      return cached;
    }

    final gratitude = await _fetchGratitudeEntries(uid);
    final milestones = await _fetchMilestones(uid);
    Map<String, dynamic>? growthSummary;
    try {
      growthSummary = await _growth.fetchOrGenerate(uid);
    } catch (e) {
      growthSummary = null;
    }

    final buffer = StringBuffer();
    if (gratitude.isNotEmpty) {
      buffer.writeln('Recent gratitude:');
      for (final entry in gratitude) {
        buffer.writeln('- ${entry['date']}: ${entry['content']}');
      }
    }

    if (milestones.isNotEmpty) {
      buffer.writeln('Recent milestones:');
      for (final entry in milestones) {
        buffer.writeln('- ${entry['date']}: ${entry['content']}');
      }
    }

    final summaryText = growthSummary?['summaryText']?.toString().trim();
    if (summaryText != null && summaryText.isNotEmpty) {
      buffer.writeln('Growth summary (past ${growthSummary?['lookbackDays'] ?? 30} days):');
      buffer.writeln(summaryText);
    }

    // If nothing fetched, return empty; caller can skip adding context.
    final result = buffer.toString().trim();
    _contextCache[uid] = result;
    _cacheTimestamps[uid] = DateTime.now();
    return result;
  }

  Future<List<Map<String, String>>> _fetchGratitudeEntries(String uid) async {
    final snapshot = await _firestore
        .collection('gratitude_posts')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(_maxEntries)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final ts = data['createdAt'];
      final date = ts is Timestamp ? ts.toDate().toIso8601String() : '';
      final content = (data['content'] ?? '').toString().trim();
      return {
        'date': date,
        'content': _truncate(content),
      };
    }).toList();
  }

  Future<List<Map<String, String>>> _fetchMilestones(String uid) async {
    final snapshot = await _firestore
        .collection('milestone_vault')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(_maxMilestones)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final ts = data['createdAt'] ?? data['capturedAt'];
      final date = ts is Timestamp ? ts.toDate().toIso8601String() : '';
      final content = (data['content'] ?? data['primary_theme'] ?? '')
          .toString()
          .trim();
      return {
        'date': date,
        'content': _truncate(content),
      };
    }).toList();
  }

  String _truncate(String value) {
    if (value.length <= _maxChars) return value;
    return '${value.substring(0, _maxChars)}...';
  }
}
