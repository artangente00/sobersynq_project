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
import 'package:firebase_core/firebase_core.dart';

class ProfileController extends GetxController {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final AuthController _authController = Get.find<AuthController>();
  final SubscriptionService _subscriptionService =
      Get.find<SubscriptionService>();
  final StorageService _storageService = Get.find<StorageService>();
  final ImagePicker _imagePicker = ImagePicker();
  final RxString userName = ''.obs;
  final RxString userEmail = ''.obs;
  final RxString userDisplayName = ''.obs;
  final RxString userBio = ''.obs;
  final Rx<DateTime?> joinDate = Rx<DateTime?>(null);
  final RxBool isLoading = false.obs;
  final RxnString profilePhotoUrl = RxnString();
  final RxnString profilePhotoStoragePath = RxnString();
  final Rx<Uint8List?> selectedProfileImageBytes = Rx<Uint8List?>(null);
  XFile? _selectedProfileImageFile;

  @override
  void onInit() {
    super.onInit();
    _loadUserProfile();
  }

  void _loadUserProfile() async {
    final user = _authService.currentUser;
    if (user != null) {
      userEmail.value = user.email ?? '';
      userDisplayName.value = user.displayName ?? '';
      userName.value =
          user.displayName ?? user.email?.split('@').first ?? 'User';
      profilePhotoUrl.value = user.photoURL;

      // Set join date from user creation time
      joinDate.value = user.metadata.creationTime;

      // Load additional profile data from Firestore
      try {
        final userProfile = await _firestoreService.getUserProfile(user.uid);
        if (userProfile != null) {
          // Update with Firestore data if available
          final firestoreName = userProfile['fullName'] as String?;
          if (firestoreName != null && firestoreName.isNotEmpty) {
            userName.value = firestoreName;
            userDisplayName.value = firestoreName;
          }

          // Load bio if available
          final bio = userProfile['bio'] as String?;
          if (bio != null && bio.isNotEmpty) {
            userBio.value = bio;
          }

          final photoUrl = userProfile['profilePhotoUrl'] as String?;
          if (photoUrl != null && photoUrl.isNotEmpty) {
            profilePhotoUrl.value = photoUrl;
          }

          final photoPath = userProfile['profilePhotoPath'] as String?;
          if (photoPath != null && photoPath.isNotEmpty) {
            profilePhotoStoragePath.value = photoPath;
          }
        }
      } catch (e) {
        print('Error loading user profile from Firestore: $e');
      }
    }
  }

  Future<void> signOut() async {
    // Show confirmation dialog
    final shouldSignOut = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Sign Out',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out?',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text(
              'Cancel',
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
            child: const Text('Sign Out'),
          ),
        ],
      ),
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
    // TODO: Navigate to settings page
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

  void navigateToPrivacyPolicy() {
    // TODO: Navigate to privacy policy page
    Get.snackbar(
      'Privacy Policy',
      'Privacy policy page coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: const Color(0xFFFFFFFF),
    );
  }

  void navigateToAbout() {
    // TODO: Navigate to about page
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

  void subscribeMonthly() {
    _subscriptionService.purchaseMonthlySubscription();
  }

  void subscribeLifetime() {
    // For now, this is the same as monthly subscription
    // You can implement lifetime subscription later if needed
    _subscriptionService.purchaseMonthlySubscription();
  }

  void restorePurchases() {
    _subscriptionService.restorePurchases();
  }

  // Getters for subscription status
  bool get isPremium => _subscriptionService.isPremium;
  String get subscriptionStatus => _subscriptionService.currentStatus;
  String get subscriptionExpiry =>
      _subscriptionService.getFormattedExpiryDate();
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
          // Fallback to direct navigation
          Get.offAllNamed('/home', arguments: {'initialIndex': 0});
        }
        break;
      case 'oracle':
        // Navigate to oracle tab (index 2)
        try {
          final mainController = Get.find<MainAppController>();
          mainController.changeTab(2);
        } catch (e) {
          // Fallback to direct navigation
          Get.offAllNamed('/home', arguments: {'initialIndex': 2});
        }
        break;
      case 'gratitude':
        // Navigate to gratitude tab (index 3)
        try {
          final mainController = Get.find<MainAppController>();
          mainController.changeTab(3);
        } catch (e) {
          // Fallback to direct navigation
          Get.offAllNamed('/home', arguments: {'initialIndex': 3});
        }
        break;
      case 'recovery_lineage':
        Get.toNamed(AppRoutes.recoveryLineage);
        break;
    }
  }

  Future<void> removeAccount() async {
    // Show confirmation dialog
    final shouldRemove = await Get.dialog<bool>(
      AlertDialog(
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
            onPressed: () => Get.back(result: false),
            child: Text(
              'Cancel',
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (shouldRemove != true) return;

    Get.snackbar(
      'Account Removal',
      'Account removal feature coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: const Color(0xFFFFFFFF),
    );
  }

  bool get hasSelectedProfilePhoto => selectedProfileImageBytes.value != null;

  Future<void> pickProfilePhoto(ImageSource source) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );

      if (pickedFile == null) {
        return;
      }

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

  // Update user profile in Firestore
  Future<void> updateUserProfile({
    String? fullName,
    String? bio,
    DateTime? sobrietyStartDate,
  }) async {
    final user = _authService.currentUser;
    if (user == null) return;

    isLoading.value = true;
    final previousPhotoPath = profilePhotoStoragePath.value;
    StorageUploadResult? uploadResult;
    var profileUpdated = false;

    try {
      final updateData = <String, dynamic>{};
      if (fullName != null) updateData['fullName'] = fullName;
      if (bio != null) updateData['bio'] = bio;
      if (sobrietyStartDate != null)
        updateData['sobrietyStartDate'] = sobrietyStartDate;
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
      if (bio != null) {
        userBio.value = bio;
      }
      if (uploadResult != null) {
        profilePhotoUrl.value = uploadResult.downloadUrl;
        profilePhotoStoragePath.value = uploadResult.storagePath;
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
          print('Failed to delete old profile photo: $e');
        }
      }

      clearSelectedProfilePhoto();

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
      final message = e is FirebaseException
          ? e.message ?? e.code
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
      return 'image/heic';
    }
    return 'image/jpeg';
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
}
