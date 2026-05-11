import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/auth_controller.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final emailController = TextEditingController();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: UiScale.s(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: UiScale.s(20)),

              // Back button
              IconButton(
                onPressed: () => Get.back(),
                icon: Container(
                  padding: EdgeInsets.all(UiScale.s(8)),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withOpacity(0.3),
                    ),
                  ),
                  child: Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: UiScale.s(20),
                  ),
                ),
              ),

              SizedBox(height: UiScale.s(20)),

              // Logo
              Center(
                child: Column(
                  children: [
                    // Logo image
                    Container(
                      width: UiScale.s(80),
                      height: UiScale.s(80),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFF9C27B0)],
                        ),
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/images/newlogo.png',
                          width: UiScale.s(50),
                          height: UiScale.s(50),
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.person,
                              color: Colors.white,
                              size: UiScale.s(40),
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: UiScale.s(16)),

                    // "SOBER SYNQ" text
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'SOBER ',
                            style: TextStyle(
                              fontSize: UiScale.s(24),
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1.5,
                            ),
                          ),
                          TextSpan(
                            text: 'SYNQ',
                            style: TextStyle(
                              fontSize: UiScale.s(24),
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF9C27B0),
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: UiScale.s(4)),
                    Text(
                      'Recovery · Community · Connection',
                      style: TextStyle(
                        fontSize: UiScale.s(11),
                        color: Colors.white.withOpacity(0.6),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: UiScale.s(40)),

              // Main card
              Container(
                padding: EdgeInsets.all(UiScale.s(32)),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2332).withOpacity(0.6),
                  borderRadius: BorderRadius.circular(UiScale.s(24)),
                  border: Border.all(
                    color: const Color(0xFF00E5FF).withOpacity(0.3),
                    width: UiScale.s(1.5),
                  ),
                ),
                child: Column(
                  children: [
                    // Lock icon
                    Container(
                      padding: EdgeInsets.all(UiScale.s(20)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.05),
                        border: Border.all(
                          color: const Color(0xFF00E5FF).withOpacity(0.3),
                          width: UiScale.s(2),
                        ),
                      ),
                      child: Icon(
                        Icons.lock_outline,
                        color: const Color(0xFF00E5FF),
                        size: UiScale.s(32),
                      ),
                    ),

                    SizedBox(height: UiScale.s(24)),

                    // Title
                    Text(
                      'Reset your access',
                      style: TextStyle(
                        fontSize: UiScale.s(24),
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    SizedBox(height: UiScale.s(8)),

                    // Subtitle
                    Text(
                      'Enter the email linked to your account.',
                      style: TextStyle(
                        fontSize: UiScale.s(14),
                        color: Colors.white.withOpacity(0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: UiScale.s(32)),

                    // Email label
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'EMAIL ADDRESS',
                        style: TextStyle(
                          fontSize: UiScale.s(11),
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withOpacity(0.7),
                          letterSpacing: 1,
                        ),
                      ),
                    ),

                    SizedBox(height: UiScale.s(12)),

                    // Email input field
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0E1A),
                        borderRadius: BorderRadius.circular(UiScale.s(12)),
                        border: Border.all(
                          color: const Color(0xFF00E5FF).withOpacity(0.3),
                          width: UiScale.s(1),
                        ),
                      ),
                      child: TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(14),
                        ),
                        decoration: InputDecoration(
                          hintText: 'name@email.com',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: UiScale.s(14),
                          ),
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: Colors.white.withOpacity(0.5),
                            size: UiScale.s(20),
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: UiScale.s(16),
                            vertical: UiScale.s(16),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: UiScale.s(12)),

                    // Spam folder notice
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'If you don\'t see it, check your spam folder.',
                        style: TextStyle(
                          fontSize: UiScale.s(12),
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ),

                    SizedBox(height: UiScale.s(32)),

                    // Send Reset Link button
                    Obx(
                      () => Container(
                        width: double.infinity,
                        height: UiScale.s(56),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00E5FF), Color(0xFF9C27B0)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(UiScale.s(16)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00E5FF).withOpacity(0.3),
                              blurRadius: UiScale.s(20),
                              offset: Offset(0, UiScale.s(10)),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: authController.isResettingPassword.value
                                ? null
                                : () async {
                                    final email = emailController.text.trim();
                                    if (email.isEmpty) {
                                      Get.snackbar(
                                        'Error',
                                        'Please enter your email address',
                                        snackPosition: SnackPosition.BOTTOM,
                                        backgroundColor: Colors.red.withOpacity(
                                          0.8,
                                        ),
                                        colorText: Colors.white,
                                      );
                                      return;
                                    }

                                    if (!GetUtils.isEmail(email)) {
                                      Get.snackbar(
                                        'Error',
                                        'Please enter a valid email address',
                                        snackPosition: SnackPosition.BOTTOM,
                                        backgroundColor: Colors.red.withOpacity(
                                          0.8,
                                        ),
                                        colorText: Colors.white,
                                      );
                                      return;
                                    }

                                    // Call the controller method
                                    await authController
                                        .sendPasswordResetToEmail(email);
                                  },
                            borderRadius: BorderRadius.circular(UiScale.s(16)),
                            child: Center(
                              child: authController.isResettingPassword.value
                                  ? SizedBox(
                                      width: UiScale.s(24),
                                      height: UiScale.s(24),
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : Text(
                                      'Send Reset Link',
                                      style: TextStyle(
                                        fontSize: UiScale.s(16),
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: UiScale.s(20)),

                    // Back to Sign In button
                    Container(
                      width: double.infinity,
                      height: UiScale.s(56),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(UiScale.s(16)),
                        border: Border.all(
                          color: const Color(0xFF00E5FF).withOpacity(0.3),
                          width: UiScale.s(1.5),
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => Get.back(),
                          borderRadius: BorderRadius.circular(UiScale.s(16)),
                          child: Center(
                            child: Text(
                              'Back to Sign In',
                              style: TextStyle(
                                fontSize: UiScale.s(16),
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: UiScale.s(32)),

              // "or" divider
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: Colors.white.withOpacity(0.2),
                      thickness: 1,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: UiScale.s(16)),
                    child: Text(
                      'or',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: UiScale.s(14),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: Colors.white.withOpacity(0.2),
                      thickness: 1,
                    ),
                  ),
                ],
              ),

              SizedBox(height: UiScale.s(24)),

              // Support button
              Center(
                child: GestureDetector(
                  onTap: () {
                    // TODO: Link to support page
                    Get.snackbar(
                      'Contact Support',
                      'Support contact feature coming soon!',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: const Color(0xFF00E5FF).withOpacity(0.8),
                      colorText: Colors.white,
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all(UiScale.s(8)),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E5FF).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.help_outline,
                          color: const Color(0xFF00E5FF),
                          size: UiScale.s(20),
                        ),
                      ),
                      SizedBox(width: UiScale.s(12)),
                      Text(
                        'Need help? Contact support',
                        style: TextStyle(
                          fontSize: UiScale.s(14),
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: UiScale.s(32)),

              // Bottom message
              Center(
                child: Text(
                  'Your journey continues — we\'ll help you get back in.',
                  style: TextStyle(
                    fontSize: UiScale.s(12),
                    color: Colors.white.withOpacity(0.5),
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              SizedBox(height: UiScale.s(40)),
            ],
          ),
        ),
      ),
    );
  }
}
