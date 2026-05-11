import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/session_timeout_service.dart';
import '../../../../routes/app_routes.dart';
import '../../../countdown/presentation/controllers/countdown_controller.dart';

class AuthController extends GetxController {
  static const Duration _authFlowTimeout = Duration(seconds: 20);
  static const String _nonceCharset =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';

  // Services
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: const ['email']);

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
  final RxnString signInErrorMessage = RxnString();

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

      if (user != null) {
        // Start idle-timeout clock on any sign-in path.
        if (Get.isRegistered<SessionTimeoutService>()) {
          Get.find<SessionTimeoutService>().start();
        }
        // ✅ Initialize CountdownController when user logs in
        if (!Get.isRegistered<CountdownController>()) {
          Get.put(CountdownController(), permanent: true);
        }
      }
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
    // ✅ Check if logged-in user is blocked
    if (isLoggedIn.value) {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        try {
          final userProfile = await _firestoreService.getUserProfile(
            currentUser.uid,
          );

          final isBlocked = userProfile?['blocked'] == true;

          if (isBlocked) {
            await _authService.signOut();
            _showBlockedAccountDialog();
            return;
          }

          final isRemoved = userProfile?['isActive'] == false;
          if (isRemoved) {
            await _authService.signOut();
            _showAccountRecoveryDialog(currentUser.uid);
            return;
          }
        } catch (e) {
          if (kDebugMode) debugPrint('[Auth] blocked-status check failed: $e');
        }
      }

      // Only initialize CountdownController if not blocked
      if (!Get.isRegistered<CountdownController>()) {
        Get.put(CountdownController(), permanent: true);
      }
    }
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
    // Session persistence follows Firebase auth state.
    // "Remember me" only controls convenience behavior (e.g., prefilled email).
    return _authService.isLoggedIn;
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
      await _authService.sendPasswordResetEmail(email);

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
    signInErrorMessage.value = null;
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
    signInErrorMessage.value = null;

    if (!validateSignInForm()) return;
    if (isLoading.value) return;

    isLoading.value = true;

    try {
      final credential = await _authService
          .signInWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text,
            showError: false,
            rethrowExceptions: true,
          )
          .timeout(_authFlowTimeout);

      // Guard: FirebaseAuthService returns null on any sign-in error (e.g., wrong
      // password, recaptcha/config issues). Surface a user-facing error instead
      // of silently staying on the login page.
      if (credential == null) {
        const errorMessage = 'Failed to sign in. Please try again.';
        signInErrorMessage.value = errorMessage;
        _showSignInError(errorMessage);
        return;
      }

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
      Map<String, dynamic>? userProfile;
      var profileLookupTimedOut = false;

      try {
        userProfile = await _firestoreService
            .getUserProfile(credential.user!.uid)
            .timeout(_authFlowTimeout);
      } on TimeoutException {
        _logAuthEvent('Email sign-in profile lookup timed out');
        profileLookupTimedOut = true;
        userProfile = null;
      } catch (e, stackTrace) {
        _logAuthEvent('Email sign-in profile lookup failed', e, stackTrace);
        profileLookupTimedOut = true;
        userProfile = null;
      }

      if (userProfile == null && !profileLookupTimedOut) {
        // Create user profile for existing users who don't have one
        try {
          await _firestoreService
              .createUserProfile(
                uid: credential.user!.uid,
                email: emailController.text.trim(),
                fullName: credential.user!.displayName ?? 'User',
                sobrietyStartDate: DateTime.now(),
                additionalData: {'isOnboarded': false},
              )
              .timeout(_authFlowTimeout);
          // Fetch the profile again to check isOnboarded
          userProfile = await _firestoreService
              .getUserProfile(credential.user!.uid)
              .timeout(_authFlowTimeout);
        } on TimeoutException {
          _logAuthEvent('Email sign-in profile creation timed out');
          userProfile = null;
        } catch (e, stackTrace) {
          _logAuthEvent('Email sign-in profile creation failed', e, stackTrace);
          userProfile = null;
        }
      }

      final isBlocked = userProfile?['blocked'] == true;

      if (isBlocked) {
        await _authService.signOut();
        signInErrorMessage.value =
            'Unable to log in. Your account has been blocked by an administrator. Please contact support.';
        _showBlockedAccountDialog();
        return;
      }

      final isRemoved = userProfile?['isActive'] == false;
      if (isRemoved) {
        await _authService.signOut();
        _showAccountRecoveryDialog(credential.user!.uid);
        return;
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

      // ✅ Initialize CountdownController which will auto-load sobriety date
      if (!Get.isRegistered<CountdownController>()) {
        Get.put(CountdownController(), permanent: true);
      }

      clearSignInForm();

      final isOnboarded = userProfile?['isOnboarded'] ?? false;
      if (isOnboarded == false) {
        Get.offNamed(AppRoutes.onboarding);
      } else {
        // Navigate to Home tab (index 0), not Profile
        Get.offNamed(AppRoutes.home, arguments: {'initialIndex': 0});
      }
    } on FirebaseAuthMultiFactorException catch (e) {
      // User has MFA enrolled — route to the TOTP challenge screen.
      isLoading.value = false;
      Get.toNamed(AppRoutes.mfaChallenge, arguments: {'resolver': e.resolver});
      return;
    } on TimeoutException {
      signInErrorMessage.value =
          'Sign in timed out. Please check your internet and try again.';
      _showSignInError(signInErrorMessage.value!);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          signInErrorMessage.value = 'Invalid email or password.';
          break;
        case 'invalid-email':
          signInErrorMessage.value = AppConstants.emailInvalid;
          break;
        case 'too-many-requests':
          signInErrorMessage.value =
              'Too many attempts. Please try again later.';
          break;
        default:
          signInErrorMessage.value = 'Failed to sign in. Please try again.';
      }
      _showSignInError(
        signInErrorMessage.value ?? 'Failed to sign in. Please try again.',
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[Auth] sign-in error: $e');
      signInErrorMessage.value = 'Failed to sign in. Please try again.';
      _showSignInError(signInErrorMessage.value!);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signInWithGoogle() async {
    if (isLoading.value) return;
    isLoading.value = true;
    signInErrorMessage.value = null;

    try {
      UserCredential credential;

      if (kIsWeb) {
        credential = await _firebaseAuth.signInWithPopup(GoogleAuthProvider());
      } else {
        await _googleSignIn.signOut();
        final googleUser = await _googleSignIn.signIn();
        if (googleUser == null) return;

        final googleAuth = await googleUser.authentication;
        if (googleAuth.idToken == null && googleAuth.accessToken == null) {
          _showSignInError(
            'Google sign-in configuration is incomplete. Check google-services.json and SHA fingerprints.',
          );
          return;
        }
        final googleCredential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        credential = await _firebaseAuth.signInWithCredential(googleCredential);
      }

      await _completeSocialSignIn(
        credential,
        fallbackEmail: credential.user?.email,
      );
    } on FirebaseAuthException catch (e) {
      _showSignInError(_socialSignInErrorMessage(e));
    } on PlatformException catch (e) {
      _showSignInError(_platformSignInErrorMessage('Google', e));
    } catch (_) {
      _showSignInError('Google sign in failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signInWithFacebook() async {
    if (isLoading.value) return;
    isLoading.value = true;
    signInErrorMessage.value = null;

    try {
      UserCredential credential;

      if (kIsWeb) {
        credential = await _firebaseAuth.signInWithPopup(
          FacebookAuthProvider(),
        );
      } else {
        final loginResult = await FacebookAuth.instance.login(
          permissions: const ['email', 'public_profile'],
          loginBehavior: GetPlatform.isAndroid
              ? LoginBehavior.webOnly
              : LoginBehavior.nativeWithFallback,
        );

        if (loginResult.status == LoginStatus.cancelled) return;
        if (loginResult.status == LoginStatus.failed) {
          _showSignInError(
            loginResult.message ??
                'Facebook login failed. Check Facebook app setup and key hashes.',
          );
          return;
        }
        if (loginResult.accessToken == null) {
          _showSignInError(
            'Facebook login returned no access token. Check OAuth redirect and app hash setup.',
          );
          return;
        }

        final facebookCredential = FacebookAuthProvider.credential(
          loginResult.accessToken!.tokenString,
        );
        credential = await _firebaseAuth.signInWithCredential(
          facebookCredential,
        );
      }

      await _completeSocialSignIn(
        credential,
        fallbackEmail: credential.user?.email,
      );
    } on FirebaseAuthException catch (e) {
      _showSignInError(_socialSignInErrorMessage(e));
    } on PlatformException catch (e) {
      _showSignInError(_platformSignInErrorMessage('Facebook', e));
    } catch (_) {
      _showSignInError('Facebook sign in failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signInWithApple() async {
    if (isLoading.value) return;
    isLoading.value = true;
    signInErrorMessage.value = null;

    try {
      UserCredential credential;
      String? fallbackEmail;
      String? fallbackFullName;

      if (kIsWeb) {
        final appleProvider = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        credential = await _firebaseAuth.signInWithPopup(appleProvider);
      } else {
        final available = await SignInWithApple.isAvailable();
        if (!available) {
          _showSignInError('Apple sign in is not available on this device.');
          return;
        }

        final rawNonce = _generateNonce();
        final appleCredential = await SignInWithApple.getAppleIDCredential(
          scopes: const [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
          nonce: _sha256OfString(rawNonce),
          webAuthenticationOptions: GetPlatform.isAndroid
              ? WebAuthenticationOptions(
                  clientId: 'com.sober.synq.auth',
                  redirectUri: Uri.parse(
                    'https://sober-synq.firebaseapp.com/__/auth/handler',
                  ),
                )
              : null,
        );

        final identityToken = appleCredential.identityToken;
        if (identityToken == null || identityToken.isEmpty) {
          _showSignInError(
            'Apple sign in did not return an identity token. Please try again.',
          );
          return;
        }

        fallbackEmail = appleCredential.email;
        fallbackFullName = _buildAppleDisplayName(appleCredential);
        final oauthCredential = AppleAuthProvider.credentialWithIDToken(
          identityToken,
          rawNonce,
          AppleFullPersonName(
            givenName: appleCredential.givenName,
            familyName: appleCredential.familyName,
          ),
        );
        credential = await _firebaseAuth.signInWithCredential(oauthCredential);
      }

      await _completeSocialSignIn(
        credential,
        fallbackEmail: credential.user?.email ?? fallbackEmail,
        fallbackFullName: fallbackFullName,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code != AuthorizationErrorCode.canceled) {
        _logAuthEvent('Apple authorization failed ${e.code}', e.message);
        _showSignInError(
          e.message.isNotEmpty
              ? e.message
              : 'Apple sign in failed. Please check Apple provider setup.',
        );
      }
    } on FirebaseAuthException catch (e) {
      _showSignInError(_socialSignInErrorMessage(e));
    } on PlatformException catch (e) {
      _logAuthEvent('Apple platform sign-in failed ${e.code}', e.message);
      _showSignInError(_platformSignInErrorMessage('Apple', e));
    } catch (e, stackTrace) {
      _logAuthEvent('Apple sign-in failed', e, stackTrace);
      _showSignInError('Apple sign in failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _completeSocialSignIn(
    UserCredential credential, {
    String? fallbackEmail,
    String? fallbackFullName,
  }) async {
    final user = credential.user;
    if (user == null) {
      _showSignInError('Failed to sign in. Please try again.');
      return;
    }

    Map<String, dynamic>? userProfile;
    var profileLookupTimedOut = false;

    try {
      userProfile = await _firestoreService
          .getUserProfile(user.uid)
          .timeout(_authFlowTimeout);
    } on TimeoutException {
      _logAuthEvent('Social sign-in profile lookup timed out');
      profileLookupTimedOut = true;
      userProfile = null;
    } catch (e, stackTrace) {
      _logAuthEvent('Social sign-in profile lookup failed', e, stackTrace);
      profileLookupTimedOut = true;
      userProfile = null;
    }

    if (userProfile == null && !profileLookupTimedOut) {
      final profileEmail = user.email ?? fallbackEmail ?? '';
      final profileFullName = user.displayName?.trim();
      try {
        await _firestoreService
            .createUserProfile(
              uid: user.uid,
              email: profileEmail,
              fullName: (profileFullName != null && profileFullName.isNotEmpty)
                  ? profileFullName
                  : (fallbackFullName != null && fallbackFullName.isNotEmpty)
                  ? fallbackFullName
                  : 'User',
              sobrietyStartDate: DateTime.now(),
              additionalData: {
                'isOnboarded': false,
                'authProvider': credential.credential?.providerId,
              },
            )
            .timeout(_authFlowTimeout);
        userProfile = await _firestoreService
            .getUserProfile(user.uid)
            .timeout(_authFlowTimeout);
      } on TimeoutException {
        _logAuthEvent('Social sign-in profile creation timed out');
        userProfile = null;
      } catch (e, stackTrace) {
        _logAuthEvent('Social sign-in profile creation failed', e, stackTrace);
        userProfile = null;
      }
    }

    final isBlocked = userProfile?['blocked'] == true;
    if (isBlocked) {
      await _authService.signOut();
      signInErrorMessage.value =
          'Unable to log in. Your account has been blocked by an administrator. Please contact support.';
      _showBlockedAccountDialog();
      return;
    }

    final isRemoved = userProfile?['isActive'] == false;
    if (isRemoved) {
      await _authService.signOut();
      _showAccountRecoveryDialog(user.uid);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final rememberEmail = user.email ?? fallbackEmail;
    if (rememberMe.value && rememberEmail != null && rememberEmail.isNotEmpty) {
      await prefs.setString(AppConstants.userEmailKey, rememberEmail);
      await prefs.setBool(AppConstants.rememberMeKey, true);
      isAutoLoginEnabled.value = true;
    } else {
      await prefs.remove(AppConstants.userEmailKey);
      await prefs.setBool(AppConstants.rememberMeKey, false);
      isAutoLoginEnabled.value = false;
    }

    if (!Get.isRegistered<CountdownController>()) {
      Get.put(CountdownController(), permanent: true);
    }

    clearSignInForm();
    final isOnboarded = userProfile?['isOnboarded'] ?? false;
    if (isOnboarded == false) {
      Get.offNamed(AppRoutes.onboarding);
    } else {
      Get.offNamed(AppRoutes.home);
    }
  }

  void _logAuthEvent(String message, [Object? error, StackTrace? stackTrace]) {
    final suffix = error == null ? '' : ': $error';
    debugPrint('[Auth] $message$suffix');
    if (stackTrace != null && kDebugMode) {
      debugPrint(stackTrace.toString());
    }
  }

  String _socialSignInErrorMessage(FirebaseAuthException e) {
    _logAuthEvent('Social sign-in FirebaseAuthException ${e.code}', e.message);

    switch (e.code) {
      case 'account-exists-with-different-credential':
        return 'This email is already linked to a different sign in method.';
      case 'operation-not-allowed':
        return 'This sign in provider is not enabled in Firebase.';
      case 'invalid-credential':
        return 'Provider configuration is incomplete. Check Firebase OAuth setup.';
      case 'missing-or-invalid-nonce':
        return 'Apple sign in security validation failed. Please try again.';
      case 'configuration-not-found':
        return 'Provider configuration is incomplete. Check Firebase setup files.';
      case 'invalid-client':
        return 'OAuth client is invalid. Check provider client ID and app bundle/package settings.';
      case 'invalid-oauth-response':
        return 'OAuth response was invalid. Please verify redirect URI configuration.';
      case 'web-context-cancelled':
        return 'Sign in was cancelled.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return 'Sign in failed. Please try again.';
    }
  }

  String _platformSignInErrorMessage(String provider, PlatformException e) {
    final code = e.code.toLowerCase();
    final message = (e.message ?? '').trim();

    if (code.contains('canceled') ||
        code.contains('cancelled') ||
        message.toLowerCase().contains('cancel')) {
      return '$provider sign in was cancelled.';
    }

    if (provider == 'Google') {
      return 'Google sign in failed. Verify SHA-1/SHA-256 and google-services configuration.';
    }
    if (provider == 'Facebook') {
      return 'Facebook sign in failed. Verify key hash, package/class name, and OAuth redirect URI.';
    }
    if (provider == 'Apple') {
      return 'Apple sign in failed. Verify the Apple Sign-In capability, bundle ID, and Firebase Apple provider setup.';
    }

    return '$provider sign in failed. Please try again.';
  }

  void _showSignInError(String message) {
    // Ensure loading state is cleared before rendering any blocking UI.
    isLoading.value = false;

    if (GetPlatform.isIOS) {
      final context = Get.overlayContext;
      if (context == null) {
        Get.snackbar('Error', message, snackPosition: SnackPosition.BOTTOM);
        return;
      }

      showCupertinoDialog<void>(
        context: context,
        builder: (dialogContext) => CupertinoAlertDialog(
          title: const Text('Error'),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(dialogContext, rootNavigator: true).pop();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    Get.snackbar('Error', message, snackPosition: SnackPosition.BOTTOM);
  }

  void _showBlockedAccountDialog() {
    // Ensure loading state is cleared before rendering any blocking UI.
    isLoading.value = false;

    const message =
        'Unable to log in. Your account has been blocked by an administrator. Please contact our support team for help.';

    if (GetPlatform.isIOS) {
      final context = Get.overlayContext;
      if (context == null) {
        Get.snackbar(
          'Account Blocked',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
        return;
      }

      showCupertinoDialog<void>(
        context: context,
        builder: (dialogContext) => CupertinoAlertDialog(
          title: const Text('Unable to Log In'),
          content: const Text(
            'Unable to log in. Your account has been blocked by an administrator. Please contact our support team for help.',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(dialogContext, rootNavigator: true).pop();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final context = Get.overlayContext;
    if (context == null) {
      Get.snackbar(
        'Account Blocked',
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unable to Log In'),
        content: const Text(
          'Unable to log in. Your account has been blocked by an administrator. Please contact our support team for help.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext, rootNavigator: true).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showAccountRecoveryDialog(String uid) {
    isLoading.value = false;
    const title = 'Retrieve Account';
    const message =
        'This account was previously removed. Do you want to retrieve your account?';

    void onNo(BuildContext dialogContext) {
      Navigator.of(dialogContext, rootNavigator: true).pop();
      Get.offAllNamed(AppRoutes.createAccount);
    }

    Future<void> onYes(BuildContext dialogContext) async {
      Navigator.of(dialogContext, rootNavigator: true).pop();
      await _reactivateAccount(uid);
    }

    if (GetPlatform.isIOS) {
      final ctx = Get.overlayContext;
      if (ctx == null) return;
      showCupertinoDialog<void>(
        context: ctx,
        builder: (dlg) => CupertinoAlertDialog(
          title: const Text(title),
          content: const Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => onNo(dlg),
              child: const Text('No'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => onYes(dlg),
              child: const Text('Yes'),
            ),
          ],
        ),
      );
      return;
    }

    final ctx = Get.overlayContext;
    if (ctx == null) return;
    showDialog<void>(
      context: ctx,
      builder: (dlg) => AlertDialog(
        title: const Text(title),
        content: const Text(message),
        actions: [
          TextButton(
            onPressed: () => onNo(dlg),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => onYes(dlg),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  Future<void> _reactivateAccount(String uid) async {
    try {
      await _firestoreService.reactivateUserAccount(uid);
      if (!Get.isRegistered<CountdownController>()) {
        Get.put(CountdownController(), permanent: true);
      }
      Get.offAllNamed(AppRoutes.home, arguments: {'initialIndex': 0});
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to retrieve account. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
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
        showError: false,
        rethrowExceptions: true,
      );

      if (credential != null) {
        final email = emailController.text.trim();
        final fullName = fullNameController.text.trim();

        // Update user profile with display name
        try {
          await _authService.updateUserProfile(displayName: fullName);
        } catch (e, stackTrace) {
          _logAuthEvent(
            'Display name update failed during signup',
            e,
            stackTrace,
          );
        }

        // Create user profile in Firestore
        try {
          await _firestoreService
              .createUserProfile(
                uid: credential.user!.uid,
                email: email,
                fullName: fullName,
                sobrietyStartDate:
                    DateTime.now(), // Default to current date, can be updated later
                additionalData: {
                  'isOnboarded': false,
                }, // User needs to complete onboarding
              )
              .timeout(_authFlowTimeout);
        } on TimeoutException {
          _logAuthEvent('Firestore profile creation timed out during signup');
        } catch (e, stackTrace) {
          _logAuthEvent(
            'Firestore profile creation failed during signup',
            e,
            stackTrace,
          );
        }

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
      } else {
        _showSignInError('Failed to create account. Please try again.');
      }
    } on FirebaseAuthException catch (e) {
      _logAuthEvent(
        'Create account FirebaseAuthException ${e.code}',
        e.message,
      );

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
        case 'network-request-failed':
          errorMessage =
              'Network error. Please check your internet connection.';
          break;
        default:
          errorMessage = 'Failed to create account. Please try again.';
      }

      _showSignInError(errorMessage);
    } catch (e) {
      _logAuthEvent('Create account failed', e);
      _showSignInError('Failed to create account. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // ============================================================
  // ✅ UPDATED: Create account from onboarding with sobriety date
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
      // Create Firebase account
      final credential = await _authService.createUserWithEmailAndPassword(
        email: email,
        password: password,
        showError: false,
        rethrowExceptions: true,
      );

      if (credential != null && credential.user != null) {
        // Update user profile with display name if provided
        if (fullName != null && fullName.isNotEmpty) {
          try {
            await _authService.updateUserProfile(displayName: fullName);
          } catch (e, stackTrace) {
            _logAuthEvent(
              'Display name update failed during onboarding signup',
              e,
              stackTrace,
            );
          }
        }

        // ✅ Prepare comprehensive user profile data
        final Map<String, dynamic> additionalData = {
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
          'isOnboarded': true, // User completed full onboarding
        };

        // ✅ CRITICAL: Use sobriety date from onboarding or default to now
        final finalSobrietyDate = sobrietyDate ?? DateTime.now();

        // Create comprehensive user profile in Firestore with all onboarding data
        var profileCreated = false;
        try {
          await _firestoreService
              .createUserProfile(
                uid: credential.user!.uid,
                email: email,
                fullName: fullName ?? email.split('@')[0],
                sobrietyStartDate: finalSobrietyDate,
                additionalData: additionalData,
              )
              .timeout(_authFlowTimeout);
          profileCreated = true;
        } on TimeoutException {
          _logAuthEvent(
            'Firestore profile creation timed out during onboarding signup',
          );
        } catch (e, stackTrace) {
          _logAuthEvent(
            'Firestore profile creation failed during onboarding signup',
            e,
            stackTrace,
          );
        }

        // ✅ Initialize CountdownController with the sobriety date
        if (profileCreated) {
          final countdownController = Get.isRegistered<CountdownController>()
              ? Get.find<CountdownController>()
              : Get.put(CountdownController(), permanent: true);

          // The controller will load from Firestore automatically, but we ensure it's set
          await countdownController.setSobrietyDate(finalSobrietyDate);
        }

        // Send email verification
        await _authService.sendEmailVerification(user: credential.user);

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
      _logAuthEvent(
        'Onboarding create account FirebaseAuthException ${e.code}',
        e.message,
      );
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
        case 'network-request-failed':
          errorMessage =
              'Network error. Please check your internet connection.';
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
      _logAuthEvent('Onboarding create account failed', e);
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

  // ============================================================
  // ✅ Complete onboarding for existing user (already has Firebase account)
  // ============================================================
  Future<void> completeExistingUserOnboarding({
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
    final user = _authService.currentUser;
    if (user == null) {
      Get.snackbar(
        'Error',
        'You must be logged in to complete onboarding.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      // Prepare onboarding data
      final Map<String, dynamic> onboardingData = {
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
        'isOnboarded': true,
      };

      // Update sobriety date if provided
      if (sobrietyDate != null) {
        onboardingData['sobrietyStartDate'] = sobrietyDate;
      }

      // Update user profile in Firestore
      await _firestoreService.updateUserProfile(user.uid, onboardingData);
      await _firestoreService.updateUserProfile(user.uid, {
        'isOnboarded': true,
      });

      // Update CountdownController with the sobriety date if provided
      if (sobrietyDate != null) {
        final countdownController = Get.isRegistered<CountdownController>()
            ? Get.find<CountdownController>()
            : Get.put(CountdownController(), permanent: true);

        await countdownController.setSobrietyDate(sobrietyDate);
      }

      // Mark onboarding as complete
      await setFirstTimeCompleted();

      // Show success message
      Get.snackbar(
        'Onboarding Complete! 🎉',
        'Your profile has been updated. Welcome to SOBERSYNQ!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );

      // Navigate to home
      Get.offAllNamed(AppRoutes.home);
    } catch (e) {
      if (kDebugMode) debugPrint('[Auth] onboarding error: $e');
      Get.snackbar(
        'Error',
        'Failed to complete onboarding. Please try again.',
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
      signInErrorMessage.value = AppConstants.emailRequired;
      Get.snackbar('Error', AppConstants.emailRequired);
      return false;
    }

    if (!GetUtils.isEmail(emailController.text)) {
      signInErrorMessage.value = AppConstants.emailInvalid;
      Get.snackbar('Error', AppConstants.emailInvalid);
      return false;
    }

    if (passwordController.text.isEmpty) {
      signInErrorMessage.value = AppConstants.passwordRequired;
      Get.snackbar('Error', AppConstants.passwordRequired);
      return false;
    }

    signInErrorMessage.value = null;
    return true;
  }

  void clearSignInError() {
    if (signInErrorMessage.value != null) {
      signInErrorMessage.value = null;
    }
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
      // Stop idle-timeout clock before signing out to avoid double-signout.
      if (Get.isRegistered<SessionTimeoutService>()) {
        Get.find<SessionTimeoutService>().stop();
      }

      if (!kIsWeb) {
        await GoogleSignIn().signOut();
        await FacebookAuth.instance.logOut();
      }
      await _authService.signOut();

      // Clear local preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.userEmailKey);
      await prefs.setBool(AppConstants.rememberMeKey, false);
      isAutoLoginEnabled.value = false;

      // ✅ Clean up CountdownController on sign out
      if (Get.isRegistered<CountdownController>()) {
        Get.delete<CountdownController>();
      }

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
  }

  String _generateNonce([int length = 32]) {
    final random = Random.secure();
    return List.generate(
      length,
      (_) => _nonceCharset[random.nextInt(_nonceCharset.length)],
    ).join();
  }

  String _sha256OfString(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  String? _buildAppleDisplayName(AuthorizationCredentialAppleID credential) {
    final parts = [
      credential.givenName?.trim(),
      credential.familyName?.trim(),
    ].whereType<String>().where((part) => part.isNotEmpty).toList();

    if (parts.isEmpty) {
      return null;
    }
    return parts.join(' ');
  }
}
