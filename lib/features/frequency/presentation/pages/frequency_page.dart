import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/frequency_controller.dart';
import '../widgets/alignment_practice_card.dart';

class FrequencyPage extends StatelessWidget {
  const FrequencyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(FrequencyController());

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header Section
              _buildHeader(context, controller),

              // Main Content
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                      child: Column(
                        children: [
                          SizedBox(height: UiScale.s(20)),

                          // Today's Frequency Card
                          _buildTodaysFrequencyCard(controller),

                          SizedBox(height: UiScale.s(20)),

                          // 7 Day Streak Card
                          _buildStreakCard(controller),

                          SizedBox(height: UiScale.s(20)),

                          // Field Directive Card
                          _buildFieldDirectiveCard(controller),

                          SizedBox(height: UiScale.s(12)),

                          // Today's Alignment Practices
                          _buildAlignmentPracticesSection(controller),

                          SizedBox(height: UiScale.s(24)),

                          // Today's Progress Card
                          _buildProgressCard(controller),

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

  Widget _buildHeader(BuildContext context, FrequencyController controller) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(UiScale.s(20)),
                border: Border.all(color: const Color(0xFF463C25), width: 1),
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
                'Daily Frequency Codes',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Energetic Alignment Portal',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Settings button
          GestureDetector(
            onTap: controller.openSettings,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF463C25), width: 1),
              ),
              child: const Center(
                child: Icon(
                  Icons.settings,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysFrequencyCard(FrequencyController controller) {
    return CustomCard(
      child: Column(
        children: [
          // Frequency Icon
          GlassRing(
            size: 60,
            stroke: 0.8,
            child: Center(
              child: SvgPicture.asset(
                "assets/icons/frequencyIcon.svg",
                color: AppTheme.textPrimary,
                height: 30,
                width: 30,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Title
          Text(
            'Today\'s Frequency',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          // Description
          Text(
            'Align with the universal flow of healing energy.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          // Frequency Code Display
          Obx(
            () => Column(
              children: [
                // Today's Frequency Code
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.buttonColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: const Color(0xFF463C25),
                      width: 1,
                    ),
                  ),
                  child: controller.todayFrequencyCode.value.isEmpty
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Generating...',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          controller.todayFrequencyCode.value,
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                ),

                const SizedBox(height: 8),

                // Frequency Description
                controller.frequencyDescription.value.isEmpty
                    ? Text(
                        'Generating description...',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary.withOpacity(0.6),
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      )
                    : Text(
                        controller.frequencyDescription.value,
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(FrequencyController controller) {
    return CustomCard(
      child: Row(
        children: [
          // Streak Icon
          GlassRing(
            size: 50,
            stroke: 0.8,
            child: Center(
              child: SvgPicture.asset(
                "assets/icons/whiteFireIcon.svg",
                color: AppTheme.textPrimary,
                height: 25,
                width: 25,
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Streak Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${controller.currentStreak.value} Day Streak',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    Text('🔥', style: TextStyle(fontSize: 20)),
                  ],
                ),
                Text(
                  'Keep the momentum flowing.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Status
          Row(
            children: [
              Text(
                'On fire!',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldDirectiveCard(FrequencyController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              GlassRing(
                size: 40,
                stroke: 0.8,
                child: Center(
                  child: SvgPicture.asset(
                    "assets/icons/notePageIcon.svg",
                    color: AppTheme.textPrimary,
                    height: 20,
                    width: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Field Directive',
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Universal guidance for today.',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Quote
          CustomCard(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            backgroundColor: AppTheme.accentPurple.withOpacity(0.1),
            borderRadius: 12,
            border: Border.all(
              color: AppTheme.accentPurple.withOpacity(0.3),
              width: 1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(
                  () => controller.fieldDirective.value.isEmpty
                      ? Text(
                          'Generating field directive...',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary.withOpacity(0.6),
                            fontSize: 14,
                            height: 1.5,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      : Text(
                          '"${controller.fieldDirective.value}"',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            height: 1.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          Obx(
            () => SizedBox(
              width: double.infinity,
              child: Text(
                controller.fieldDirectiveAuthor.value.isEmpty
                    ? 'Generating author...'
                    : '- ${controller.fieldDirectiveAuthor.value}',
                textAlign: TextAlign.center,
                style: AppTheme.caption.copyWith(
                  color: controller.fieldDirectiveAuthor.value.isEmpty
                      ? AppTheme.textPrimary.withOpacity(0.6)
                      : AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlignmentPracticesSection(FrequencyController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          children: [
            Center(
              child: SvgPicture.asset(
                "assets/icons/sortIcon.svg",
                color: AppTheme.textPrimary,
                height: 16,
                width: 16,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Today\'s Alignment Practices',
              style: AppTheme.headingMedium.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Practices List
        Obx(
          () => controller.practices.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF463C25),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Generating alignment practices...',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: controller.practices
                      .map(
                        (practice) => AlignmentPracticeCard(
                          practice: practice,
                          controller: controller,
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildProgressCard(FrequencyController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text(
                'Today\'s Progress',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Obx(
                () => Text(
                  '${controller.progressPercentage.toInt()}%',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Progress Bar
          Obx(
            () => Container(
              width: double.infinity,
              height: 8,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: controller.progressPercentage / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.textPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Summary
          Row(
            children: [
              Obx(
                () => SizedBox(
                  width: 100,
                  child: Text(
                    '${controller.completedPractices.value} of ${controller.totalPractices.value} completed',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Obx(
                () => SizedBox(
                  width: 100,
                  child: Text(
                    '${controller.remainingMinutes} minutes remaining',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
