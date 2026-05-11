import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/utils/ui_scale.dart';
import '../controllers/auth_controller.dart';
import 'create_account_page.dart';
import 'sign_in_page.dart';

/// This page shows either Sign In or Create Account
/// Tab switching is handled internally in each page
class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure UiScale is initialized (safe no-op if your UiScale already handles this)
    // If your UiScale doesn't have init(), you can remove this line.
    // UiScale.init(context);

    final authController = Get.find<AuthController>();

    // Start on Sign In page (index 0)
    return Obx(() {
      final currentPage = authController.currentOnboardingPage.value;

      // Keep a small responsive padding wrapper around whichever page is shown.
      // (If your SignInPage/CreateAccountPage already handle padding/layout,
      // this wrapper won't break them.)
      final page = (currentPage == 1)
          ? const CreateAccountPage()
          : const SignInPage();

      return MediaQuery(
        // Optional: slightly normalize text scaling so UiScale is the main scaler.
        // Remove if you rely on system textScaleFactor.
        data: MediaQuery.of(context).copyWith(
          textScaleFactor: MediaQuery.of(
            context,
          ).textScaleFactor.clamp(0.9, 1.15),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: UiScale.s(
              0,
            ), // keep 0 by default; bump if you want global side padding
            vertical: UiScale.s(0),
          ),
          child: page,
        ),
      );
    });
  }
}
