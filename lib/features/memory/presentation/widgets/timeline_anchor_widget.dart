import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../controllers/memory_controller.dart';

class TimelineAnchorWidget extends StatelessWidget {
  final MemoryController controller;

  const TimelineAnchorWidget({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          children: [
            GlassRing(
              size: 32,
              stroke: 0.8,
              child: Center(
                child: SvgPicture.asset(
                  "assets/icons/timeIcon.svg",
                  color: AppTheme.accentPurple,
                  height: 16,
                  width: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Memory Timeline Anchor',
              style: AppTheme.headingMedium.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Timeline Grid
        Obx(
          () => GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: controller.timelines.length,
            itemBuilder: (context, index) {
              final timeline = controller.timelines[index];

              return Obx(() {
                final isSelected =
                    controller.selectedTimeline.value == timeline.id;

                return GestureDetector(
                  onTap: () => controller.setTimeline(timeline.id),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.accentPurple.withOpacity(0.2)
                          : AppTheme.buttonColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.accentPurple
                            : const Color(0xFF463C25),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          timeline.icon,
                          color: AppTheme.textPrimary,
                          height: 24,
                          width: 24,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          timeline.title,
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          timeline.subtitle,
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              });
            },
          ),
        ),
      ],
    );
  }
}
