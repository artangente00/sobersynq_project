import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../controllers/frequency_controller.dart';

class AlignmentPracticeCard extends StatelessWidget {
  final AlignmentPractice practice;
  final FrequencyController controller;

  const AlignmentPracticeCard({
    super.key,
    required this.practice,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          // Practice Icon
          GlassRing(
            size: 50,
            stroke: 0.8,
            child: Center(
              child: SvgPicture.asset(
                practice.image,
                color: AppTheme.textPrimary,
                height: 25,
                width: 25,
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Practice Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  practice.title,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                
                const SizedBox(height: 4),
                
                // Description (3 lines max)
                Text(
                  practice.description,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    height: 1.3,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 8),
                
                // Details Row
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    // Duration
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                         Row(
                           mainAxisAlignment: MainAxisAlignment.start,
                           crossAxisAlignment: CrossAxisAlignment.center,
                           children: [
                             SvgPicture.asset(
                               "assets/icons/timeIcon.svg",
                               color: AppTheme.textPrimary,
                               height: 14,
                               width: 14,
                             ),
                             const SizedBox(width: 5),
                             SizedBox(
                               width: 50,
                               child: Text(
                                 practice.durationText,
                                 style: AppTheme.caption.copyWith(
                                   color: AppTheme.textPrimary,
                                   fontSize: 12,
                                 ),
                               ),
                             ),
                           ],
                         ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              practice.icon,
                              color: AppTheme.textPrimary,
                              height: 14,
                              width: 14,
                            ),
                            // Text(
                            //   practice.icon,
                            //   style: const TextStyle(fontSize: 12),
                            // ),
                            const SizedBox(width: 5),
                            SizedBox(
                              width: 70,
                              child: Text(
                                practice.difficulty,
                                style: AppTheme.caption.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                    
                    // Difficulty/Type
                  ],
                ),
              ],
            ),
          ),
          
          // Completion Button
          Obx(() {
            // Find the current practice from the observable list
            final currentPractice = controller.practices.firstWhere((p) => p.id == practice.id);
            final isCompleted = currentPractice.isCompleted;
            return GestureDetector(
              onTap: () => controller.togglePractice(practice.id),
              child: GlassRing(
                size: 40,
                stroke: 0.8,
                child: Container(
                  decoration: BoxDecoration(
                    color: isCompleted ? AppTheme.accentPurple : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child:
                        const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 20,
                          )

                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
