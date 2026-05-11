import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_background.dart';
import '../controllers/auth_controller.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                // Header with progress dots and skip button
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                //   children: [
                //     // Progress dots
                //     Row(
                //       children: List.generate(5, (index) {
                //         return Obx(() => Container(
                //           margin: const EdgeInsets.only(right: 8),
                //           width: 8,
                //           height: 8,
                //           decoration: BoxDecoration(
                //             shape: BoxShape.circle,
                //             color: index <= authController.currentOnboardingPage.value
                //                 ? AppTheme.primaryPurple
                //                 : AppTheme.textSecondary.withOpacity(0.3),
                //           ),
                //         ));
                //       }),
                //     ),
                //
                //     // Skip button
                //     TextButton(
                //       onPressed: authController.skipOnboarding,
                //       child: Text(
                //         'Skip',
                //         style: AppTheme.bodyMedium.copyWith(
                //           color: AppTheme.textPrimary,
                //           fontWeight: FontWeight.w500,
                //         ),
                //       ),
                //     ),
                //   ],
                // ),

                const SizedBox(height: 130),

                // Main content
                Column(
                  children: [
                    // Heart icon
                    Container(
                      width: 85,
                      height: 85,
                      decoration: BoxDecoration(
                        color: AppTheme.textPrimary.withOpacity(0.25),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite,
                        size: 40,
                        color: AppTheme.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 38.0),
                      child: Text(
                        'Welcome to Your Journey',
                        style: AppTheme.headingLarge.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Description
                    Text(
                      'SOBER SYNQ is your gentle companion for clarity, strength, and transformation. Let\'s create your sacred space together.',
                      style: AppTheme.bodyLarge.copyWith(
                        color: AppTheme.textSecondary,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),

                const Spacer(),

                // Begin Setup button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: CustomButton(
                    text: 'Begin Setup',
                    onPressed: authController.skipOnboarding,
                    height: 56,
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 