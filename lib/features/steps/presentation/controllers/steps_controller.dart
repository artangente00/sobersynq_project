import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '../../../../routes/app_routes.dart';

class RecoveryStep {
  final int number;
  final String title;
  final String subtitle;
  final String description;

  RecoveryStep({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.description,
  });
}

class StepsController extends GetxController {
  final RxInt currentStep = 1.obs;
  final RxString journalContent = ''.obs;
  final RxInt wordCount = 0.obs;
  final RxInt characterCount = 0.obs;
  final RxBool isAutoSaving = true.obs;
  final RxBool isLoading = false.obs;
  final TextEditingController journalController = TextEditingController();

  // 12 Steps data
  final List<RecoveryStep> steps = [

    RecoveryStep(
      number: 1,
      title: 'Honesty & Acceptance',
      subtitle: 'Admitting powerlessness',
      description: 'Step 1 invites us to acknowledge our powerlessness over addiction and recognize that our lives have become unmanageable. This isn\'t about weakness—it\'s about honest self-assessment. Reflect on specific moments when you realized you had lost control. What did powerlessness look like in your life? How has this admission opened the door to healing?',
    ),

    RecoveryStep(
      number: 2,
      title: 'Hope & Belief',
      subtitle: 'Coming to believe in a Higher Power',
      description: 'Step 2 opens the door to hope by recognizing that a power greater than ourselves can restore us to sanity. Reflect on what hope means to you now. How has your understanding of a Higher Power evolved? What signs of restoration have you noticed in your life?',
    ),

    RecoveryStep(
      number: 3,
      title: 'Surrender & Trust',
      subtitle: 'Making a decision to turn our will over',
      description: 'Step 3 is about making a conscious decision to surrender our will and life to the care of a Higher Power. Reflect on what surrender means to you. How has letting go of control brought you peace? What does trust look like in your recovery journey?',
    ),

    RecoveryStep(
      number: 4,
      title: 'Self-Examination',
      subtitle: 'Making a searching and fearless moral inventory',
      description: 'Step 4 is a courageous journey of self-discovery. Reflect on your character strengths and areas for growth. What patterns have you discovered about yourself? How has this honest self-assessment helped you grow?',
    ),

    RecoveryStep(
      number: 5,
      title: 'Honesty & Confession',
      subtitle: 'Admitting our wrongs to ourselves and others',
      description: 'Step 5 is about the freedom that comes from honest confession. Reflect on the relief you felt when you shared your truth. How has being honest with yourself and others changed your relationships?',
    ),

    RecoveryStep(
      number: 6,
      title: 'Willingness & Readiness',
      subtitle: 'Becoming entirely ready to have defects removed',
      description: 'Step 6 is about developing the willingness to change. Reflect on what you\'re ready to let go of. What character defects are you willing to work on? How has your readiness grown?',
    ),

    RecoveryStep(
      number: 7,
      title: 'Humility & Prayer',
      subtitle: 'Humbly asking for our defects to be removed',
      description: 'Step 7 is about humility and asking for help. Reflect on what humility means to you. How has asking for help changed your perspective? What defects have you seen removed from your life?',
    ),

    RecoveryStep(
      number: 8,
      title: 'Amends List',
      subtitle: 'Making a list of persons we have harmed',
      description: 'Step 8 is about taking responsibility for our actions. Reflect on the people you\'ve harmed and how. What have you learned about the impact of your actions on others? How has this awareness changed you?',
    ),

    RecoveryStep(
      number: 9,
      title: 'Making Amends',
      subtitle: 'Making direct amends wherever possible',
      description: 'Step 9 is about taking action to repair relationships. Reflect on the amends you\'ve made. What have you learned about forgiveness and reconciliation? How has making amends healed you?',
    ),

    RecoveryStep(
      number: 10,
      title: 'Daily Inventory',
      subtitle: 'Continuing to take personal inventory',
      description: 'Step 10 is about ongoing self-awareness and growth. Reflect on your daily practice of self-examination. How has regular inventory helped you stay on track? What patterns do you notice?',
    ),

    RecoveryStep(
      number: 11,
      title: 'Spiritual Connection',
      subtitle: 'Seeking through prayer and meditation',
      description: 'Step 11 is about deepening your spiritual connection. Reflect on your prayer and meditation practice. How has your relationship with your Higher Power grown? What spiritual insights have you gained?',
    ),

    RecoveryStep(
      number: 12,
      title: 'Service & Carrying the Message',
      subtitle: 'Having had a spiritual awakening, carrying the message',
      description: 'Step 12 is about giving back and helping others. Reflect on how you\'ve been of service to others. How has helping others strengthened your own recovery? What message do you have to share?',
    ),

  ];

  @override
  void onInit() {
    super.onInit();
    _setupJournalListener();
  }

  @override
  void onClose() {
    journalController.dispose();
    super.onClose();
  }

  void _setupJournalListener() {
    journalController.addListener(() {
      journalContent.value = journalController.text;
      _updateCounts();
    });
  }

  void _updateCounts() {
    final text = journalController.text;
    wordCount.value = text.trim().isEmpty ? 0 : text.trim().split(' ').length;
    characterCount.value = text.length;
  }

  void setCurrentStep(int stepNumber) {
    currentStep.value = stepNumber;
    // Auto-save current content before switching
    _autoSave();
  }

  RecoveryStep getCurrentStep() {
    return steps.firstWhere((step) => step.number == currentStep.value);
  }

  void _autoSave() {
    if (isAutoSaving.value && journalContent.value.isNotEmpty) {
      // Simulate auto-saving
      print('Auto-saving journal content for Step ${currentStep.value}');
    }
  }

  void saveDraft() {
    isLoading.value = true;
    
    // Simulate saving
    Future.delayed(const Duration(seconds: 1), () {
      isLoading.value = false;
      Get.snackbar(
        'Draft Saved',
        'Your journal entry has been saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    });
  }

  void downloadPDF() {
    isLoading.value = true;
    
    // Simulate PDF generation
    Future.delayed(const Duration(seconds: 2), () {
      isLoading.value = false;
      Get.snackbar(
        'PDF Downloaded',
        'Your journal entry has been downloaded as PDF.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
      );
    });
  }

  void shareWithSponsor() {
    if (journalContent.value.trim().isEmpty) {
      Get.snackbar(
        'Empty Journal',
        'Please write something before sharing with your sponsor.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    
    // Simulate sharing
    Future.delayed(const Duration(seconds: 1), () {
      isLoading.value = false;
      Get.snackbar(
        'Shared with Sponsor',
        'Your journal entry has been shared with your sponsor.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    });
  }

  void startVoiceInput() {
    Get.snackbar(
      'Voice Input',
      'Voice input feature coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  void toggleKeyboard() {
    Get.snackbar(
      'Keyboard Toggle',
      'Keyboard toggle feature coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  void goBack() {
    Get.back();
  }

  void selectStep(int stepNumber) {
    currentStep.value = stepNumber;
    // Auto-save current content before switching
    _autoSave();
  }

  void toggleStepCompletion(int stepNumber) {
    if (stepNumber == currentStep.value) {
      // Complete current step and move to next
      if (currentStep.value < 12) {
        currentStep.value++;
      }
    } else if (stepNumber < currentStep.value) {
      // Go back to a previous step
      currentStep.value = stepNumber;
    }
  }

  void viewAllSteps() {
    Get.toNamed(AppRoutes.stepsDetail);
  }

  void downloadJournal() {
    Get.snackbar(
      'Download',
      'Download feature coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }
}
