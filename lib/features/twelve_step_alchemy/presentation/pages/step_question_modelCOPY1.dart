import 'package:flutter/foundation.dart';

@immutable
class StepQuestion {
  final String id;
  final String label;
  final String prompt;
  final int stepNumber;
  final String? category;

  const StepQuestion({
    required this.id,
    required this.label,
    required this.prompt,
    required this.stepNumber,
    this.category,
  });
}
