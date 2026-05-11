import 'package:flutter/foundation.dart';

@immutable
class StepQuestion {
  final String id;
  final String label;
  final String prompt;
  final int stepNumber;
  final String? category;
  final String? sublabel; // NEW: Added sublabel support

  const StepQuestion({
    required this.id,
    required this.label,
    required this.prompt,
    required this.stepNumber,
    this.category,
    this.sublabel, // NEW: Optional sublabel for additional context
  });
}
