import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:sober_synq/core/models/reflection_models.dart';

class EveningReflectionController extends GetxController {
  // Firestore & Auth
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final currentQuestionIndex = 0.obs;
  final answers = <int, ReflectionAnswer>{}.obs;
  final showFollowup = false.obs;
  final selectedAffirmation = ''.obs;
  final isCompleted = false.obs;
  final showAISummary = false.obs;
  final isGeneratingAI = false.obs;
  final aiSummary = ''.obs;

  // Text controllers for followup questions
  final Map<int, TextEditingController> textControllers = {};

  String? get userId => _auth.currentUser?.uid;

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
    isGeneratingAI.value = false;
    aiSummary.value = '';

    // Add a placeholder to trigger transition from landing screen
    answers[-1] = ReflectionAnswer(questionId: -1, selectedOptions: []);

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

  Future<void> completeReflection() async {
    saveTextInput();
    isCompleted.value = true;

    // Generate AI summary immediately
    await generateAISummary();

    // Save to Firestore
    await saveReflectionToDatabase();

    // Auto-show AI summary after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (isCompleted.value) {
        showAISummary.value = true;
      }
    });
  }

  Future<void> generateAISummary() async {
    isGeneratingAI.value = true;

    try {
      // Build context from answers for AI
      final reflectionContext = _buildReflectionContext();

      // Call your AI service (Celion/Claude)
      final summary = await _callCelionAPI(reflectionContext);

      aiSummary.value = summary;
    } catch (e) {
      // Fallback to gentle default message
      aiSummary.value = "Stay open, stay kind, and rest well.";
      debugPrint('Error generating AI summary: $e');
    } finally {
      isGeneratingAI.value = false;
    }
  }

  String _buildReflectionContext() {
    final buffer = StringBuffer();

    answers.forEach((questionId, answer) {
      if (questionId == -1) return; // Skip placeholder

      try {
        final question = ReflectionData.questions.firstWhere(
          (q) => q.id == questionId,
        );

        final questionText = question.question;
        buffer.writeln('Q$questionId: $questionText');

        if (answer.selectedOptions.isNotEmpty) {
          final answerText = answer.selectedOptions.join(', ');
          buffer.writeln('A: $answerText');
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

  Future<String> _callCelionAPI(String context) async {
    // Simulate API call delay
    await Future.delayed(const Duration(seconds: 2));

    // TODO: Implement actual API call to Celion
    // Example:
    /*
    final response = await http.post(
      Uri.parse('YOUR_API_ENDPOINT/celion/evening-reflection'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'context': context,
        'userId': userId,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['affirmation'] ?? "Stay open, stay kind, and rest well.";
    }
    */

    // Temporary fallback
    return "Stay open, stay kind, and rest well.";
  }

  Future<void> saveReflectionToDatabase() async {
    print('🔍 ==========================================');
    print('🔍 saveReflectionToDatabase called');
    print('🔍 userId: $userId');

    if (userId == null) {
      print('❌ userId is null - user not logged in!');
      print('🔍 ==========================================');
      return;
    }

    try {
      final timestamp = DateTime.now();
      final dateString = timestamp.toString().split(' ')[0]; // YYYY-MM-DD

      // Convert answers to JSON-serializable format
      final answersMap = <String, dynamic>{};
      answers.forEach((questionId, answer) {
        if (questionId == -1) return; // Skip placeholder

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

      print('🔍 Reflection data: $reflectionData');
      print('🔍 Firestore path: users/$userId/evening_reflections/$dateString');
      print('🔍 About to save to Firestore...');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('evening_reflections')
          .doc(dateString)
          .set(reflectionData);

      print('✅ Reflection saved successfully to Firestore!');
      print('🔍 ==========================================');

      Get.snackbar(
        'Saved',
        'Your evening reflection has been saved.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      print('❌ Error saving reflection: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('🔍 ==========================================');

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
