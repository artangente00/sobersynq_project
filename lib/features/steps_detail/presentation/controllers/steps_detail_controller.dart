import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../../../../core/services/grok_service.dart';
import '../../../../core/services/config_service.dart';
import '../../../../core/services/firebase_auth_service.dart';

enum StepStatus { completed, inProgress, notStarted }

class Step {
  final int number;
  final String title;
  final String subtitle;
  final String description;
  final String motivationalText;
  final StepStatus status;
  final double progress; // 0.0 to 1.0
  final DateTime createdAt;

  Step({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.motivationalText,
    required this.status,
    this.progress = 0.0,
    required this.createdAt,
  });

  Step copyWith({
    int? number,
    String? title,
    String? subtitle,
    String? description,
    String? motivationalText,
    StepStatus? status,
    double? progress,
    DateTime? createdAt,
  }) {
    return Step(
      number: number ?? this.number,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      motivationalText: motivationalText ?? this.motivationalText,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class StepsDetailController extends GetxController {
  final GrokService _grokService = Get.find<GrokService>();
  final ConfigService _configService = Get.find<ConfigService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();

  final RxList<Step> steps = <Step>[].obs;
  final RxInt currentStep = 1.obs;
  final RxDouble overallProgress = 0.0.obs; // Start with 0% completed
  final RxBool isLoadingSteps = false.obs;
  final RxInt completedStepsCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    // Delay initialization to avoid build-time issues
    Future.delayed(Duration.zero, () {
      _loadGeneratedSteps();
    });
  }

  // Step management methods
  void _loadGeneratedSteps() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    try {
      final savedSteps = await _configService.getUserPreference(
        'generated_steps_detail_${currentUser.uid}',
      );
      if (savedSteps != null && savedSteps is List) {
        steps.value = savedSteps
            .map(
              (step) => Step(
                number: step['number'] ?? 0,
                title: step['title'] ?? '',
                subtitle: step['subtitle'] ?? '',
                description: step['description'] ?? '',
                motivationalText: step['motivationalText'] ?? '',
                status: StepStatus.values[step['status'] ?? 0],
                progress: (step['progress'] ?? 0.0).toDouble(),
                createdAt: DateTime.parse(
                  step['createdAt'] ?? DateTime.now().toIso8601String(),
                ),
              ),
            )
            .toList();
        _updateCompletedStepsCount();
        _updateOverallProgress();
      } else {
        // Generate initial steps if none exist
        await generateNewSteps();
      }
    } catch (e) {
      print('Error loading generated steps: $e');
      await generateNewSteps();
    }
  }

  Future<void> generateNewSteps() async {
    isLoadingSteps.value = true;

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        Get.snackbar('Error', 'Please sign in to generate steps');
        return;
      }

      // Get user profile for context
      final sobrietyDays = _calculateSobrietyDays();

      // Generate 6 random sobriety steps using OpenAI
      final stepsData = await _grokService.generateSobrietySteps(
        userMood: 'motivated',
        recoveryStage: _getRecoveryStage(sobrietyDays),
        sobrietyDays: sobrietyDays,
      );

      if (stepsData['steps'] != null) {
        final newSteps = <Step>[];
        final stepsList = stepsData['steps'] as List;

        for (int i = 0; i < 6 && i < stepsList.length; i++) {
          final step = stepsList[i];
          newSteps.add(
            Step(
              number: i + 1,
              title: step['title'] ?? 'Recovery Step ${i + 1}',
              subtitle: 'Personalized guidance',
              description:
                  step['description'] ?? 'A step towards your recovery journey',
              motivationalText:
                  step['motivationalText'] ?? 'You are stronger than you know',
              status: StepStatus.notStarted,
              progress: 0.0,
              createdAt: DateTime.now(),
            ),
          );
        }

        steps.value = newSteps;
        completedStepsCount.value = 0;
        overallProgress.value = 0.0;

        // Save to SharedPreferences
        await _saveStepsToPreferences();

        Get.snackbar(
          'New Journey Steps',
          '6 new personalized steps have been generated for your recovery journey!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF8B5CF6),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('Error generating steps: $e');
      Get.snackbar(
        'Error',
        'Failed to generate new steps. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } finally {
      isLoadingSteps.value = false;
    }
  }

  void startStep(int index) {
    if (index >= 0 && index < steps.length) {
      steps[index] = steps[index].copyWith(
        status: StepStatus.inProgress,
        progress: 0.5,
      );
      _updateCompletedStepsCount();
      _updateOverallProgress();
      _saveStepsToPreferences();
    }
  }

  void completeStep(int index) {
    if (index >= 0 && index < steps.length) {
      steps[index] = steps[index].copyWith(
        status: StepStatus.completed,
        progress: 1.0,
      );
      _updateCompletedStepsCount();
      _updateOverallProgress();
      _saveStepsToPreferences();

      Get.snackbar(
        'Step Completed!',
        'Congratulations on completing "${steps[index].title}"!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    }
  }

  void _updateCompletedStepsCount() {
    completedStepsCount.value = steps
        .where((step) => step.status == StepStatus.completed)
        .length;
  }

  void _updateOverallProgress() {
    if (steps.isEmpty) {
      overallProgress.value = 0.0;
      return;
    }

    final totalProgress = steps.fold(0.0, (sum, step) => sum + step.progress);
    overallProgress.value = totalProgress / steps.length;
  }

  Future<void> _saveStepsToPreferences() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    final stepsData = steps
        .map(
          (step) => {
            'number': step.number,
            'title': step.title,
            'subtitle': step.subtitle,
            'description': step.description,
            'motivationalText': step.motivationalText,
            'status': step.status.index,
            'progress': step.progress,
            'createdAt': step.createdAt.toIso8601String(),
          },
        )
        .toList();

    await _configService.updateUserPreference(
      'generated_steps_detail_${currentUser.uid}',
      stepsData,
    );
  }

  int _calculateSobrietyDays() {
    // This would need to be implemented based on your sobriety tracking logic
    // For now, return a default value
    return 30; // Default to 30 days
  }

  String _getRecoveryStage(int sobrietyDays) {
    if (sobrietyDays >= 365) return 'long_term_recovery';
    if (sobrietyDays >= 180) return 'stable_recovery';
    if (sobrietyDays >= 90) return 'early_recovery';
    if (sobrietyDays >= 30) return 'newly_sober';
    return 'early_days';
  }

  void showStepDialog(int index) {
    if (index >= 0 && index < steps.length) {
      final step = steps[index];

      // Don't show dialog for completed steps
      if (step.status == StepStatus.completed) return;

      Get.dialog(
        AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            step.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.description,
                style: TextStyle(color: Colors.grey[300], fontSize: 16),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF8B5CF6).withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  step.motivationalText,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: Text(
                'Close',
                style: TextStyle(color: Colors.grey[400], fontSize: 16),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Get.back();
                if (step.status == StepStatus.notStarted) {
                  startStep(index);
                } else if (step.status == StepStatus.inProgress) {
                  completeStep(index);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: step.status == StepStatus.notStarted
                    ? const Color(0xFF8B5CF6)
                    : const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                step.status == StepStatus.notStarted ? 'Start' : 'Complete',
              ),
            ),
          ],
        ),
      );
    }
  }

