class VerificationQuestion {
  final String id;
  final String prompt;
  final List<String> options;

  const VerificationQuestion({
    required this.id,
    required this.prompt,
    required this.options,
  });

  factory VerificationQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions
              .where((e) => e != null)
              .map((e) => e.toString())
              .where((s) => s.trim().isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return VerificationQuestion(
      id: (json['id'] ?? '').toString(),
      prompt: (json['prompt'] ?? '').toString(),
      options: options,
    );
  }
}
