import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../routes/app_routes.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../controllers/auth_controller.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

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
                        child: Center(
                          child: Text(
                            'SOBERSYNQ',
                            style: TextStyle(
                              fontSize: UiScale.s(24),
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
                      // Title
                      Text(
                        'Sign In',
                        style: TextStyle(
                          fontSize: UiScale.s(32),
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Subtitle with link
                      Row(
                        children: [
                          Text(
                            'New here? ',
                            style: TextStyle(
                              fontSize: UiScale.s(14),
                              color: Colors.white.withOpacity(0.7),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              // Switch to Create Account tab
                              Get.find<AuthController>().switchAuthTab(1);
                            },
                            child: Text(
                              'Create Account',
                              style: TextStyle(
                                fontSize: UiScale.s(14),
                                color: const Color(0xFF00E5FF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: UiScale.s(24)),

                      // Divider line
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
                        onChanged: (_) => authController.clearSignInError(),
                        isRequired: true,
                        textInputAction: TextInputAction.next,
                      ),

                      SizedBox(height: UiScale.s(20)),

                      // Password Field Label with Forgot Password
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Password',
                            style: TextStyle(
                              fontSize: UiScale.s(13),
                              color: Colors.white.withOpacity(0.8),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              // Navigate to dedicated forgot password page
                              authController.navigateToForgotPassword();
                            },
                            child: Text(
                              'Forgot Password?',
                              style: TextStyle(
                                fontSize: UiScale.s(13),
                                color: const Color(0xFF00E5FF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(8)),

                      // Password Field
                      CustomPasswordField(
                        hintText: 'Password',
                        hintStyle: placeholderStyle,
                        controller: authController.passwordController,
                        onChanged: (_) => authController.clearSignInError(),
                        isRequired: true,
                        textInputAction: TextInputAction.done,
                      ),

                      SizedBox(height: UiScale.s(20)),

                      // Remember Me Checkbox
                      Obx(
                        () => GestureDetector(
                          onTap: authController.toggleRememberMe,
                          behavior: HitTestBehavior.opaque,
                          child: Row(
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
                                  color: authController.rememberMe.value
                                      ? const Color(0xFF00E5FF)
                                      : Colors.transparent,
                                ),
                                child: authController.rememberMe.value
                                    ? Icon(
                                        Icons.check,
                                        size: UiScale.s(16),
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              SizedBox(width: UiScale.s(12)),
                              Text(
                                'Remember me',
                                style: TextStyle(
                                  fontSize: UiScale.s(14),
                                  color: Colors.white.withOpacity(0.9),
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
                                  : authController.signIn,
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
                                        'Continue Your Journey',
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
                      Obx(() {
                        final errorMessage =
                            authController.signInErrorMessage.value;
                        if (errorMessage == null || errorMessage.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: EdgeInsets.only(top: UiScale.s(12)),
                          child: Text(
                            errorMessage,
                            style: TextStyle(
                              color: const Color(0xFFFF6B6B),
                              fontSize: UiScale.s(13),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }),
                      SizedBox(height: UiScale.s(20)),
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: const Color(0xFF00E5FF).withOpacity(0.3),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: UiScale.s(12),
                            ),
                            child: Text(
                              'Or sign in with your account',
                              style: TextStyle(
                                color: const Color(0xFF7DD3FC),
                                fontSize: UiScale.s(13),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: const Color(0xFF00E5FF).withOpacity(0.3),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(16)),
                      Obx(
                        () => Column(
                          children: [
                            _socialButton(
                              icon: const FaIcon(
                                FontAwesomeIcons.google,
                                color: Color(0xFFEA4335),
                              ),
                              label: 'Continue with Google',
                              onTap: authController.isLoading.value
                                  ? null
                                  : authController.signInWithGoogle,
                            ),
                            SizedBox(height: UiScale.s(10)),
                            _socialButton(
                              icon: const FaIcon(
                                FontAwesomeIcons.facebookF,
                                color: Color(0xFF1877F2),
                              ),
                              label: 'Continue with Facebook',
                              onTap: authController.isLoading.value
                                  ? null
                                  : authController.signInWithFacebook,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: UiScale.s(16)),
                // EULA Consent Text
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: UiScale.s(12),
                      color: Colors.white.withOpacity(0.6),
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(
                        text: 'By signing up, you agree to our ',
                      ),
                      TextSpan(
                        text: 'EULA',
                        style: TextStyle(
                          color: const Color(0xFF00E5FF),
                          fontWeight: FontWeight.w600,
                          fontSize: UiScale.s(12),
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
                          fontSize: UiScale.s(12),
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => Get.toNamed(AppRoutes.termsOfService),
                      ),
                      const TextSpan(text: ' and '),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: TextStyle(
                          color: const Color(0xFF00E5FF),
                          fontWeight: FontWeight.w600,
                          fontSize: UiScale.s(12),
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => Get.toNamed(AppRoutes.privacyPolicy),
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

  Widget _socialButton({
    required Widget icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(UiScale.s(14)),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: UiScale.s(14),
            vertical: UiScale.s(12),
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF0A0E1A).withOpacity(0.7),
            borderRadius: BorderRadius.circular(UiScale.s(14)),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.25),
            ),
          ),
          child: Row(
            children: [
              SizedBox(width: UiScale.s(22), child: Center(child: icon)),
              SizedBox(width: UiScale.s(12)),
              Text(
                label,
                style: TextStyle(
                  fontSize: UiScale.s(15),
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

