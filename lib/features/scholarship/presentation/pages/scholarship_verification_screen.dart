import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import '../../models/verification_question.dart';
import '../controllers/scholarship_verification_controller.dart';
import '../widgets/question_widget.dart';

class ScholarshipVerificationScreen extends StatelessWidget {
  const ScholarshipVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = (Get.arguments as Map?) ?? const {};
    final sessionId = (args['sessionId'] ?? '').toString();
    final rawQuestions = args['questions'];

    final questions = _parseQuestions(rawQuestions);
    final controller = Get.put(
      ScholarshipVerificationController(
        sessionId: sessionId,
        questions: questions,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1F2937), Color(0xFF0F172A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(UiScale.s(8)),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(UiScale.s(12)),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: UiScale.s(20),
                        ),
                      ),
                    ),
                    SizedBox(width: UiScale.s(12)),
                    Expanded(
                      child: Text(
                        'Verification',
                        style: AppTheme.headingLarge.copyWith(
                          fontSize: UiScale.s(26),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Obx(() {
                  if (questions.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(UiScale.s(20)),
                        child: Text(
                          'No verification questions found.',
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                    itemCount: questions.length,
                    itemBuilder: (context, i) {
                      final q = questions[i];
                      final selectedIndex = controller.selected[q.id];
                      return Padding(
                        padding: EdgeInsets.only(bottom: UiScale.s(12)),
                        child: QuestionWidget(
                          question: q,
                          selectedIndex: selectedIndex,
                          onSelect: (idx) => controller.selectAnswer(q.id, idx),
                        ),
                      );
                    },
                  );
                }),
              ),
              Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Obx(() {
                  final enabled = controller.canSubmit;
                  return SizedBox(
                    width: double.infinity,
                    height: UiScale.s(54),
                    child: ElevatedButton(
                      onPressed: !enabled
                          ? null
                          : () async {
                              final resp = await controller.submit();
                              if (resp == null) return;
                              if (resp.passed) {
                                Get.offNamed(
                                  AppRoutes.scholarshipSuccess,
                                  arguments: <String, dynamic>{
                                    'hoursAwarded': resp.hoursAwarded,
                                    'credits': resp.updatedCredits,
                                  },
                                );
                                return;
                              }

                              final hasRetry =
                                  resp.attemptsUsed < resp.maxAttempts;
                              Get.snackbar(
                                'Not quite',
                                hasRetry
                                    ? 'You can try one more time.'
                                    : 'Verification failed. Try again tomorrow.',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.white.withOpacity(0.10),
                                colorText: Colors.white,
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E5FF),
                        disabledBackgroundColor: const Color(
                          0xFF00E5FF,
                        ).withOpacity(0.25),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(UiScale.s(14)),
                        ),
                      ),
                      child: controller.isSubmitting.value
                          ? SizedBox(
                              width: UiScale.s(18),
                              height: UiScale.s(18),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : Text(
                              'Submit Answers',
                              style: AppTheme.bodyMedium.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<VerificationQuestion> _parseQuestions(Object? rawQuestions) {
    if (rawQuestions is! List) return const <VerificationQuestion>[];

    final out = <VerificationQuestion>[];
    for (final item in rawQuestions) {
      if (item is VerificationQuestion) {
        out.add(item);
        continue;
      }
      if (item is Map) {
        out.add(VerificationQuestion.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return out;
  }
}