  void selectStep(int stepNumber) {
    currentStep.value = stepNumber;

    Get.snackbar(
      'Step Selected',
      'Focusing on Step $stepNumber: ${steps.firstWhere((s) => s.number == stepNumber).title}',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  void continueJourney() {
    generateNewSteps();
  }

  Future<void> downloadJournal() async {
    try {
      // Request storage permission
      final permission = await Permission.storage.request();
      if (!permission.isGranted) {
        Get.snackbar(
          'Permission Required',
          'Storage permission is needed to save the PDF',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
        return;
      }

      // Show loading
      Get.snackbar(
        'Generating PDF',
        'Creating your recovery progress report...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
      );

      // Generate PDF
      final pdf = await _generateProgressPDF();

      // Try to save to Downloads folder, fallback to documents if needed
      Directory? downloadsDir;
      try {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          throw Exception('Downloads folder not accessible');
        }
      } catch (e) {
        // Fallback to application documents directory
        final documentsDir = await getApplicationDocumentsDirectory();
        downloadsDir = Directory('${documentsDir.path}/SoberSynq');
        if (!await downloadsDir.exists()) {
          await downloadsDir.create(recursive: true);
        }
      }

      // Create filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'Recovery_Progress_Report_$timestamp.pdf';
      final file = File('${downloadsDir.path}/$fileName');

      // Save PDF
      await file.writeAsBytes(await pdf.save());

      // Show simple success message
      Get.snackbar(
        'PDF Saved Successfully',
        'Your recovery progress report has been saved to Downloads folder',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    } catch (e) {
      print('Error generating PDF: $e');
      Get.snackbar(
        'Error',
        'Failed to generate PDF: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<pw.Document> _generateProgressPDF() async {
    final pdf = pw.Document();

    // Get current user info
    final currentUser = _authService.currentUser;
    final userName = currentUser?.displayName ?? 'Recovery Warrior';
    final currentDate = DateTime.now();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Simple Header
              pw.Text('Recovery Progress Report'),
              pw.SizedBox(height: 10),
              pw.Text('Generated for: $userName'),
              pw.Text(
                'Date: ${currentDate.day}/${currentDate.month}/${currentDate.year}',
              ),
              pw.Divider(),
              pw.SizedBox(height: 20),

              // Overall Progress
              pw.Text('Overall Progress'),
              pw.SizedBox(height: 10),
              pw.Text(
                'Completion Rate: ${overallProgressPercentage.toStringAsFixed(1)}%',
              ),
              pw.Text(
                'Steps Completed: ${completedStepsCount.value} of $totalStepsCount',
              ),
              pw.SizedBox(height: 20),

              // Steps List
              pw.Text('Step Details'),
              pw.SizedBox(height: 10),
              ...steps.asMap().entries.map((entry) {
                final index = entry.key;
                final step = entry.value;
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 10),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Step ${index + 1}: ${step.title}'),
                      pw.Text('Status: ${getStatusText(step.status)}'),
                      pw.Text('Description: ${step.description}'),
                      if (step.motivationalText.isNotEmpty)
                        pw.Text('Motivation: ${step.motivationalText}'),
                      pw.Divider(),
                    ],
                  ),
                );
              }),

              pw.SizedBox(height: 20),
              pw.Text('Generated by SoberSynq App'),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  void goBack() {
    Get.back();
  }

  void openSettings() {
    Get.snackbar(
      'Steps Settings',
      '12-step program settings coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  int get totalStepsCount {
    return steps.length;
  }

  double get overallProgressPercentage {
    return overallProgress.value * 100;
  }

  String get statusText {
    return '${completedStepsCount.value} of $totalStepsCount steps completed';
  }

  Color getStatusColor(StepStatus status) {
    switch (status) {
      case StepStatus.completed:
        return const Color(0xFF4CAF50); // Green
      case StepStatus.inProgress:
        return const Color(0xFFFF9800); // Orange
      case StepStatus.notStarted:
        return Colors.white;
    }
  }

  String getStatusText(StepStatus status) {
    switch (status) {
      case StepStatus.completed:
        return 'Completed';
      case StepStatus.inProgress:
        return 'In Progress';
      case StepStatus.notStarted:
        return 'Not Started';
    }
  }

  IconData getStepIcon(Step step) {
    switch (step.status) {
      case StepStatus.completed:
        return Icons.check;
      case StepStatus.inProgress:
        return Icons.edit;
      case StepStatus.notStarted:
        return Icons.circle;
    }
  }
}




