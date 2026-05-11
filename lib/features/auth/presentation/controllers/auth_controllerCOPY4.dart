import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../routes/app_routes.dart';

class AuthController extends GetxController {
  // Services
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();

  // Observable variables
  final RxBool isLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;
  final RxBool isConfirmPasswordVisible = false.obs;
  final RxBool rememberMe = false.obs;
  final RxBool acceptTerms = false.obs;
  final RxInt currentOnboardingPage = 0.obs;
  final RxBool isFirstTime = true.obs;
  final RxBool isLoggedIn = false.obs;
  final RxBool isAutoLoginEnabled = false.obs;
  final RxBool isResettingPassword = false.obs;

  // Form controllers
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final fullNameController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    checkFirstTime();
    checkLoginStatus();
    loadRememberMePreference();

    // Clear forms after preferences are loaded
    Future.delayed(Duration.zero, () {
      clearSignInForm();
      clearCreateAccountForm();
    });

    // Listen to Firebase auth state changes
    _authService.authStateChanges.listen((User? user) {
      isLoggedIn.value = user != null;
      print('Auth state changed: ${user?.email}');
    });
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    fullNameController.dispose();
    super.onClose();
  }

  // Check if it's the first time opening the app
  Future<void> checkFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    isFirstTime.value = prefs.getBool(AppConstants.isFirstTimeKey) ?? true;
  }

  // Check if user is already logged in
  Future<void> checkLoginStatus() async {
    isLoggedIn.value = _authService.isLoggedIn;
    print('Current login status: ${isLoggedIn.value}');
  }

  // Load remember me preference
  Future<void> loadRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    isAutoLoginEnabled.value =
        prefs.getBool(AppConstants.rememberMeKey) ?? false;

    // If remember me is enabled, load saved email
    if (isAutoLoginEnabled.value) {
      final savedEmail = prefs.getString(AppConstants.userEmailKey);
      if (savedEmail != null) {
        emailController.text = savedEmail;
      }
    }
  }

  // Check if user should be auto-logged in
  Future<bool> shouldAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMeEnabled =
        prefs.getBool(AppConstants.rememberMeKey) ?? false;
    final isFirebaseLoggedIn = _authService.isLoggedIn;
    final savedEmail = prefs.getString(AppConstants.userEmailKey);

    print('=== AUTO LOGIN CHECK ===');
    print('Remember me enabled: $rememberMeEnabled');
    print('Firebase logged in: $isFirebaseLoggedIn');
    print('Saved email: $savedEmail');
    print('Current Firebase user: ${_authService.currentUser?.email}');
    print('========================');

    return rememberMeEnabled && isFirebaseLoggedIn;
  }

  // Mark first time as completed
  Future<void> setFirstTimeCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.isFirstTimeKey, false);
    isFirstTime.value = false;
  }

  // Toggle password visibility
  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  // Toggle confirm password visibility
  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
  }

  // Toggle remember me
  void toggleRememberMe() {
    rememberMe.value = !rememberMe.value;
  }

  // Toggle terms acceptance
  void toggleAcceptTerms() {
    acceptTerms.value = !acceptTerms.value;
  }

  // Forgot Password - Shows dialog and sends reset email
  Future<void> forgotPassword() async {
    final resetEmailController = TextEditingController();

    // Show dialog
    final result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF1A2332),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.3),
            width: 1.5,
          ),
        ),
        title: const Text(
          'Reset Password',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your email address and we\'ll send you a link to reset your password.',
              style: TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: resetEmailController,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'name@email.com',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                filled: true,
                fillColor: const Color(0xFF0A0E1A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: const Color(0xFF00E5FF).withOpacity(0.3),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: const Color(0xFF00E5FF).withOpacity(0.3),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF00E5FF),
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final email = resetEmailController.text.trim();
              if (email.isEmpty) {
                Get.snackbar(
                  'Error',
                  'Please enter your email address',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red.withOpacity(0.8),
                  colorText: Colors.white,
                );
                return;
              }
              if (!GetUtils.isEmail(email)) {
                Get.snackbar(
                  'Error',
                  'Please enter a valid email address',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red.withOpacity(0.8),
                  colorText: Colors.white,
                );
                return;
              }
              Get.back(result: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E5FF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Send Link',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    // If user confirmed, send reset email
    if (result == true) {
      final email = resetEmailController.text.trim();

      try {
        isResettingPassword.value = true;

        // Send password reset email via Firebase
        await _authService.sendPasswordResetEmail(email);

        Get.snackbar(
          'Success',
          'Password reset link sent to $email. Please check your inbox.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF4CAF50),
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
      } catch (e) {
        Get.snackbar(
          'Error',
          'Failed to send reset link. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      } finally {
        isResettingPassword.value = false;
      }
    }

    resetEmailController.dispose();
  }

  Future<void> sendPasswordReset() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      Get.snackbar(
        'Reset Password',
        AppConstants.emailRequired,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar(
        'Reset Password',
        AppConstants.emailInvalid,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (isResettingPassword.value) return;

    isResettingPassword.value = true;
    try {
      await _authService.sendPasswordResetEmail(email);
    } catch (e) {
      Get.snackbar(
        'Reset Password',
        'Failed to send reset email. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isResettingPassword.value = false;
    }
  }

  /// Navigate to dedicated Forgot Password page
  void navigateToForgotPassword() {
    Get.toNamed('/forgot-password');
  }

  /// Send password reset email (for the dedicated page)
  Future<void> sendPasswordResetToEmail(String email) async {
    isResettingPassword.value = true;

    try {
      print('📧 Attempting to send reset email to: $email');

      // Send password reset email via Firebase
      await _authService.sendPasswordResetEmail(email);

      print('✅ Password reset request completed');

      Get.snackbar(
        'Email Sent!',
        'Password reset link has been sent to $email. Please check your inbox and spam folder.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 6),
      );

      // Navigate back to sign in after 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        Get.back();
      });
    } on FirebaseAuthException catch (e) {
      print('❌ Firebase Auth Error: ${e.code} - ${e.message}');

      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage =
              'No account found with this email. Please check your email or create a new account.';
          break;
        case 'invalid-email':
          errorMessage = 'Invalid email address format.';
          break;
        case 'too-many-requests':
          errorMessage = 'Too many attempts. Please try again later.';
          break;
        default:
          errorMessage = 'Failed to send reset email. Please try again.';
      }

      Get.snackbar(
        'Error',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
    } catch (e) {
      print('❌ Unknown error: $e');

      Get.snackbar(
        'Error',
        'An unexpected error occurred. Please check your internet connection and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isResettingPassword.value = false;
    }
  }

  // Navigate to next onboarding page
  void nextOnboardingPage() {
    if (currentOnboardingPage.value < 4) {
      currentOnboardingPage.value++;
    } else {
      completeOnboarding();
    }
  }

  // Switch auth tab (sign in or create account)
  void switchAuthTab(int tabIndex) {
    if (tabIndex == 0) {
      // Switching to Sign In tab
      clearCreateAccountForm();
    } else if (tabIndex == 1) {
      // Switching to Create Account tab
      clearSignInForm();
    }
    currentOnboardingPage.value = tabIndex;
  }

  // Skip onboarding
  void skipOnboarding() {
    completeOnboarding();
  }

  // Complete onboarding
  void completeOnboarding() async {
    await setFirstTimeCompleted();
    Get.offNamed(AppRoutes.auth);
  }

  // Navigate to sign in
  void navigateToSignIn() {
    clearSignInForm();
    Get.toNamed(AppRoutes.signIn);
  }

  // Navigate to create account
  void navigateToCreateAccount() {
    clearCreateAccountForm();
    Get.toNamed(AppRoutes.createAccount);
  }

  // Clear sign in form
  void clearSignInForm() {
    // Don't clear email if remember me is enabled
    if (!isAutoLoginEnabled.value) {
      emailController.clear();
    }
    passwordController.clear();
    rememberMe.value = false;
  }

  // Clear create account form
  void clearCreateAccountForm() {
    fullNameController.clear();
    emailController.clear();
    passwordController.clear();
    confirmPasswordController.clear();
    acceptTerms.value = false;
  }

  // Sign in
  Future<void> signIn() async {
    if (!validateSignInForm()) return;

    isLoading.value = true;

    try {
      final credential = await _authService.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (credential != null) {
        final user = credential.user;
        if (user != null && !user.emailVerified) {
          await _authService.sendEmailVerification(user: user);
          Get.snackbar(
            'Verify Email',
            'We sent a verification link to ${user.email}. Please verify your email before signing in.',
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 5),
          );
          await _authService.signOut();
          return;
        }

        // Check if user profile exists in Firestore, create if not
        final userProfile = await _firestoreService.getUserProfile(
          credential.user!.uid,
        );
        if (userProfile == null) {
          // Create user profile for existing users who don't have one
          await _firestoreService.createUserProfile(
            uid: credential.user!.uid,
            email: emailController.text.trim(),
            fullName: credential.user!.displayName ?? 'User',
            sobrietyStartDate: DateTime.now(),
          );
        }

        // Save remember me preference
        final prefs = await SharedPreferences.getInstance();
        if (rememberMe.value) {
          await prefs.setString(
            AppConstants.userEmailKey,
            emailController.text.trim(),
          );
          await prefs.setBool(AppConstants.rememberMeKey, true);
          isAutoLoginEnabled.value = true;
        } else {
          // Clear saved credentials if remember me is not checked
          await prefs.remove(AppConstants.userEmailKey);
          await prefs.setBool(AppConstants.rememberMeKey, false);
          isAutoLoginEnabled.value = false;
        }

        clearSignInForm();
        Get.offNamed(AppRoutes.home);
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to sign in. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Create account (from quick signup page)
  Future<void> createAccount() async {
    if (!validateCreateAccountForm()) return;

    isLoading.value = true;

    try {
      final credential = await _authService.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (credential != null) {
        final email = emailController.text.trim();
        final fullName = fullNameController.text.trim();

        // Update user profile with display name
        await _authService.updateUserProfile(displayName: fullName);

        // Create user profile in Firestore
        await _firestoreService.createUserProfile(
          uid: credential.user!.uid,
          email: email,
          fullName: fullName,
          sobrietyStartDate:
              DateTime.now(), // Default to current date, can be updated later
        );

        await _authService.sendEmailVerification(user: credential.user);

        // Save user email for convenience
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userEmailKey, email);
        await prefs.setBool(AppConstants.rememberMeKey, false);
        isAutoLoginEnabled.value = false;

        clearCreateAccountForm();
        clearSignInForm();
        emailController.text = email;
        rememberMe.value = false;
        currentOnboardingPage.value = 0;

        Get.snackbar(
          'Verify Your Email',
          'We sent a verification link to $email. Please verify your email before signing in.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 6),
        );

        await _authService.signOut();
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to create account. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ============================================================
  // NEW: Create account from onboarding flow with full data
  // ============================================================
  Future<void> createAccountFromOnboarding({
    required String email,
    required String phone,
    required String password,
    String? fullName,
    String? accountType,
    String? location,
    List<String>? goals,
    DateTime? sobrietyDate,
    Map<String, bool>? permissions,
    int? initialMood,
    int? initialCraving,
    String? initialNote,
    String? selectedPlan,
  }) async {
    // Validate required fields
    if (email.isEmpty) {
      Get.snackbar(
        'Error',
        'Email is required',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar(
        'Error',
        'Please enter a valid email address',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    if (password.isEmpty) {
      Get.snackbar(
        'Error',
        'Password is required',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    if (password.length < 8) {
      Get.snackbar(
        'Error',
        'Password must be at least 8 characters',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      print('🔐 Creating account from onboarding for: $email');

      // Create Firebase account
      final credential = await _authService.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential != null && credential.user != null) {
        print('✅ Firebase account created successfully');

        // Update user profile with display name if provided
        if (fullName != null && fullName.isNotEmpty) {
          await _authService.updateUserProfile(displayName: fullName);
        }

        // Create comprehensive user profile in Firestore with all onboarding data
        await _firestoreService.createUserProfile(
          uid: credential.user!.uid,
          email: email,
          fullName: fullName ?? email.split('@')[0],
          sobrietyStartDate: sobrietyDate ?? DateTime.now(),
          additionalData: {
            'phone': phone,
            'accountType': accountType,
            'location': location,
            'goals': goals ?? [],
            'permissions': permissions ?? {},
            'initialCheckIn': {
              'mood': initialMood,
              'craving': initialCraving,
              'note': initialNote,
              'timestamp': DateTime.now().toIso8601String(),
            },
            'selectedPlan': selectedPlan,
            'onboardingCompleted': true,
            'onboardingCompletedAt': DateTime.now().toIso8601String(),
          },
        );

        print('✅ User profile created in Firestore with onboarding data');

        // Send email verification
        await _authService.sendEmailVerification(user: credential.user);
        print('📧 Verification email sent');

        // Save user email for convenience
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userEmailKey, email);
        await prefs.setBool(AppConstants.rememberMeKey, false);
        isAutoLoginEnabled.value = false;

        // Mark onboarding as complete
        await setFirstTimeCompleted();

        // Clear forms
        clearCreateAccountForm();
        clearSignInForm();

        // Set email for easy sign in after verification
        emailController.text = email;
        rememberMe.value = false;
        currentOnboardingPage.value = 0;

        // Show success message
        Get.snackbar(
          'Welcome to SOBERSYNQ! 🎉',
          'We sent a verification link to $email. Please verify your email, then sign in to start your journey.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF4CAF50),
          colorText: Colors.white,
          duration: const Duration(seconds: 6),
        );

        // Sign out until email is verified
        await _authService.signOut();

        // Navigate to auth page (sign in)
        Get.offAllNamed(AppRoutes.auth);
      } else {
        throw Exception('Failed to create account');
      }
    } on FirebaseAuthException catch (e) {
      print('❌ Firebase Auth Error: ${e.code} - ${e.message}');

      String errorMessage;
      switch (e.code) {
        case 'email-already-in-use':
          errorMessage =
              'This email is already registered. Please sign in instead.';
          break;
        case 'invalid-email':
          errorMessage = 'Invalid email address format.';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Email/password accounts are not enabled.';
          break;
        case 'weak-password':
          errorMessage =
              'Password is too weak. Please use a stronger password.';
          break;
        default:
          errorMessage = 'Failed to create account. Please try again.';
      }

      Get.snackbar(
        'Error',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      print('❌ Unknown error: $e');
      Get.snackbar(
        'Error',
        'An unexpected error occurred. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Validate sign in form
  bool validateSignInForm() {
    if (emailController.text.isEmpty) {
      Get.snackbar('Error', AppConstants.emailRequired);
      return false;
    }

    if (!GetUtils.isEmail(emailController.text)) {
      Get.snackbar('Error', AppConstants.emailInvalid);
      return false;
    }

    if (passwordController.text.isEmpty) {
      Get.snackbar('Error', AppConstants.passwordRequired);
      return false;
    }

    return true;
  }

  // Validate create account form
  bool validateCreateAccountForm() {
    if (fullNameController.text.isEmpty) {
      Get.snackbar('Error', AppConstants.nameRequired);
      return false;
    }

    if (emailController.text.isEmpty) {
      Get.snackbar('Error', AppConstants.emailInvalid);
      return false;
    }

    if (!GetUtils.isEmail(emailController.text)) {
      Get.snackbar('Error', AppConstants.emailInvalid);
      return false;
    }

    if (passwordController.text.isEmpty) {
      Get.snackbar('Error', AppConstants.passwordRequired);
      return false;
    }

    if (passwordController.text.length < 8) {
      Get.snackbar('Error', AppConstants.passwordMinLength);
      return false;
    }

    if (passwordController.text != confirmPasswordController.text) {
      Get.snackbar('Error', AppConstants.passwordMismatch);
      return false;
    }

    if (!acceptTerms.value) {
      Get.snackbar('Error', AppConstants.termsRequired);
      return false;
    }

    return true;
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _authService.signOut();

      // Clear local preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.userEmailKey);
      await prefs.setBool(AppConstants.rememberMeKey, false);
      isAutoLoginEnabled.value = false;

      Get.offNamed(AppRoutes.auth);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to sign out. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Clear all saved preferences (for testing)
  Future<void> clearAllPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.userEmailKey);
    await prefs.setBool(AppConstants.rememberMeKey, false);
    await prefs.setBool(AppConstants.isFirstTimeKey, true);
    isAutoLoginEnabled.value = false;
    isFirstTime.value = true;

    print('All preferences cleared for testing');
  }

  // Get current auth status for debugging
  Future<void> printAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    print('=== AUTH STATUS ===');
    print('Is first time: ${isFirstTime.value}');
    print('Is logged in: ${isLoggedIn.value}');
    print('Auto login enabled: ${isAutoLoginEnabled.value}');
    print('Remember me saved: ${prefs.getBool(AppConstants.rememberMeKey)}');
    print('Saved email: ${prefs.getString(AppConstants.userEmailKey)}');
    print('Firebase user: ${_authService.currentUser?.email}');
    print('==================');
  }
}
