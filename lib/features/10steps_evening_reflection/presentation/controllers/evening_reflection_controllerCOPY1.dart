import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/models/reflection_models.dart';

class EveningReflectionController extends GetxController {
  final currentQuestionIndex = 0.obs;
  final answers = <int, ReflectionAnswer>{}.obs;
  final showFollowup = false.obs;
  final selectedAffirmation = ''.obs;
  final isCompleted = false.obs;
  final showAISummary = false.obs;

  // Text controllers for followup questions
  final Map<int, TextEditingController> textControllers = {};

  @override
  void onInit() {
    super.onInit();
    // Initialize text controllers for questions with followups
    for (var question in ReflectionData.questions) {
      if (question.hasFollowup || question.type == QuestionType.textInput) {
        textControllers[question.id] = TextEditingController();
      }
    }
  }

  @override
  void onClose() {
    // Dispose all text controllers
    for (var controller in textControllers.values) {
      controller.dispose();
    }
    super.onClose();
  }

  ReflectionQuestion get currentQuestion {
    return ReflectionData.questions[currentQuestionIndex.value];
  }

  double get progress {
    return (currentQuestionIndex.value + 1) / ReflectionData.questions.length;
  }

  void startReflection() {
    currentQuestionIndex.value = 0;
    answers.clear();
    selectedAffirmation.value = '';
    isCompleted.value = false;
    showAISummary.value = false;
    showFollowup.value = false;

    // Clear all text controllers
    for (var controller in textControllers.values) {
      controller.clear();
    }
  }

  void selectOption(String option, {bool singleSelect = false}) {
    final questionId = currentQuestion.id;
    final currentAnswer = answers[questionId];

    if (singleSelect) {
      // Single select - replace existing selection
      answers[questionId] = ReflectionAnswer(
        questionId: questionId,
        selectedOptions: [option],
      );
    } else {
      // Multi-select - toggle option
      final existingOptions = currentAnswer?.selectedOptions ?? [];
      final newOptions = List<String>.from(existingOptions);

      if (newOptions.contains(option)) {
        newOptions.remove(option);
      } else {
        newOptions.add(option);
      }

      answers[questionId] = ReflectionAnswer(
        questionId: questionId,
        selectedOptions: newOptions,
      );
    }

    // Check if we should show followup
    _checkFollowup(option);
  }

  void selectYesNoSomewhat(String value) {
    final questionId = currentQuestion.id;

    answers[questionId] = ReflectionAnswer(
      questionId: questionId,
      selectedOptions: [value],
    );

    // Show followup for Q2 (boundaries) if not "yes"
    // Show followup for Q4 (amends) if "yes"
    if (questionId == 2 && (value == 'no' || value == 'somewhat')) {
      showFollowup.value = true;
    } else if (questionId == 4 && value == 'yes') {
      showFollowup.value = true;
    } else {
      showFollowup.value = false;
    }
  }

  void _checkFollowup(String option) {
    // Question 5: Show followup if "Yes, but not tonight" is selected
    if (currentQuestion.id == 5 && option.contains('Yes, but not tonight')) {
      showFollowup.value = true;
    } else if (currentQuestion.id == 5) {
      showFollowup.value = false;
    }
  }

  void selectAffirmationOption(String affirmation) {
    selectedAffirmation.value = affirmation;
    final questionId = currentQuestion.id;

    answers[questionId] = ReflectionAnswer(
      questionId: questionId,
      selectedOptions: [affirmation],
    );
  }

  bool isOptionSelected(String option) {
    final answer = answers[currentQuestion.id];
    return answer?.selectedOptions.contains(option) ?? false;
  }

  String get selectedYesNoSomewhat {
    final answer = answers[currentQuestion.id];
    return answer?.selectedOptions.isNotEmpty == true
        ? answer!.selectedOptions.first
        : '';
  }

  void saveTextInput() {
    final questionId = currentQuestion.id;
    final controller = textControllers[questionId];

    if (controller != null) {
      final currentAnswer =
          answers[questionId] ?? ReflectionAnswer(questionId: questionId);

      answers[questionId] = ReflectionAnswer(
        questionId: questionId,
        selectedOptions: currentAnswer.selectedOptions,
        textInput: controller.text,
      );
    }
  }

  void nextQuestion() {
    saveTextInput();

    if (currentQuestionIndex.value < ReflectionData.questions.length - 1) {
      currentQuestionIndex.value++;
      showFollowup.value = false;
    } else {
      // Last question - complete reflection
      completeReflection();
    }
  }

  void skipQuestion() {
    nextQuestion();
  }

  void completeReflection() {
    saveTextInput();
    isCompleted.value = true;

    // Auto-show AI summary after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (isCompleted.value) {
        showAISummary.value = true;
      }
    });
  }

  void reset() {
    currentQuestionIndex.value = 0;
    answers.clear();
    selectedAffirmation.value = '';
    isCompleted.value = false;
    showAISummary.value = false;
    showFollowup.value = false;

    for (var controller in textControllers.values) {
      controller.clear();
    }
  }

  String generateAISummary() {
    // This would call your AI service in production
    // For now, return a gentle message
    return "Stay open, stay kind, and rest well.";
  }
}
