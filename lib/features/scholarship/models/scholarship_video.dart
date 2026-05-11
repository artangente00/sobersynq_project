import 'verification_question.dart';

class ScholarshipVideo {
  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final String? thumbnailUrl;
  final int durationSeconds;
  final String? advertiserId;
  final List<VerificationQuestion> questions;

  const ScholarshipVideo({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    this.thumbnailUrl,
    required this.durationSeconds,
    this.advertiserId,
    required this.questions,
  });

  factory ScholarshipVideo.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['questions'];
    final questions = rawQuestions is List
        ? rawQuestions
              .whereType<Map>()
              .map(
                (e) =>
                    VerificationQuestion.fromJson(Map<String, dynamic>.from(e)),
              )
              .where((q) => q.id.trim().isNotEmpty && q.options.isNotEmpty)
              .toList(growable: false)
        : const <VerificationQuestion>[];

    return ScholarshipVideo(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      videoUrl: (json['videoUrl'] ?? '').toString(),
      thumbnailUrl: (json['thumbnailUrl'] as Object?)?.toString(),
      durationSeconds: _asInt(json['durationSeconds']),
      advertiserId: (json['advertiserId'] as Object?)?.toString(),
      questions: questions,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.round();
    return int.tryParse((value ?? '').toString()) ?? 0;
  }
}
