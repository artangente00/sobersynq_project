import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/steps_detail_controller.dart';

class StepsDetailPage extends StatelessWidget {
  const StepsDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(StepsDetailController());

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header Section
              _buildHeader(controller),

              // Main Content
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: UiScale.s(20),
                      ),
                      child: Column(
                        children: [
                          SizedBox(height: UiScale.s(20)),

                      // Journey Title Section
                      _buildJourneyTitleSection(),

                      SizedBox(height: UiScale.s(24)),

                      // Overall Progress Card
                      _buildOverallProgressCard(controller),

                      SizedBox(height: UiScale.s(24)),

                      // Generated Steps Section
                      _buildGeneratedStepsSection(controller),

                      SizedBox(height: UiScale.s(24)),

                      // Continue Journey Button
                      _buildContinueJourneyButton(controller),

                      SizedBox(height: UiScale.s(20)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(StepsDetailController controller) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: controller.goBack,
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(UiScale.s(20)),
                border: Border.all(
                  color: const Color(0xFF463C25), // Golden border
                  width: 1,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back,
                  color: AppTheme.textPrimary,
                  size: UiScale.s(20),
                ),
              ),
            ),
          ),

          const Spacer(),

          // Center title
          Column(
            children: [
              Text(
                '12-Step Alchemy',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                'Transform with honesty and care',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Download button
          GestureDetector(
            onTap: controller.downloadJournal,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF463C25), // Golden border
                  width: 1,
                ),
              ),
              child: Center(
                child: SvgPicture.asset(
                  "assets/icons/download.svg",
                  color: AppTheme.textPrimary,
                  height: 20,
                  width: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJourneyTitleSection() {
    return Column(
      children: [
        // Lotus/Mandala Icon
        Container(
          width: 65,
          height: 65,
          decoration: BoxDecoration(
            color: AppTheme.accentPurple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(50),
            image: DecorationImage(
              image: AssetImage("assets/images/app_icon.png"),
            ),
            border: Border.all(
              color: AppTheme.accentPurple.withOpacity(0.3),
              width: 2,
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Title
        Text(
          'Your Sacred Journey',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 8),

        // Subtitle
        Text(
          'Take your time—depth over speed',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textPrimary,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildOverallProgressCard(StepsDetailController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Overall Progress',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Obx(
                    () => Text(
                  '${controller.overallProgressPercentage.toStringAsFixed(1)}%',  // Format to 1 decimal place
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accentPurple,
                  ),
                ),
              )
            ],
          ),

          const SizedBox(height: 16),

          // Progress Bar
          Obx(
            () => Container(
              width: double.infinity,
              height: 8,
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
            ),
          ),

          const SizedBox(height: 12),

          // Status Text
          Obx(
            () => Text(
              controller.statusText,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratedStepsSection(StepsDetailController controller) {
    return Obx(() {
      if (controller.isLoadingSteps.value) {
        return Container(
          padding: const EdgeInsets.all(40),
          child: const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
            ),
          ),
        );
      }

      if (controller.steps.isEmpty) {
        return CustomCard(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.psychology,
                  size: 48,
                  color: AppTheme.accentPurple.withOpacity(0.7),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ready to Begin Your Journey?',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap "Continue Journey" to generate your personalized recovery steps',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),

          // Steps list
          ...controller.steps.asMap().entries.map((entry) {
            final index = entry.key;
            final step = entry.value;
            return _buildGeneratedStepCard(controller, index, step);
          }),
        ],
      );
    });
  }

  Widget _buildGeneratedStepCard(
    StepsDetailController controller,
    int index,
    dynamic step,
  ) {
    Color progressColor = Colors.white;
    String statusText = 'Not Started';

    switch (step.status) {
      case StepStatus.completed:
        progressColor = const Color(0xFF4CAF50); // Green
        statusText = 'Completed';
        break;
      case StepStatus.inProgress:
        progressColor = const Color(0xFFFF9800); // Orange
        statusText = 'In Progress';
        break;
      case StepStatus.notStarted:
        progressColor = Colors.white;
        statusText = 'Not Started';
        break;
    }

    return GestureDetector(
      onTap: () => controller.showStepDialog(index),
      child: CustomCard(
        child: Column(
          children: [
            Row(
              children: [
                // Step Number/Status Icon with GlassRing
                GlassRing(
                  size: 40,
                  stroke: 0.8,
                  child: step.status == StepStatus.completed
                      ? Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 20,
                        )
                      : step.status == StepStatus.inProgress
                      ? Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 20,
                        )
                      : Text(
                          '${index + 1}',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),

                const SizedBox(width: 16),

                // Step Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Step Number and Title
                      Text(
                        'Step ${index + 1}',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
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

                // Status and Progress Bar
                Column(
                  children: [
                    Text(
                      statusText,
                      style: AppTheme.bodyMedium.copyWith(
                        color: progressColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Progress Bar - Horizontal
                    Container(
                      width: 60,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: step.progress,
                        child: Container(
                          decoration: BoxDecoration(
                            color: progressColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              step.description,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueJourneyButton(StepsDetailController controller) {
    return Obx(
      () => GestureDetector(
        onTap: controller.isLoadingSteps.value
            ? null
            : controller.continueJourney,
        child: Container(
          width: 220,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: BoxDecoration(
            color: AppTheme.buttonColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF463C25), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (controller.isLoadingSteps.value)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFF8B5CF6),
                    ),
                  ),
                )
              else
                Icon(Icons.add, color: AppTheme.textPrimary, size: 20),
              const SizedBox(width: 12),
              Text(
                controller.isLoadingSteps.value
                    ? 'Generating...'
                    : 'Continue Journey',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
