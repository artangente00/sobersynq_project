import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../routes/app_routes.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../controllers/auth_controller.dart';

class CreateAccountPage extends StatelessWidget {
  const CreateAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final placeholderStyle = TextStyle(
      fontSize: UiScale.s(13),
      color: Colors.white.withOpacity(0.25),
      fontWeight: FontWeight.w400,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: UiScale.s(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: UiScale.s(40)),

                // Logo at top
                Center(
                  child: Image.asset(
                    'assets/images/newlogo.png',
                    width: UiScale.s(180),
                    height: UiScale.s(60),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      // Fallback if logo doesn't load
                      return SizedBox(
                        width: UiScale.s(180),
                        height: UiScale.s(60),
                        child: const Center(
                          child: Text(
                            'SOBERSYNQ',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                SizedBox(height: UiScale.s(60)),

                // Card container
                Container(
                  padding: EdgeInsets.all(UiScale.s(28)),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2332).withOpacity(0.6),
                    borderRadius: BorderRadius.circular(UiScale.s(24)),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withOpacity(0.3),
                      width: UiScale.s(1.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back button
                      GestureDetector(
                        onTap: () {
                          // Switch back to Sign In tab
                          Get.find<AuthController>().switchAuthTab(0);
                        },
                        child: Container(
                          padding: EdgeInsets.all(UiScale.s(8)),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(UiScale.s(8)),
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: UiScale.s(18),
                          ),
                        ),
                      ),

                      SizedBox(height: UiScale.s(20)),

                      // Title
                      Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: UiScale.s(32),
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Subtitle
                      Text(
                        "Let's set up your profile and start the journey.",
                        style: TextStyle(
                          fontSize: UiScale.s(14),
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),

                      SizedBox(height: UiScale.s(24)),

                      // Progress bar
                      Container(
                        height: UiScale.s(3),
                        width: UiScale.s(120),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00E5FF), Color(0xFF9C27B0)],
                          ),
                          borderRadius: BorderRadius.circular(UiScale.s(2)),
                        ),
                      ),

                      SizedBox(height: UiScale.s(32)),

                      // Full Name Field Label
                      Text(
                        'Full Name',
                        style: TextStyle(
                          fontSize: UiScale.s(13),
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Full Name Field
                      CustomTextField(
                        hintText: 'Full name',
                        hintStyle: placeholderStyle,
                        controller: authController.fullNameController,
                        keyboardType: TextInputType.name,
                        prefixIcon: Icons.person_outline,
                        isRequired: true,
                        textInputAction: TextInputAction.next,
                      ),

                      SizedBox(height: UiScale.s(20)),

                      // Email Field Label
                      Text(
                        'Email Address',
                        style: TextStyle(
                          fontSize: UiScale.s(13),
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Email Field
                      CustomEmailField(
                        hintText: 'Email',
                        hintStyle: placeholderStyle,
                        controller: authController.emailController,
                        isRequired: true,
                        textInputAction: TextInputAction.next,
                      ),

                      SizedBox(height: UiScale.s(20)),

                      // Password Field Label
                      Text(
                        'Password',
                        style: TextStyle(
                          fontSize: UiScale.s(13),
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Password Field
                      CustomPasswordField(
                        hintText: 'Password',
                        hintStyle: placeholderStyle,
                        controller: authController.passwordController,
                        isRequired: true,
                        textInputAction: TextInputAction.next,
                      ),

                      SizedBox(height: UiScale.s(20)),

                      // Confirm Password Field Label
                      Text(
                        'Confirm Password',
                        style: TextStyle(
                          fontSize: UiScale.s(13),
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Confirm Password Field
                      CustomPasswordField(
                        hintText: 'Password',
                        hintStyle: placeholderStyle,
                        controller: authController.confirmPasswordController,
                        isRequired: true,
                        textInputAction: TextInputAction.done,
                      ),

                      SizedBox(height: UiScale.s(24)),

                      // Terms and Conditions Checkbox
                      Obx(
                        () => GestureDetector(
                          onTap: authController.toggleAcceptTerms,
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: UiScale.s(22),
                                height: UiScale.s(22),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFF00E5FF),
                                    width: UiScale.s(2),
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    UiScale.s(6),
                                  ),
                                  color: authController.acceptTerms.value
                                      ? const Color(0xFF00E5FF)
                                      : Colors.transparent,
                                ),
                                child: authController.acceptTerms.value
                                    ? Icon(
                                        Icons.check,
                                        size: UiScale.s(16),
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              SizedBox(width: UiScale.s(12)),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      fontSize: UiScale.s(13),
                                      color: Colors.white.withOpacity(0.7),
                                      height: 1.4,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text:
                                            'By signing up, you agree to our ',
                                      ),
                                      TextSpan(
                                        text: 'EULA',
                                        style: TextStyle(
                                          color: const Color(0xFF00E5FF),
                                          fontWeight: FontWeight.w600,
                                          fontSize: UiScale.s(13),
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => Get.toNamed(AppRoutes.eula),
                                      ),
                                      const TextSpan(text: ', '),
                                      TextSpan(
                                        text: 'Terms of Service',
                                        style: TextStyle(
                                          color: const Color(0xFF00E5FF),
                                          fontWeight: FontWeight.w600,
                                          fontSize: UiScale.s(13),
                                        ),
                                      ),
                                      const TextSpan(text: ' and '),
                                      TextSpan(
                                        text: 'Privacy Policy',
                                        style: TextStyle(
                                          color: const Color(0xFF00E5FF),
                                          fontWeight: FontWeight.w600,
                                          fontSize: UiScale.s(13),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: UiScale.s(32)),

                      // Continue Button
                      Obx(
                        () => Container(
                          width: double.infinity,
                          height: UiScale.s(56),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4FC3F7), Color(0xFF9C27B0)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(UiScale.s(16)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF4FC3F7).withOpacity(0.4),
                                blurRadius: UiScale.s(20),
                                offset: Offset(0, UiScale.s(10)),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: authController.isLoading.value
                                  ? null
                                  : authController.createAccount,
                              borderRadius: BorderRadius.circular(
                                UiScale.s(16),
                              ),
                              child: Center(
                                child: authController.isLoading.value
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
                                        'Start Your Journey',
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
                      SizedBox(height: UiScale.s(12)),

                      // Need help? Contact support
                      Center(
                        child: GestureDetector(
                          onTap: () async {
                            final Uri emailUri = Uri(
                              scheme: 'mailto',
                              path: 'support@sobersynq.org',
                              query: 'subject=Support Request - Create Account',
                            );
                            await launchUrl(emailUri, mode: LaunchMode.externalApplication);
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
                    ],
                  ),
                ),

                SizedBox(height: UiScale.s(40)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

