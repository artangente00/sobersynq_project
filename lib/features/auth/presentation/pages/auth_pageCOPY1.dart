import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/widgets/custom_card.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import 'sign_in_page.dart';
import 'create_account_page.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28), // Heavily rounded corners
                border: Border.all(
                  color: const Color(0xFF463C25), // Golden border
                  width: 1,
                ),
            
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Logo
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
            
                    const SizedBox(height: 24),
            
                    // Title
                    Text(
                      'Welcome back.',
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
            
                    const SizedBox(height: 8),
            
                    // Subtitle
                    Obx(() => Text(
                      authController.currentOnboardingPage.value == 0
                          ? 'Login back to your space of clarity'
                          : 'Create your space of clarity',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 16,
                        color: AppTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    )),
            
                    const SizedBox(height: 32),
            
                    // Tab Bar
                    CustomCard(
                        backgroundColor: AppTheme.backgroundColor,
                        borderRadius: 12,
                      margin: EdgeInsets.all(0),
                      padding: EdgeInsets.all(0),
                      child: Row(
                        children: [
                          // Sign In Tab
                          Expanded(
                            child: Obx(() => GestureDetector(
                              onTap: () => authController.switchAuthTab(0),
                              child: Container(
                                margin: const EdgeInsets.all( 3),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: authController.currentOnboardingPage.value == 0
                                      ? AppTheme.buttonColor.withOpacity(0.1)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                    border: authController.currentOnboardingPage.value == 0 ? Border.all(
                                      color: const Color(0xFF463C25), // Golden border
                                      width: 1,
                                    ) : null,
                                ),
                                child: Text(
                                  'Sign In',
                                  style: AppTheme.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: authController.currentOnboardingPage.value == 0
                                        ? AppTheme.textPrimary
                                        : AppTheme.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )),
                          ),
            
                          // Create Account Tab
                          Expanded(
                            child: Obx(() => GestureDetector(
                              onTap: () => authController.switchAuthTab(1),
                              child: Container(
                                margin: const EdgeInsets.all( 3),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: authController.currentOnboardingPage.value == 1
                                      ? AppTheme.buttonColor.withOpacity(0.1)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: authController.currentOnboardingPage.value == 1 ? Border.all(
                                    color: const Color(0xFF463C25), // Golden border
                                    width: 1,
                                  ) : null,
                                ),
                                child: Text(
                                  'Create Account',
                                  style: AppTheme.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: authController.currentOnboardingPage.value == 1
                                        ? AppTheme.textPrimary
                                        : AppTheme.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )),
                          ),
                        ],
                      ),
                    ),
            
                    const SizedBox(height: 20),
            
                    // Content based on selected tab
                    Obx(() => IndexedStack(
                      index: authController.currentOnboardingPage.value,
                      children: const [
                        SignInPage(),
                        CreateAccountPage(),
                      ],
                    )),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
} 