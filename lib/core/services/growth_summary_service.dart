import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

/// Builds and caches lightweight growth summaries so we don't have to stuff
/// long histories into prompts. Summaries include basic counts, top themes,
/// and a few highlights pulled from recent milestones.
class GrowthSummaryService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const int _maxGratitude = 50;
  static const int _maxMilestones = 30;
  static const Duration _lookback = Duration(days: 30);
  static const Duration _staleAfter = Duration(hours: 24);

  CollectionReference<Map<String, dynamic>> get _summaryCollection =>
      _firestore.collection('growth_summaries');

  Future<Map<String, dynamic>?> fetchLatest(String uid) async {
    final doc = await _summaryCollection.doc(uid).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  Future<Map<String, dynamic>> fetchOrGenerate(String uid) async {
    final existing = await fetchLatest(uid);
    if (existing != null) {
      final ts = existing['updatedAt'];
      final updated =
          ts is Timestamp ? ts.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
      if (DateTime.now().difference(updated) < _staleAfter) {
        return existing;
      }
    }

    final generated = await _generate(uid);
    await _summaryCollection.doc(uid).set(generated, SetOptions(merge: true));
    return generated;
  }

  Future<Map<String, dynamic>> _generate(String uid) async {
    final now = DateTime.now();
    final cutoff = now.subtract(_lookback);

    final gratitudeSnap = await _firestore
        .collection('gratitude_posts')
        .where('uid', isEqualTo: uid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('createdAt', descending: true)
        .limit(_maxGratitude)
        .get();

    final milestonesSnap = await _firestore
        .collection('milestone_vault')
        .where('uid', isEqualTo: uid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('createdAt', descending: true)
        .limit(_maxMilestones)
        .get();

    final gratitudeCount = gratitudeSnap.docs.length;
    final milestoneCount = milestonesSnap.docs.length;

    final Map<String, int> themeCounts = {};
    final Map<String, int> sentimentCounts = {'positive': 0, 'neutral': 0, 'negative': 0};
    final List<String> celebrations = [];
    final List<String> growthEdges = [];

    for (final doc in milestonesSnap.docs) {
      final data = doc.data();
      final ai = data['aiInsights'] as Map<String, dynamic>? ?? {};

      final primaryTheme = (ai['primary_theme'] ?? '').toString().trim();
      if (primaryTheme.isNotEmpty) {
        final key = primaryTheme.toLowerCase();
        themeCounts[key] = (themeCounts[key] ?? 0) + 1;
      }

      final tags = data['tags'];
      if (tags is Iterable) {
        for (final raw in tags) {
          final tag = raw.toString().toLowerCase();
          if (tag.isNotEmpty) {
            themeCounts[tag] = (themeCounts[tag] ?? 0) + 1;
          }
        }
      }

      final tone = (ai['emotional_tone'] ?? '').toString().toLowerCase();
      sentimentCounts[_classifySentiment(tone)] =
          (sentimentCounts[_classifySentiment(tone)] ?? 0) + 1;

      final cel = ai['celebrations'];
      if (cel is Iterable) {
        for (final c in cel) {
          if (celebrations.length >= 3) break;
          final text = c.toString().trim();
          if (text.isNotEmpty) celebrations.add(text);
        }
      }

      final edges = ai['growth_edges'];
      if (edges is Iterable) {
        for (final g in edges) {
          if (growthEdges.length >= 3) break;
          final text = g.toString().trim();
          if (text.isNotEmpty) growthEdges.add(text);
        }
      }
    }

    // Trim theme counts to top 5
    final topThemes = themeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final themeSummary = topThemes.take(5).map((e) => '${e.key} (${e.value})').join(', ');

    final sentimentSummary =
        'positive ${sentimentCounts['positive']}, neutral ${sentimentCounts['neutral']}, negative ${sentimentCounts['negative']}';

    final buffer = StringBuffer();
    buffer.writeln('Past 30 days: $gratitudeCount gratitude entries, $milestoneCount milestones.');
    if (themeSummary.isNotEmpty) {
      buffer.writeln('Top themes: $themeSummary.');
    }
    buffer.writeln('Mood mix: $sentimentSummary.');
    if (celebrations.isNotEmpty) {
      buffer.writeln('Wins: ${celebrations.join('; ')}');
    }
    if (growthEdges.isNotEmpty) {
      buffer.writeln('Growth edges: ${growthEdges.join('; ')}');
    }

    return {
      'uid': uid,
      'updatedAt': Timestamp.fromDate(now),
      'lookbackDays': _lookback.inDays,
      'summaryText': buffer.toString().trim(),
      'themeCounts': themeCounts,
      'sentimentCounts': sentimentCounts,
    };
  }

  String _classifySentiment(String tone) {
    if (tone.isEmpty) return 'neutral';
    if (_containsAny(tone, ['joy', 'grateful', 'hope', 'calm', 'peace', 'proud', 'positive'])) {
      return 'positive';
    }
    if (_containsAny(tone, ['sad', 'anger', 'anxious', 'fear', 'stress', 'overwhelm', 'tired'])) {
      return 'negative';
    }
    return 'neutral';
  }

  bool _containsAny(String text, List<String> needles) {
    for (final n in needles) {
      if (text.contains(n)) return true;
    }
    return false;
  }
}
