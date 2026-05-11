import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with email and password
  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
    bool showError = true,
    bool rethrowExceptions = false,
  }) async {
    try {
      // For development, we'll add a small delay to handle reCAPTCHA issues
      await Future.delayed(const Duration(milliseconds: 500));

      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      if (rethrowExceptions) rethrow;

      // Handle reCAPTCHA configuration issues
      if (e.code == 'configuration-not-found' ||
          e.message?.contains('reCAPTCHA') == true) {
        if (showError) {
          Get.snackbar(
            'Configuration Issue',
            'Please contact support. Authentication is not configured correctly.',
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 5),
          );
        }
      } else if (showError) {
        _handleAuthException(e);
      }
      return null;
    } catch (e) {
      if (rethrowExceptions) rethrow;
      if (showError) {
        Get.snackbar(
          'Error',
          'An unexpected error occurred. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return null;
    }
  }

  // Create account with email and password
  Future<UserCredential?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    bool showError = true,
    bool rethrowExceptions = false,
  }) async {
    try {
      // For development, we'll add a small delay to handle reCAPTCHA issues
      await Future.delayed(const Duration(milliseconds: 500));

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      if (rethrowExceptions) rethrow;

      // Handle reCAPTCHA configuration issues
      if (e.code == 'configuration-not-found' ||
          e.message?.contains('reCAPTCHA') == true) {
        if (showError) {
          Get.snackbar(
            'Configuration Issue',
            'Please contact support. Account creation is not configured correctly.',
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 5),
          );
        }
      } else if (showError) {
        _handleAuthException(e);
      }
      return null;
    } catch (e) {
      if (rethrowExceptions) rethrow;
      if (showError) {
        Get.snackbar(
          'Error',
          'An unexpected error occurred. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to sign out. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? displayName,
    String? photoURL,
  }) async {
    try {
      if (displayName != null) {
        await _auth.currentUser?.updateDisplayName(displayName);
      }
      if (photoURL != null) {
        await _auth.currentUser?.updatePhotoURL(photoURL);
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to update profile. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      Get.snackbar(
        'Success',
        'Password reset email sent. Please check your inbox.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to send password reset email. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Send email verification
  Future<void> sendEmailVerification({User? user}) async {
    final targetUser = user ?? _auth.currentUser;
    if (targetUser == null || targetUser.emailVerified) return;

    try {
      await targetUser.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
    } catch (e) {
      Get.snackbar(
        'Verification Error',
        'Failed to send verification email. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Update user email
  Future<bool> updateUserEmail({
    required String currentPassword,
    required String newEmail,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      Get.snackbar(
        'Email Update',
        'No user is currently signed in.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updateEmail(newEmail);
      await user.reload();

      Get.snackbar(
        'Email Updated',
        'Your email has been updated to $newEmail',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
      return false;
    } catch (_) {
      Get.snackbar(
        'Email Update',
        'Failed to update email. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  // Update user password
  Future<bool> updateUserPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      Get.snackbar(
        'Password Update',
        'No user is currently signed in.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      await user.reload();

      Get.snackbar(
        'Password Updated',
        'Your password has been updated.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
      return false;
    } catch (_) {
      Get.snackbar(
        'Password Update',
        'Failed to update password. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  // Handle Firebase Auth exceptions
  void _handleAuthException(FirebaseAuthException e) {
    String message;
    switch (e.code) {
      case 'user-not-found':
        message = 'No user found with this email address.';
        break;
      case 'wrong-password':
        message = 'Incorrect password. Please try again.';
        break;
      case 'email-already-in-use':
        message = 'An account with this email already exists.';
        break;
      case 'weak-password':
        message = 'Password is too weak. Please choose a stronger password.';
        break;
      case 'invalid-email':
        message = 'Please enter a valid email address.';
        break;
      case 'user-disabled':
        message = 'This account has been disabled.';
        break;
      case 'too-many-requests':
        message = 'Too many failed attempts. Please try again later.';
        break;
      case 'requires-recent-login':
        message =
            'Please reauthenticate (sign in again) before performing this action.';
        break;
      case 'operation-not-allowed':
        message = 'Email/password authentication is not enabled.';
        break;
      case 'configuration-not-found':
        message = 'Firebase configuration issue. Please check your setup.';
        break;
      case 'recaptcha-token-invalid':
        message = 'Security verification failed. Please try again.';
        break;
      case 'network-request-failed':
        message = 'Network error. Please check your internet connection.';
        break;
      default:
        message =
            'Authentication failed: ${e.message ?? e.code}. Please try again.';
    }

    Get.snackbar(
      'Authentication Error',
      message,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // ── TOTP MFA ──────────────────────────────────────────────────────────────

  /// Returns true if the current user has TOTP MFA enrolled.
  Future<bool> isMfaEnrolled() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final factors = await user.multiFactor.getEnrolledFactors();
    return factors.any((f) => f is TotpMultiFactorInfo);
  }

  /// Step 1 of enrollment: generate a TOTP secret and return the provisioning
  /// URI (otpauth://…) that can be shown as a QR code or copied into an app.
  Future<TotpSecret?> startTotpEnrollment() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final session = await user.multiFactor.getSession();
      return await TotpMultiFactorGenerator.generateSecret(session);
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
      return null;
    }
  }

  /// Step 2 of enrollment: verify the user's first OTP code and finalize.
  Future<bool> finalizeTotpEnrollment(TotpSecret secret, String otpCode) async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      final assertion = await TotpMultiFactorGenerator.getAssertionForEnrollment(
        secret,
        otpCode,
      );
      await user.multiFactor.enroll(assertion, displayName: 'Authenticator app');
      return true;
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
      return false;
    }
  }

  /// Unenroll TOTP MFA for the current user.
  Future<bool> unenrollTotp() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      final factors = await user.multiFactor.getEnrolledFactors();
      final factor = factors.firstWhere((f) => f is TotpMultiFactorInfo);
      await user.multiFactor.unenroll(multiFactorInfo: factor);
      return true;
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Resolve an MFA challenge during sign-in using a TOTP code.
  Future<UserCredential?> resolveMfaChallenge(
    MultiFactorResolver resolver,
    String otpCode,
  ) async {
    try {
      final hint = resolver.hints.firstWhere((h) => h is TotpMultiFactorInfo);
      final assertion = await TotpMultiFactorGenerator.getAssertionForSignIn(
        hint.uid,
        otpCode,
      );
      return await resolver.resolveSignIn(assertion);
    } on FirebaseAuthException catch (e) {
      _handleAuthException(e);
      return null;
    }
  }

  // Check if user is logged in
  bool get isLoggedIn => _auth.currentUser != null;

  // Get user email
  String? get userEmail => _auth.currentUser?.email;

  // Get user display name
  String? get userDisplayName => _auth.currentUser?.displayName;
}
