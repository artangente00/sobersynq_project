import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/subscription_service.dart';
import '../../../../core/controllers/main_app_controller.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

// ✅ NEW: Firebase Auth (for email/password updates + reauth)
import 'package:firebase_auth/firebase_auth.dart';

// ✅ Add this import (adjust only if your file structure differs)
import '../pages/all_features_page.dart';
import '../pages/privacy_settings_page.dart';
import '../controllers/public_profile_controller.dart';
import '../../../countdown/presentation/controllers/countdown_controller.dart';

// ✅ NEW: Import your Privacy Policy page
import '../../../auth/presentation/pages/privacy_policy_page.dart';
import '../../../../core/services/config_service.dart';

// ✅ NEW: Import your EULA page
import '../../../legal/eula_page.dart';
import '../../../subscription/models/subscription_models.dart';
import '../../../subscription/services/subscription_manager.dart';

class ProfileController extends GetxController {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final AuthController _authController = Get.find<AuthController>();
  final SubscriptionService _subscriptionService =
      Get.find<SubscriptionService>();
  final StorageService _storageService = Get.find<StorageService>();
  final ImagePicker _imagePicker = ImagePicker();
  final SubscriptionManager? _subscriptionManager =
      Get.isRegistered<SubscriptionManager>()
          ? Get.find<SubscriptionManager>()
          : null;

  // ✅ NEW: direct FirebaseAuth instance for sensitive account updates
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final RxString userName = ''.obs;
  final RxString userEmail = ''.obs;
  final RxString userDisplayName = ''.obs;
  final RxString userBio = ''.obs;
  final RxString currentCity = ''.obs;
  final RxString workplace = ''.obs;
  final RxString education = ''.obs;
  final RxString homeTown = ''.obs;
  final RxString relationshipStatus = ''.obs;

  final Rx<DateTime?> joinDate = Rx<DateTime?>(null);
  final RxBool isLoading = false.obs;

  final RxnString profilePhotoUrl = RxnString();
  final RxnString profilePhotoStoragePath = RxnString();
  final RxnString coverPhotoUrl = RxnString();
  final RxnString coverPhotoStoragePath = RxnString();

  final Rx<Uint8List?> selectedProfileImageBytes = Rx<Uint8List?>(null);
  final Rx<Uint8List?> selectedCoverImageBytes = Rx<Uint8List?>(null);
  final RxBool showWholeJourneyClock = true.obs;

  XFile? _selectedProfileImageFile;
  XFile? _selectedCoverImageFile;
  bool _hasRunPhotoSync = false;

  @override
  void onInit() {
    super.onInit();
    _loadUserProfile();
    _bindWholeJourneySetting();
  }

  void _bindWholeJourneySetting() {
    try {
      final countdown = Get.isRegistered<CountdownController>()
          ? Get.find<CountdownController>()
          : Get.put(CountdownController(), permanent: true);
      showWholeJourneyClock.value = countdown.showWholeJourney.value;
      ever<bool>(countdown.showWholeJourney, (v) {
        showWholeJourneyClock.value = v;
      });
    } catch (e) {
      print('Error binding whole journey setting: $e');
    }
  }

  Future<void> setShowWholeJourneyClock(bool value) async {
    showWholeJourneyClock.value = value;
    try {
      final countdown = Get.isRegistered<CountdownController>()
          ? Get.find<CountdownController>()
          : Get.put(CountdownController(), permanent: true);
      await countdown.setShowWholeJourney(value);
    } catch (e) {
      print('Error setting whole journey toggle: $e');
    }
  }

