import 'step_question_model.dart';
import 'steps_1-8_questions_updated.dart' as s1;
import 'steps_9-12_questions_updated.dart' as s9;

List<StepQuestion> getQuestionsForStep(int stepNumber) {
  final from1 = s1.allStepQuestions[stepNumber];
  if (from1 != null) return from1;
  final from9 = s9.allStepQuestions[stepNumber];
  if (from9 != null) return from9;
  return const <StepQuestion>[];
}

int getQuestionCountForStep(int stepNumber) {
  return getQuestionsForStep(stepNumber).length;
}
