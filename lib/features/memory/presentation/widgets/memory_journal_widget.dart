import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_card.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/memory_controller.dart';

class MemoryJournalWidget extends StatelessWidget {
  final MemoryController controller;

  const MemoryJournalWidget({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(10),
      backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
      borderRadius: 16,
      border: Border.all(color: const Color(0xFF463C25), width: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              SvgPicture.asset(
                "assets/icons/memoryLeafIcon.svg",
                color: AppTheme.accentPurple,
                height: 16,
                width: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Memory Journal',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              // Selected Timeline Tag
              Obx(
                () => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentPurple.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.accentPurple, width: 1),
                  ),
                  child: Text(
                    '${controller.selectedTimelineTitle} Selected',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Journal Text Area
          CustomCard(
            height: 200,
            backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
            borderRadius: 12,
            border: Border.all(
              color: AppTheme.accentPurple.withOpacity(0.3),
              width: 1,
            ),
            child: TextField(
              controller: controller.journalController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 14,
                height: 1.5,
              ),
              decoration: InputDecoration(
                hintText:
                    'Close your eyes, breathe deeply, and let your consciousness drift to a memory that wants to be remembered. What surfaces for you? Write without judgment...',
                hintStyle: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary.withOpacity(0.6),
                  fontSize: 14,
                  height: 1.5,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Footer
          Row(
            children: [
              // Protection Indicator
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/shieldIcon.svg",
                    color: AppTheme.accentPurple,
                    height: 16,
                    width: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Your memories are protected',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // Word Count
              Obx(
                () => Text(
                  '${controller.wordCount.value} words',
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Voice record button (same as gratitude screen)
          Row(
            children: [
              const Spacer(),

              // Voice record button
              Obx(
                () => GestureDetector(
                  onTap: controller.isListening
                      ? controller.stopVoiceRecording
                      : controller.startVoiceRecording,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: controller.isListening
                          ? Colors.red.withOpacity(0.1)
                          : AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: controller.isListening
                            ? Colors.red
                            : const Color(0xFF463C25),
                        width: controller.isListening ? 2 : 1,
                      ),
                      boxShadow: controller.isListening
                          ? [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.3),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          controller.isListening ? Icons.stop : Icons.mic,
                          color: controller.isListening
                              ? Colors.red
                              : AppTheme.textPrimary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          controller.isListening ? 'Live...' : 'Voice Input',
                          style: AppTheme.bodyMedium.copyWith(
                            color: controller.isListening
                                ? Colors.red
                                : AppTheme.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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
