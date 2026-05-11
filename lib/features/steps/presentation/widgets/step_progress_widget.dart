import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../controllers/steps_controller.dart';

class StepProgressWidget extends StatelessWidget {
  final StepsController controller;

  const StepProgressWidget({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.buttonColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF463C25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Progress Circle
          Obx(() => Stack(
            alignment: Alignment.center,
            children: [
              GlassRing(
                size: 60,
                stroke: 0.8,
                child: Container(),
              ),
              Text(
                '${controller.currentStep.value}/12',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          )),
          
          const SizedBox(width: 16),
          
          // Step Information
          Expanded(
            child: Obx(() {
              final currentStep = controller.getCurrentStep();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step ${currentStep.number} Progress',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentStep.title,
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                ],
              );
            }),
          ),
          
          // View All Steps Button
          GestureDetector(
            onTap: controller.viewAllSteps,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.accentPurple,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'View All Steps',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
