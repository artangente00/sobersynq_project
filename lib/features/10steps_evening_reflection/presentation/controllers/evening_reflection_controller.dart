import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sober_synq/core/models/reflection_models.dart';
import 'package:sober_synq/core/services/grok_service.dart';
import 'package:sober_synq/routes/app_routes.dart';

class EveningReflectionController extends GetxController {
  // Firestore & Auth
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // OpenAI Service
  final GrokService _openAI = Get.find<GrokService>();

  final currentQuestionIndex = 0.obs;
  final answers = <int, ReflectionAnswer>{}.obs;
  final showFollowup = false.obs;
  final selectedAffirmation = ''.obs;
  final isCompleted = false.obs;
  final showAISummary = false.obs;
  final isGeneratingAI = false.obs;
  final aiSummary = ''.obs;

  // Daily lock state
  final isLoadingStatus = true.obs;
  final isCompletedToday = false.obs;
  final isAvailableNow = false.obs;

  // Text controllers for followup questions
  final Map<int, TextEditingController> textControllers = {};

  String? get userId => _auth.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    for (var question in ReflectionData.questions) {
      if (question.hasFollowup || question.type == QuestionType.textInput) {
        textControllers[question.id] = TextEditingController();
      }
    }
    checkDailyStatus();
  }

  @override
  void onClose() {
    for (var controller in textControllers.values) {
      controller.dispose();
    }
    super.onClose();
  }

  Future<void> checkDailyStatus() async {
    try {
      final now = DateTime.now();
      isAvailableNow.value = now.hour >= 19;

      final today = _todayString();
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString('evening_reflection_completed_date') == today) {
        isCompletedToday.value = true;
      }
      if (userId != null && !isCompletedToday.value) {
        final doc = await _firestore
            .collection('users')
            .doc(userId)
            .collection('evening_reflections')
            .doc(today)
            .get();
        if (doc.exists) isCompletedToday.value = true;
      }
    } catch (_) {} finally {
      isLoadingStatus.value = false;
    }
  }

  String _todayString() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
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
    isGeneratingAI.value = false;
    aiSummary.value = '';

    // Add a placeholder to trigger transition from landing screen
    answers[-1] = ReflectionAnswer(questionId: -1, selectedOptions: []);

    for (var controller in textControllers.values) {
      controller.clear();
    }
  }

  void selectOption(String option, {bool singleSelect = false}) {
    final questionId = currentQuestion.id;
    final currentAnswer = answers[questionId];

    if (singleSelect) {
      answers[questionId] = ReflectionAnswer(
        questionId: questionId,
        selectedOptions: [option],
      );
    } else {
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

    _checkFollowup(option);
  }

  void selectYesNoSomewhat(String value) {
    final questionId = currentQuestion.id;

    answers[questionId] = ReflectionAnswer(
      questionId: questionId,
      selectedOptions: [value],
    );

    if (questionId == 2 && (value == 'no' || value == 'somewhat')) {
      showFollowup.value = true;
    } else if (questionId == 4 && value == 'yes') {
      showFollowup.value = true;
    } else if (questionId == 7 && (value == 'yes' || value == 'somewhat')) {
      showFollowup.value = true;
    } else {
      showFollowup.value = false;
    }
  }

  void _checkFollowup(String option) {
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
      completeReflection();
    }
  }

  void previousQuestion() {
    if (currentQuestionIndex.value <= 0) return;
    saveTextInput();
    currentQuestionIndex.value--;
    showFollowup.value = false;
    _restoreFollowupForCurrentQuestion();
  }

  void _restoreFollowupForCurrentQuestion() {
    final qId = currentQuestion.id;
    final answer = answers[qId];
    if (answer == null || answer.selectedOptions.isEmpty) return;
    final sel = answer.selectedOptions.first;
    if (qId == 2 && (sel == 'no' || sel == 'somewhat')) {
      showFollowup.value = true;
    } else if (qId == 4 && sel == 'yes') {
      showFollowup.value = true;
    } else if (qId == 7 && (sel == 'yes' || sel == 'somewhat')) {
      showFollowup.value = true;
    } else if (qId == 5 &&
        answer.selectedOptions.any((o) => o.contains('Yes, but not tonight'))) {
      showFollowup.value = true;
    }
    // Restore text controller value for text-input questions
    final tc = textControllers[qId];
    if (tc != null && answer.textInput != null) {
      tc.text = answer.textInput!;
    }
  }

  void skipQuestion() {
    nextQuestion();
  }

  void navigateToHome() {
    Get.closeAllSnackbars();
    Get.offAllNamed(AppRoutes.home);
    isCompleted.value = false;
    showAISummary.value = false;
  }

  Future<void> completeReflection() async {
    saveTextInput();
    isCompleted.value = true;
    isCompletedToday.value = true;

    // Persist completion locally BEFORE any fallible async operations so that
    // checkDailyStatus() on the next visit always finds the key, even if the
    // Firestore write later fails or the controller is recreated.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('evening_reflection_completed_date', _todayString());
    } catch (_) {}

    await generateAISummary();
    await saveReflectionToDatabase();

    Future.delayed(const Duration(seconds: 3), () {
      if (isCompleted.value) {
        showAISummary.value = true;
      }
    });
  }

  Future<void> generateAISummary() async {
    isGeneratingAI.value = true;

    try {
      final reflectionContext = _buildReflectionContext();
      final summary = await _generateEveningInsight(reflectionContext);
      aiSummary.value = summary;
    } catch (e) {
      aiSummary.value = "Stay open, stay kind, and rest well.";
    } finally {
      isGeneratingAI.value = false;
    }
  }

  Future<String> _generateEveningInsight(String reflectionContext) async {
    if (!_openAI.isInitialized) {
      return "Stay open, stay kind, and rest well.";
    }

    try {
      final prompt = '''
You are Celion, the compassionate spiritual guide of SOBERSYNQ — a recovery support app.

A person has just completed their evening reflection. Their responses are below. Write a deeply personalized, emotionally resonant reflection that:
- Directly references their specific answers (their gratitude moment, challenges, cravings if any, amends if any, unfinished business)
- Mirrors their emotional tone and state as they described it
- Offers grounded, recovery-focused insight specific to what they shared
- Closes with one concrete, personal intention for tomorrow rooted in their answers

Evening Reflection:
$reflectionContext

Rules:
- 3–4 sentences, 60–90 words total
- Reference specific things they mentioned — never speak in generalities
- Do NOT use generic phrases like "Remember to take care of yourself" or "You are on a journey"
- If they mentioned cravings/triggers: acknowledge their strength in pausing to reflect instead
- If they expressed gratitude for a specific moment: amplify that moment by name
- Tone: warm, wise, spiritually grounded — like a sponsor who truly listened
- Do NOT start with "Today" or "I"

Write the reflection now:''';

      final response = await _openAI.generateResponse(prompt);

      String cleanedResponse = response.trim();
      if (cleanedResponse.startsWith('"') && cleanedResponse.endsWith('"')) {
        cleanedResponse = cleanedResponse.substring(
          1,
          cleanedResponse.length - 1,
        );
      }

      return cleanedResponse;
    } catch (e) {
      return "Stay open, stay kind, and rest well.";
    }
  }

  String _buildReflectionContext() {
    final buffer = StringBuffer();

    answers.forEach((questionId, answer) {
      if (questionId == -1) return;

      try {
        final question = ReflectionData.questions.firstWhere(
          (q) => q.id == questionId,
        );

        buffer.writeln('Q$questionId: ${question.question}');

        if (answer.selectedOptions.isNotEmpty) {
          buffer.writeln('A: ${answer.selectedOptions.join(', ')}');
        }

        if (answer.textInput?.isNotEmpty == true) {
          buffer.writeln('Additional: ${answer.textInput}');
        }

        buffer.writeln();
      } catch (e) {
        debugPrint('Could not find question with id: $questionId');
      }
    });

    return buffer.toString();
  }

  Future<void> saveReflectionToDatabase() async {
    if (userId == null) return;

    try {
      final timestamp = DateTime.now();
      final dateString = _todayString();

      final answersMap = <String, dynamic>{};
      answers.forEach((questionId, answer) {
        if (questionId == -1) return;

        answersMap[questionId.toString()] = {
          'questionId': answer.questionId,
          'selectedOptions': answer.selectedOptions,
          'textInput': answer.textInput,
        };
      });

      final reflectionData = {
        'userId': userId,
        'completedAt': timestamp,
        'date': dateString,
        'answers': answersMap,
        'aiSummary': aiSummary.value,
        'selectedAffirmation': selectedAffirmation.value,
        'stats': getReflectionStats(),
      };

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('evening_reflections')
          .doc(dateString)
          .set(reflectionData);

      // Persist completion locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('evening_reflection_completed_date', dateString);
      isCompletedToday.value = true;

      Get.snackbar(
        'Saved',
        'Your evening reflection has been saved.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save your reflection. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    }
  }

  Map<String, dynamic> getReflectionStats() {
    final totalQuestions = ReflectionData.questions.length;
    final answeredQuestions = answers.length - 1; // Subtract placeholder
    final completionRate = (answeredQuestions / totalQuestions) * 100;

    return {
      'total': totalQuestions,
      'answered': answeredQuestions,
      'completionRate': completionRate,
      'hasAISummary': aiSummary.value.isNotEmpty,
    };
  }

  void reset() {
    currentQuestionIndex.value = 0;
    answers.clear();
    selectedAffirmation.value = '';
    isCompleted.value = false;
    showAISummary.value = false;
    showFollowup.value = false;
    isGeneratingAI.value = false;
    aiSummary.value = '';

    for (var controller in textControllers.values) {
      controller.clear();
    }
  }
}