  void _loadUserProfile() async {
    final user = _authService.currentUser;
    if (user != null) {
      userEmail.value = user.email ?? '';
      userDisplayName.value = user.displayName ?? '';
      userName.value =
          user.displayName ?? user.email?.split('@').first ?? 'User';
      // Do NOT use user.photoURL here — Google sign-in overwrites it with
      // Google's avatar on every login, discarding the user's uploaded photo.
      // Firestore is the single source of truth; Auth photo is only a fallback
      // for brand-new users who have never uploaded anything.

      // Set join date from user creation time
      joinDate.value = user.metadata.creationTime;

      // Load additional profile data from Firestore
      try {
        final userProfile = await _firestoreService.getUserProfile(user.uid);
        if (userProfile != null) {
          // Update with Firestore data if available
          final firestoreName = (userProfile['fullName'] as String? ?? '').trim();
          if (firestoreName.isNotEmpty) {
            userName.value = firestoreName;
            userDisplayName.value = firestoreName;
          } else {
            // Firestore has no fullName — sync Auth displayName so other users
            // see the real name instead of the email prefix.
            final authName = (user.displayName ?? '').trim();
            if (authName.isNotEmpty) {
              userName.value = authName;
              userDisplayName.value = authName;
              unawaited(
                _firestoreService.updateUserProfile(user.uid, {
                  'fullName': authName,
                }),
              );
            }
          }

          // Load bio if available
          final bio = userProfile['bio'] as String?;
          if (bio != null && bio.isNotEmpty) {
            userBio.value = bio;
          }

          currentCity.value = (userProfile['currentCity'] ?? '').toString();
          workplace.value = (userProfile['workplace'] ?? '').toString();
          education.value = (userProfile['education'] ?? '').toString();
          homeTown.value = (userProfile['homeTown'] ?? '').toString();
          relationshipStatus.value = (userProfile['relationshipStatus'] ?? '')
              .toString();

          var photoUrl = (userProfile['profilePhotoUrl'] as String?) ?? '';
          final photoPath = (userProfile['profilePhotoPath'] as String?) ?? '';
          if (photoPath.isNotEmpty) {
            profilePhotoStoragePath.value = photoPath;
          }

          final authPhotoUrl = (user.photoURL ?? '').trim();

          // New user with no uploaded photo: seed from Auth provider photo
          // and persist it so other users can see it too.
          if (photoUrl.isEmpty && photoPath.isEmpty && authPhotoUrl.isNotEmpty) {
            photoUrl = authPhotoUrl;
            unawaited(
              _firestoreService.updateUserProfile(user.uid, {
                'profilePhotoUrl': authPhotoUrl,
              }),
            );
          }

          final resolvedPhotoUrl = await _resolveStorageImageUrl(
            candidateUrl: photoUrl,
            storagePath: photoPath,
          );
          if (resolvedPhotoUrl != null && resolvedPhotoUrl.isNotEmpty) {
            profilePhotoUrl.value = resolvedPhotoUrl;

            // Re-sync Firebase Auth photoURL so it matches the Firestore photo.
            // Google sign-in overwrites photoURL with the Google avatar; this
            // restores it to the user's actual uploaded photo each time they load
            // their profile, keeping all in-app sources consistent.
            if (authPhotoUrl != resolvedPhotoUrl) {
              unawaited(_authService.updateUserProfile(photoURL: resolvedPhotoUrl));
            }

            // Back-fill authorPhotoUrl on all existing posts once per session
            // so old posts reflect the current profile photo without requiring
            // the user to re-upload their photo.
            if (!_hasRunPhotoSync) {
              _hasRunPhotoSync = true;
              unawaited(_firestoreService.updateAuthorPhotoOnPosts(
                uid: user.uid,
                newPhotoUrl: resolvedPhotoUrl,
              ));
            }
          }

          final coverUrl = (userProfile['coverPhotoUrl'] as String?) ?? '';
          final coverPath = (userProfile['coverPhotoPath'] as String?) ?? '';
          if (coverPath.isNotEmpty) {
            coverPhotoStoragePath.value = coverPath;
          }
          final resolvedCoverUrl = await _resolveStorageImageUrl(
            candidateUrl: coverUrl,
            storagePath: coverPath,
          );
          if (resolvedCoverUrl != null && resolvedCoverUrl.isNotEmpty) {
            coverPhotoUrl.value = resolvedCoverUrl;
          }
        }
      } catch (e) {
        // ignore: avoid_print
        print('Error loading user profile from Firestore: $e');
      }
    }
  }

