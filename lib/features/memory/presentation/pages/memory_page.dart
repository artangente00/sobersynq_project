import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/memory_controller.dart';
import '../widgets/timeline_anchor_widget.dart';
import '../widgets/memory_journal_widget.dart';

class MemoryPage extends StatelessWidget {
  const MemoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MemoryController());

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

                      // Inspirational Quote Card
                      _buildInspirationalQuoteCard(controller),

                      SizedBox(height: UiScale.s(20)),

                      // Let's Recover a Memory Card
                      _buildRecoveryGuidanceCard(controller),

                      SizedBox(height: UiScale.s(24)),

                      // Memory Timeline Anchor
                      TimelineAnchorWidget(controller: controller),

                      SizedBox(height: UiScale.s(24)),

                      // Memory Journal
                      MemoryJournalWidget(controller: controller),

                      SizedBox(height: UiScale.s(24)),

                      // Memory Recovery Complete
                      _buildCompletionSection(controller),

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

  Widget _buildHeader(MemoryController controller) {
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
            child: GlassRing(
              size: UiScale.s(40),
              stroke: 0.8,
              child: const Center(
                child: Icon(
                  Icons.arrow_back,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
            ),
          ),

          const Spacer(),

          // Center title
          Column(
            children: [
              Text(
                'Memory Field Recovery',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                'Gentle Memory Reclamation',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Settings button - COMMENTED OUT (NO FUNCTIONALITY)
          // GestureDetector(
          //   onTap: controller.openSettings,
          //   child: GlassRing(
          //     size: 40,
          //     stroke: 0.8,
          //     child: Center(
          //       child: SvgPicture.asset(
          //         "assets/icons/memoryIcon.svg",
          //         color: AppTheme.textPrimary,
          //         height: 20,
          //         width: 20,
          //       ),
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _buildInspirationalQuoteCard(MemoryController controller) {
    return Obx(
      () => CustomCard(
        child: Column(
          children: [
            // Header with refresh button
            const SizedBox(width: 40), // Spacer for centering
            // Quote Icon
            GlassRing(
              size: 60,
              stroke: 0.8,
              child: controller.isLoadingQuote.value
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.accentPurple,
                      ),
                    )
                  : Center(
                      child: SvgPicture.asset(
                        "assets/icons/comma.svg",
                        color: AppTheme.textPrimary,
                        height: 20,
                        width: 20,
                      ),
                    ),
            ),

            const SizedBox(height: 16),

            // Quote Text
            Text(
              controller.dailyQuote.value,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 16,
                height: 1.6,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            // Author
            Text(
              '- ${controller.dailyQuoteAuthor.value}',
              style: AppTheme.caption.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.right,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecoveryGuidanceCard(MemoryController controller) {
    return Obx(
      () => CustomCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with refresh button
            Row(
              children: [
                GlassRing(
                  size: 40,
                  stroke: 0.8,
                  child: controller.isLoadingGuidance.value
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.accentPurple,
                          ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.favorite,
                            color: AppTheme.textPrimary,
                            size: 20,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Let\'s Recover a Memory',
                        style: AppTheme.headingMedium.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Trust the process, allow what comes.',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                // Refresh button
              ],
            ),

            const SizedBox(height: 16),

            // Dynamic Guidance Text
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              child: Text(
                controller.dailyMemoryGuidance.value,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionSection(MemoryController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Memory Recovery Complete',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Honor this sacred work you\'ve done.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 20),

          // Action Buttons
          Column(
            children: [
              // Save to Memory Archive
              GestureDetector(
                onTap: controller.saveToMemoryArchive,
                child: CustomCard(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  // margin: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
                  borderRadius: 12,
                  border: Border.all(color: const Color(0xFF463C25), width: 1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        "assets/icons/saveFileIcon.svg",
                        color: AppTheme.textPrimary,
                        height: 20,
                        width: 20,
                      ),
                      SizedBox(width: 20),
                      Text(
                        'Save to Memory Archive',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

              // Discuss with Oracle
              GestureDetector(
                onTap: controller.discussWithOracle,
                child: CustomCard(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  // margin: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
                  borderRadius: 12,
                  border: Border.all(color: const Color(0xFF463C25), width: 1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        "assets/icons/chat.svg",
                        color: AppTheme.textPrimary,
                        height: 20,
                        width: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Discuss with Higher Self Oracle',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Schedule Follow-up
              GestureDetector(
                onTap: controller.scheduleFollowUp,
                child: CustomCard(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  // margin: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
                  borderRadius: 12,
                  border: Border.all(color: const Color(0xFF463C25), width: 1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        "assets/icons/sheduleIcon.svg",
                        color: AppTheme.textPrimary,
                        height: 20,
                        width: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Schedule Follow-up Session',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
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
