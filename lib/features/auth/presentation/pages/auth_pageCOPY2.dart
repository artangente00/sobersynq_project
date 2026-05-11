import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import 'sign_in_page.dart';
import 'create_account_page.dart';

/// This page shows either Sign In or Create Account
/// Tab switching is handled internally in each page
class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    // Start on Sign In page (index 0)
    return Obx(() {
      final currentPage = authController.currentOnboardingPage.value;

      // Show the appropriate page based on controller state
      if (currentPage == 1) {
        return const CreateAccountPage();
      }
      return const SignInPage();
    });
  }
}