  Future<void> resetGrokConsent() async {
    try {
      final configService = Get.isRegistered<ConfigService>()
          ? Get.find<ConfigService>()
          : null;
      await configService?.resetGrokConsentDoNotShow();
      Get.offAllNamed(AppRoutes.home, arguments: {'initialIndex': 1});
    } catch (e) {
      Get.snackbar(
        'Error',
        'Could not reset consent. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<void> signOut() async {
    // Show confirmation dialog
    final shouldSignOut = await Get.dialog<bool>(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A2942),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF2D4A7C)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Sign Out',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Are you sure you want to sign out?',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          Navigator.of(Get.overlayContext!).pop(false),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.1),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTheme.bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          Navigator.of(Get.overlayContext!).pop(true),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFFF5722),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Sign Out',
                        style: AppTheme.bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );

    if (shouldSignOut != true) return;

    isLoading.value = true;

    try {
      await _authController.signOut();
      // The auth controller will handle navigation to auth page
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to sign out. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: const Color(0xFFFFFFFF),
      );
    } finally {
      isLoading.value = false;
    }
  }

  void navigateToSettings() {
    Get.snackbar(
      'Settings',
      'Settings page coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: const Color(0xFFFFFFFF),
    );
  }

  void navigateToEditProfile() {
    clearSelectedProfilePhoto();
    Get.toNamed('/edit-profile');
  }

  // ✅ UPDATED: Navigate to your PrivacyPolicyPage
  // If you already registered a route in AppRoutes/AppPages, you can switch to:
  // Get.toNamed(AppRoutes.privacyPolicy);
  void navigateToPrivacyPolicy() {
    Get.to(() => const PrivacyPolicyPage());
  }

  void navigateToEula() {
    Get.to(() => const EulaPage());
  }

  void navigateToPrivacySettings() {
    Get.to(() => const PrivacySettingsPage());
  }

  void navigateToAbout() {
    Get.snackbar(
      'About',
      'About page coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: const Color(0xFFFFFFFF),
    );
  }

  void goBack() {
    Get.back();
  }

  void openSettings() {
    Get.snackbar(
      'Settings',
      'Settings page coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: const Color(0xFFFFFFFF),
    );
  }

  // ============================================================
  // ✅ NEW: PRIVACY SETTINGS (EMAIL/PASSWORD) — fixes your error
  // ============================================================

  void showChangeEmailDialog() {
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Change Email',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'New email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text(
              'Cancel',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final newEmail = emailCtrl.text.trim();
              final password = passwordCtrl.text;

              if (newEmail.isEmpty || !newEmail.contains('@')) {
                Get.snackbar(
                  'Invalid Email',
                  'Please enter a valid email.',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }
              if (password.isEmpty) {
                Get.snackbar(
                  'Missing Password',
                  'Enter your current password.',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              await _changeEmail(newEmail: newEmail, currentPassword: password);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.buttonColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Update'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  void showChangePasswordDialog() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Change Password',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text(
              'Cancel',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final currentPass = currentCtrl.text;
              final newPass = newCtrl.text;
              final confirm = confirmCtrl.text;

              if (currentPass.isEmpty) {
                Get.snackbar(
                  'Missing Password',
                  'Enter your current password.',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }
              if (newPass.length < 6) {
                Get.snackbar(
                  'Weak Password',
                  'Password must be at least 6 characters.',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }
              if (newPass != confirm) {
                Get.snackbar(
                  'Mismatch',
                  'New password and confirmation do not match.',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              await _changePassword(
                currentPassword: currentPass,
                newPassword: newPass,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.buttonColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Update'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  Future<void> _reauthenticate(String currentPassword) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-user',
        message: 'No signed-in user.',
      );
    }

    final email = user.email;
    if (email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'no-email',
        message: 'No email on account.',
      );
    }

    final cred = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
  }

  Future<void> _changeEmail({
    required String newEmail,
    required String currentPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        Get.snackbar(
          'Error',
          'No signed-in user.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // Firebase requires recent login for email change
      await _reauthenticate(currentPassword);

      // Recommended replacement for updateEmail
      await user.verifyBeforeUpdateEmail(newEmail);

      // Close dialog
      if (Get.isDialogOpen == true) Get.back();

      Get.snackbar(
        'Verification Sent',
        'Check $newEmail and verify to finish updating your email.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Error',
        _friendlyAuthError(e),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<void> _changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        Get.snackbar(
          'Error',
          'No signed-in user.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      await _reauthenticate(currentPassword);
      await user.updatePassword(newPassword);

      if (Get.isDialogOpen == true) Get.back();

      Get.snackbar(
        'Success',
        'Password updated successfully!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Error',
        _friendlyAuthError(e),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect password. Please try again.';
      case 'requires-recent-login':
        return 'Please log in again and retry this action.';
      case 'email-already-in-use':
        return 'That email is already in use.';
      case 'invalid-email':
        return 'That email is invalid.';
      case 'weak-password':
        return 'Your new password is too weak.';
      case 'no-user':
        return 'No signed-in user.';
      case 'no-email':
        return 'Your account has no email address.';
      default:
        return e.message ?? 'Authentication error.';
    }
  }

  // ============================================================
  // EXISTING: feature menu / subscription / etc.
  // ============================================================

  void openFeatureMenu() {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: const Color(0xFF463C25).withOpacity(0.5),
            width: 1,
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              _menuItem(
                icon: Icons.edit_outlined,
                title: 'Edit Profile',
                subtitle: 'Update your details and photo',
                onTap: () {
                  Get.back();
                  navigateToEditProfile();
                },
              ),
              _menuItem(
                icon: Icons.workspace_premium_outlined,
                title: 'Unlock Premium',
                subtitle: 'Upgrade for unlimited oracle chat',
                onTap: () {
                  Get.back();
                  _openSubscriptionSheet();
                },
              ),
              _menuItem(
                icon: Icons.shopping_bag_outlined,
                title: 'Purchases & Subscription',
                subtitle: 'Manage your plan and billing',
                onTap: () {
                  Get.back();
                  _openSubscriptionSheet();
                },
              ),
              _menuItem(
                icon: Icons.apps_rounded,
                title: 'Features',
                subtitle: 'Feature grid & all tools',
                onTap: () {
                  Get.back();
                  Get.to(() => const AllFeaturesPage());
                },
              ),
              _menuItem(
                icon: Icons.support_agent,
                title: 'Support & Feedback',
                subtitle: 'Get help or share feedback',
                onTap: () {
                  Get.back();
                  _openSupportSheet();
                },
              ),
              _menuItem(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                subtitle: 'How we protect your data',
                onTap: () {
                  Get.back();
                  navigateToPrivacyPolicy();
                },
              ),
              _menuItem(
                icon: Icons.description_outlined,
                title: 'EULA',
                subtitle: 'End User License Agreement',
                onTap: () {
                  Get.back();
                  navigateToEula();
                },
              ),
              _menuItem(
                icon: Icons.logout,
                title: 'Sign Out',
                subtitle: 'Securely logout of your account',
                onTap: () {
                  Get.back();
                  signOut();
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
    );
  }

  void subscribeMonthly() {
    _subscriptionService.purchaseMonthlySubscription();
  }

  void subscribeLifetime() {
    _subscriptionService.purchaseMonthlySubscription();
  }

  void restorePurchases() {
    _subscriptionService.restorePurchases();
  }

  // Getters for subscription status
  bool get isPremium {
    if (_subscriptionManager != null) {
      final tier = _subscriptionManager!.currentSubscription.value.tier;
      if (tier == SubscriptionTier.premium || tier == SubscriptionTier.wearables) {
        return true;
      }
    }
    return _subscriptionService.isPremium;
  }

  String get subscriptionTierLabel {
    if (_subscriptionManager != null) {
      final tier = _subscriptionManager!.currentSubscription.value.tier;
      switch (tier) {
        case SubscriptionTier.premium:
          return 'Premium';
        case SubscriptionTier.wearables:
          return 'Wearables';
        case SubscriptionTier.free:
          return 'Free';
      }
    }
    return _subscriptionService.currentStatus;
  }

  String get subscriptionStatus {
    if (_subscriptionManager != null) {
      final tier = _subscriptionManager!.currentSubscription.value.tier;
      switch (tier) {
        case SubscriptionTier.premium:
          return 'Premium';
        case SubscriptionTier.wearables:
          return 'Wearables';
        case SubscriptionTier.free:
          return 'Free';
      }
    }
    return _subscriptionService.currentStatus;
  }
  String get subscriptionExpiry =>
      _subscriptionService.getFormattedExpiryDate();
  String get subscriptionExpiryDateLabel {
    final expiry = _subscriptionService.subscriptionExpiry.value;
    if (expiry == null) return 'No date';
    final y = expiry.year.toString().padLeft(4, '0');
    final m = expiry.month.toString().padLeft(2, '0');
    final d = expiry.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
  bool get isSubscriptionLoading => _subscriptionService.isLoading.value;

  void onQuickAccessTap(String feature) {
    switch (feature) {
      case 'frequency':
        Get.toNamed('/frequency');
        break;
      case 'memory':
        Get.toNamed('/memory');
        break;
      case 'emergency':
        Get.toNamed('/emergency');
        break;
      case 'steps':
        Get.toNamed('/steps-detail');
        break;
      case 'milestone_vault':
        Get.toNamed(AppRoutes.milestoneVault);
        break;
      case 'home':
        // Navigate to home tab (index 0)
        try {
          final mainController = Get.find<MainAppController>();
          mainController.changeTab(0);
        } catch (e) {
          Get.offAllNamed('/home', arguments: {'initialIndex': 0});
        }
        break;
      case 'oracle':
        // Navigate to oracle tab (index 1)
        try {
          final mainController = Get.find<MainAppController>();
          mainController.changeTab(1);
        } catch (e) {
          Get.offAllNamed('/home', arguments: {'initialIndex': 1});
        }
        break;
      case 'gratitude':
        // Navigate to gratitude tab (index 2)
        try {
          final mainController = Get.find<MainAppController>();
          mainController.changeTab(2);
        } catch (e) {
          Get.offAllNamed('/home', arguments: {'initialIndex': 2});
        }
        break;
      case 'recovery_lineage':
        Get.toNamed(AppRoutes.recoveryLineage);
        break;
      case 'all_features':
        // Always go to paywall - premium users can access all features
        // or manage/cancel their subscription
        Get.toNamed(AppRoutes.paywall);
        break;
      default:
        break;
    }
  }

  Future<void> removeAccount() async {
    // Show confirmation dialog
    final context = Get.context;
    if (context == null) return;

    final shouldRemove = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Remove Account',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Are you sure you want to remove your account? This action cannot be undone.',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5722),
              foregroundColor: AppTheme.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (shouldRemove != true) return;

    // Second confirmation dialog (AC3)
    final confirmed = await Get.dialog<bool>(
      barrierDismissible: false,
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Are you sure?',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Your account will be deactivated. You can recover it by logging in again.',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text(
              'No',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5722),
              foregroundColor: AppTheme.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;
      await _firestoreService.softDeleteUserAccount(uid);
      await _authService.signOut();
      Get.snackbar(
        'Account Removed',
        'Your account has been successfully removed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      await Future.delayed(const Duration(milliseconds: 600));
      Get.offAllNamed(AppRoutes.signIn);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to remove account. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    }
  }

  bool get hasSelectedProfilePhoto => selectedProfileImageBytes.value != null;
  bool get hasSelectedCoverPhoto => selectedCoverImageBytes.value != null;

  Future<void> pickProfilePhoto(ImageSource source) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      selectedProfileImageBytes.value = bytes;
      _selectedProfileImageFile = pickedFile;
    } catch (e) {
      Get.snackbar(
        'Photo Error',
        'Failed to pick image. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void clearSelectedProfilePhoto() {
    selectedProfileImageBytes.value = null;
    _selectedProfileImageFile = null;
  }

  Future<void> pickCoverPhoto(ImageSource source) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      selectedCoverImageBytes.value = bytes;
      _selectedCoverImageFile = pickedFile;
    } catch (e) {
      Get.snackbar(
        'Cover Photo Error',
        'Failed to pick cover photo. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void clearSelectedCoverPhoto() {
    selectedCoverImageBytes.value = null;
    _selectedCoverImageFile = null;
  }

  // Update user profile in Firestore
  Future<void> updateUserProfile({
    String? fullName,
    String? bio,
    DateTime? sobrietyStartDate,
    String? currentCityValue,
    String? workplaceValue,
    String? educationValue,
    String? homeTownValue,
    String? relationshipStatusValue,
  }) async {
    final user = _authService.currentUser;
    if (user == null) return;

    isLoading.value = true;
    final previousPhotoPath = profilePhotoStoragePath.value;
    final previousCoverPath = coverPhotoStoragePath.value;
    StorageUploadResult? uploadResult;
    StorageUploadResult? coverUploadResult;
    var profileUpdated = false;

    try {
      final updateData = <String, dynamic>{};
      if (fullName != null) updateData['fullName'] = fullName;
      if (bio != null) updateData['bio'] = bio;
      if (currentCityValue != null) {
        updateData['currentCity'] = currentCityValue;
      }
      if (workplaceValue != null) updateData['workplace'] = workplaceValue;
      if (educationValue != null) updateData['education'] = educationValue;
      if (homeTownValue != null) updateData['homeTown'] = homeTownValue;
      if (relationshipStatusValue != null) {
        updateData['relationshipStatus'] = relationshipStatusValue;
      }
      if (sobrietyStartDate != null) {
        updateData['sobrietyStartDate'] = sobrietyStartDate;
      }

      if (_selectedProfileImageFile != null) {
        final bytes =
            selectedProfileImageBytes.value ??
            await _selectedProfileImageFile!.readAsBytes();
        final contentType = _inferImageContentType(
          _selectedProfileImageFile!.name,
        );
        uploadResult = await _storageService.uploadProfilePhoto(
          uid: user.uid,
          fileName: _selectedProfileImageFile!.name,
          data: bytes,
          contentType: contentType,
        );
        updateData['profilePhotoUrl'] = uploadResult.downloadUrl;
        updateData['profilePhotoPath'] = uploadResult.storagePath;
      }

      if (_selectedCoverImageFile != null) {
        final bytes =
            selectedCoverImageBytes.value ??
            await _selectedCoverImageFile!.readAsBytes();
        final contentType = _inferImageContentType(
          _selectedCoverImageFile!.name,
        );
        coverUploadResult = await _storageService.uploadProfilePhoto(
          uid: user.uid,
          fileName: 'cover_${_selectedCoverImageFile!.name}',
          data: bytes,
          contentType: contentType,
        );
        updateData['coverPhotoUrl'] = coverUploadResult.downloadUrl;
        updateData['coverPhotoPath'] = coverUploadResult.storagePath;
      }

      if (_selectedCoverImageFile != null) {
        final bytes =
            selectedCoverImageBytes.value ??
            await _selectedCoverImageFile!.readAsBytes();
        final contentType = _inferImageContentType(
          _selectedCoverImageFile!.name,
        );
        coverUploadResult = await _storageService.uploadProfilePhoto(
          uid: user.uid,
          fileName: 'cover_${_selectedCoverImageFile!.name}',
          data: bytes,
          contentType: contentType,
        );
        updateData['coverPhotoUrl'] = coverUploadResult.downloadUrl;
        updateData['coverPhotoPath'] = coverUploadResult.storagePath;
      }

      if (updateData.isEmpty) {
        Get.snackbar(
          'No Changes',
          'Update your profile details before saving.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF9800),
          colorText: Colors.white,
        );
        return;
      }

      await _firestoreService.updateUserProfile(user.uid, updateData);
      profileUpdated = true;

      if (fullName != null) {
        userName.value = fullName;
        userDisplayName.value = fullName;
      }
      if (bio != null) userBio.value = bio;
      if (currentCityValue != null) currentCity.value = currentCityValue;
      if (workplaceValue != null) workplace.value = workplaceValue;
      if (educationValue != null) education.value = educationValue;
      if (homeTownValue != null) homeTown.value = homeTownValue;
      if (relationshipStatusValue != null) {
        relationshipStatus.value = relationshipStatusValue;
      }

      if (uploadResult != null) {
        profilePhotoUrl.value = uploadResult.downloadUrl;
        profilePhotoStoragePath.value = uploadResult.storagePath;

        // Propagate new photo to all existing posts so every viewer sees
        // the updated avatar, not the old one stored in authorPhotoUrl.
        unawaited(
          _firestoreService.updateAuthorPhotoOnPosts(
            uid: user.uid,
            newPhotoUrl: uploadResult.downloadUrl,
          ),
        );
      }
      if (coverUploadResult != null) {
        coverPhotoUrl.value = coverUploadResult.downloadUrl;
        coverPhotoStoragePath.value = coverUploadResult.storagePath;
      }

      if (fullName != null || uploadResult != null) {
        await _authService.updateUserProfile(
          displayName: fullName,
          photoURL: uploadResult?.downloadUrl,
        );
      }

      if (uploadResult != null &&
          previousPhotoPath != null &&
          previousPhotoPath.isNotEmpty &&
          previousPhotoPath != uploadResult.storagePath) {
        try {
          await _storageService.deleteFile(previousPhotoPath);
        } catch (e) {
          // ignore: avoid_print
          print('Failed to delete old profile photo: $e');
        }
      }

      if (coverUploadResult != null &&
          previousCoverPath != null &&
          previousCoverPath.isNotEmpty &&
          previousCoverPath != coverUploadResult.storagePath) {
        try {
          await _storageService.deleteFile(previousCoverPath);
        } catch (e) {
          // ignore: avoid_print
          print('Failed to delete old cover photo: $e');
        }
      }

      if (coverUploadResult != null &&
          previousCoverPath != null &&
          previousCoverPath.isNotEmpty &&
          previousCoverPath != coverUploadResult.storagePath) {
        try {
          await _storageService.deleteFile(previousCoverPath);
        } catch (e) {
          // ignore: avoid_print
          print('Failed to delete old cover photo: $e');
        }
      }

      clearSelectedProfilePhoto();
      clearSelectedCoverPhoto();

      _syncPublicProfile(
        uid: user.uid,
        fullName: fullName,
        bio: bio,
        coverUrl: coverUploadResult?.downloadUrl,
      );

      unawaited(
        _firestoreService.propagateProfileToThreads(
          user.uid,
          name: fullName,
          photoUrl: uploadResult?.downloadUrl,
        ),
      );

      Get.snackbar(
        'Success',
        'Profile updated successfully!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    } catch (e) {
      if (uploadResult != null && !profileUpdated) {
        try {
          await _storageService.deleteFile(uploadResult.storagePath);
        } catch (_) {}
      }
      if (coverUploadResult != null && !profileUpdated) {
        try {
          await _storageService.deleteFile(coverUploadResult.storagePath);
        } catch (_) {}
      }

      final message = e is FirebaseException
          ? (e.message ?? e.code)
          : 'Failed to update profile. Please try again.';

      Get.snackbar(
        'Error',
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  String _inferImageContentType(String fileName) {
    final lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.png')) return 'image/png';
    if (lowerName.endsWith('.gif')) return 'image/gif';
    if (lowerName.endsWith('.webp')) return 'image/webp';
    if (lowerName.endsWith('.bmp')) return 'image/bmp';
    if (lowerName.endsWith('.heic') || lowerName.endsWith('.heif')) {
      return 'image/jpeg'; // image_picker re-encodes HEIC to JPEG bytes
    }
    return 'image/jpeg';
  }

  Future<String?> _resolveStorageImageUrl({
    required String candidateUrl,
    required String storagePath,
  }) async {
    final trimmedUrl = candidateUrl.trim();
    if (trimmedUrl.isNotEmpty) {
      if (trimmedUrl.startsWith('http://') ||
          trimmedUrl.startsWith('https://')) {
        return trimmedUrl;
      }

      if (trimmedUrl.startsWith('gs://')) {
        try {
          return await FirebaseStorage.instance
              .refFromURL(trimmedUrl)
              .getDownloadURL();
        } catch (_) {}
      }

      final trimmedPathFromUrl = trimmedUrl.startsWith('/')
          ? trimmedUrl.substring(1)
          : trimmedUrl;
      if (!trimmedPathFromUrl.contains('://') &&
          trimmedPathFromUrl.contains('/')) {
        try {
          return await FirebaseStorage.instance
              .ref(trimmedPathFromUrl)
              .getDownloadURL();
        } catch (_) {}
      }
    }

    final trimmedStoragePath = storagePath.trim();
    if (trimmedStoragePath.isEmpty) return null;

    try {
      return await FirebaseStorage.instance
          .ref(trimmedStoragePath)
          .getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  // Format join date for display
  String getFormattedJoinDate() {
    if (joinDate.value == null) return 'Member since Dec 2024';

    final date = joinDate.value!;
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return 'Member since ${months[date.month - 1]} ${date.year}';
  }

  void _syncPublicProfile({
    required String uid,
    String? fullName,
    String? bio,
    String? coverUrl,
  }) {
    final tag = 'public_profile_$uid';
    PublicProfileController pub;
    try {
      pub = Get.isRegistered<PublicProfileController>(tag: tag)
          ? Get.find<PublicProfileController>(tag: tag)
          : Get.put(PublicProfileController(userId: uid), tag: tag);
    } catch (_) {
      return;
    }

    if (fullName != null && fullName.isNotEmpty) {
      pub.displayName.value = fullName;
    }
    if (bio != null) pub.bio.value = bio;
    if (coverUrl != null && coverUrl.isNotEmpty) {
      pub.coverPhotoUrl.value = coverUrl;
    }
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.08),
          border: Border.all(
            color: const Color(0xFF463C25).withOpacity(0.4),
            width: 1,
          ),
        ),
        child: Icon(icon, color: AppTheme.textPrimary, size: 20),
      ),
      title: Text(
        title,
        style: AppTheme.bodyMedium.copyWith(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.caption.copyWith(
          color: AppTheme.textSecondary,
          fontSize: 12,
        ),
      ),
      onTap: onTap,
    );
  }

  void _openSubscriptionSheet() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: const Color(0xFF463C25).withOpacity(0.5),
            width: 1,
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Purchases & Subscription',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Manage your premium access and billing.',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              Obx(
                () => Column(
                  children: [
                    GestureDetector(
                      onTap: isSubscriptionLoading ? null : subscribeMonthly,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: isPremium
                              ? const Color(0xFF4CAF50).withOpacity(0.2)
                              : AppTheme.buttonColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isPremium
                                ? const Color(0xFF4CAF50)
                                : Colors.white,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: isSubscriptionLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  isPremium
                                      ? 'Premium Active - $subscriptionExpiry'
                                      : 'Monthly - \$20/month',
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: isPremium
                                        ? const Color(0xFF4CAF50)
                                        : Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: isSubscriptionLoading ? null : restorePurchases,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.textSecondary.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Restore Purchases',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
    );
  }

  void _openSupportSheet() {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: const Color(0xFF463C25).withOpacity(0.5),
            width: 1,
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              _menuItem(
                icon: Icons.help_outline,
                title: 'Get Help',
                subtitle: 'Ask questions or report an issue',
                onTap: () {
                  Get.back();
                  Get.snackbar(
                    'Support',
                    'Support portal coming soon.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: const Color(0xFF8B5CF6),
                    colorText: Colors.white,
                  );
                },
              ),
              _menuItem(
                icon: Icons.feedback_outlined,
                title: 'Send Feedback',
                subtitle: 'Share thoughts to improve the app',
                onTap: () {
                  Get.back();
                  Get.snackbar(
                    'Feedback',
                    'Feedback form coming soon.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: const Color(0xFF8B5CF6),
                    colorText: Colors.white,
                  );
                },
              ),
              _menuItem(
                icon: Icons.delete_forever_outlined,
                title: 'Remove Account',
                subtitle: 'Request account deletion',
                onTap: () {
                  Get.back();
                  removeAccount();
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
    );
  }
}
