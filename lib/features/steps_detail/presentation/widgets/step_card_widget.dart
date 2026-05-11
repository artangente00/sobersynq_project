import 'package:flutter/material.dart' hide Step;
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../controllers/steps_detail_controller.dart';

class StepCardWidget extends StatelessWidget {
  final Step step;
  final StepsDetailController controller;

  const StepCardWidget({
    super.key,
    required this.step,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => controller.selectStep(step.number),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.buttonColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF463C25),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                // Step Icon
                GlassRing(
                  size: 50,
                  stroke: 0.8,
                  child: Center(
                    child: Icon(
                      controller.getStepIcon(step),
                      color: AppTheme.textPrimary,
                      size: 24,
                    ),
                  ),
                ),
                
                const SizedBox(width: 16),
                
                // Step Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.subtitle,
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step.title,
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      controller.getStatusText(step.status),
                      style: AppTheme.bodyMedium.copyWith(
                        color: controller.getStatusColor(step.status),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Obx(() => Container(
                      width: 70,
                      height: 2,
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: controller.overallProgress.value,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.accentPurple,
                                AppTheme.accentPurple.withOpacity(0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    )),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Description
            Text(
              step.description,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Progress Bar (only for in-progress steps)
            if (step.status == StepStatus.inProgress) ...[
              Container(
                width: double.infinity,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: step.progress,
                  child: Container(
                    decoration: BoxDecoration(
                      color: controller.getStatusColor(step.status),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ] else if (step.status == StepStatus.notStarted) ...[
              Container(
                width: double.infinity,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
