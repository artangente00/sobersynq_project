import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/verification_question.dart';
import '../../services/scholarship_service.dart';

class ScholarshipVerificationController extends GetxController {
  ScholarshipVerificationController({
    ScholarshipService? service,
    required this.sessionId,
    required this.questions,
  }) : _service = service ?? ScholarshipService();

  final ScholarshipService _service;
  final String sessionId;
  final List<VerificationQuestion> questions;

  final RxBool isSubmitting = false.obs;
  final RxString errorMessage = ''.obs;
  final RxInt attemptsUsed = 0.obs;
  final int maxAttempts = 2;

  final RxMap<String, int> selected = <String, int>{}.obs;

  bool get canSubmit =>
      !isSubmitting.value && selected.length == questions.length;

  void selectAnswer(String questionId, int optionIndex) {
    selected[questionId] = optionIndex;
  }

  Future<SubmitVerificationResponse?> submit() async {
    if (!canSubmit) return null;

    isSubmitting.value = true;
    errorMessage.value = '';
    try {
      final resp = await _service.submitVerification(
        sessionId: sessionId,
        answersByQuestionId: Map<String, int>.from(selected),
      );
      attemptsUsed.value = resp.attemptsUsed;
      return resp;
    } catch (e) {
      errorMessage.value = 'Could not verify your answers. Please try again.';
      Get.snackbar(
        'Verification',
        errorMessage.value,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.85),
        colorText: Colors.white,
      );
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
