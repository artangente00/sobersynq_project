// lib/features/auth/presentation/pages/onboarding_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ NEW
import 'package:firebase_auth/firebase_auth.dart'; // ✅ NEW

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_background.dart';
import '../controllers/auth_controller.dart';
//import 'package:sober_synq/features/auth/presentation/pages/sign_in_page.dart';
import 'package:sober_synq/routes/app_routes.dart';
import 'dart:async';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  Timer? _emailDebounce;
  bool _checkingEmail = false;
  bool _emailExists = false;
  String _lastCheckedEmail = '';

  bool get _emailCheckLock =>
      _checkingEmail || _pendingEmailCheck || !_emailCheckedForCurrentValue;

  bool _pendingEmailCheck = false;
  int _emailCheckNonce =
      0; // prevents old async results from enabling the button

  // ✅ ADD THESE GETTERS RIGHT HERE
  String get _normalizedEmail => _email.trim().toLowerCase();

  bool get _emailCheckedForCurrentValue =>
      _lastCheckedEmail.isNotEmpty && _lastCheckedEmail == _normalizedEmail;

  Future<bool> _checkEmailExistsOnly() async {
    final email = _normalizedEmail;
    if (email.isEmpty) return false;

    if (mounted) {
      setState(() {
        _checkingEmail = true;
        _pendingEmailCheck = true;
      });
    }

    try {
      final methods = await FirebaseAuth.instance.fetchSignInMethodsForEmail(
        email,
      );
      final exists = methods.isNotEmpty;

      if (mounted) {
        setState(() {
          _emailExists = exists;
          _checkingEmail = false;
          _pendingEmailCheck = false;
          _lastCheckedEmail = email; // ✅ ONLY set after success
        });
      }

      return exists;
    } catch (e) {
      debugPrint('⚠️ Email check failed: $e');

      if (mounted) {
        setState(() {
          _emailExists = false;
          _checkingEmail = false;
          _pendingEmailCheck = false;
          _lastCheckedEmail = ''; // ✅ do NOT mark checked if failed
        });
      }

      return false;
    }
  }

  // Future<bool> _checkEmailExistsOnly() async {
  //   final email = _email.trim().toLowerCase();
  //   if (email.isEmpty) return false;
  //
  //   setState(() {
  //     _checkingEmail = true;
  //     _lastCheckedEmail = email;
  //   });
  //
  //   try {
  //     // Check Firestore users collection
  //     final userQuery = await FirebaseFirestore.instance
  //         .collection('users')
  //         .where('email', isEqualTo: email)
  //         .limit(1)
  //         .get();
  //
  //     final existsInFirestore = userQuery.docs.isNotEmpty;
  //
  //     // Also check Auth as backup
  //     final methods = await FirebaseAuth.instance.fetchSignInMethodsForEmail(
  //       email,
  //     );
  //     final existsInAuth = methods.isNotEmpty;
  //
  //     // Email exists if found in EITHER location
  //     final exists = existsInFirestore || existsInAuth;
  //
  //     print(
  //       '🔍 Email check result: Firestore=$existsInFirestore, Auth=$existsInAuth, Final=$exists',
  //     );
  //
  //     if (mounted) {
  //       setState(() => _emailExists = exists);
  //     }
  //     return exists;
  //   } catch (e) {
  //     print('⚠️ Email check failed: $e');
  //     if (mounted) setState(() => _emailExists = false);
  //     return false;
  //   } finally {
  //     if (mounted) setState(() => _checkingEmail = false);
  //   }
  // }

  Future<bool> _checkEmailExistsAndRedirectIfNeeded() async {
    final email = _email.trim().toLowerCase();
    if (email.isEmpty) return false;

    // If we already checked this exact email and it exists, redirect immediately
    if (_lastCheckedEmail == email && _emailExists) {
      await _redirectToSignInWithMessage();
      return true;
    }

    // If a check is currently running, don't run another
    if (_checkingEmail) return false;

    final exists = await _checkEmailExistsOnly();
    if (exists) {
      await _redirectToSignInWithMessage();
      return true;
    }
    return false;
  }

  // Future<bool> _checkEmailExistsAndRedirectIfNeeded() async {
  //   final email = _email.trim().toLowerCase();
  //   if (email.isEmpty) return false;
  //
  //   // avoid re-checking same email
  //   if (_lastCheckedEmail == email && _emailExists) {
  //     await _redirectToSignInWithMessage();
  //     return true;
  //   }
  //
  //   setState(() {
  //     _checkingEmail = true;
  //     _lastCheckedEmail = email;
  //   });
  //
  //   try {
  //     // Firebase built-in way to check if email already has sign-in providers
  //     final methods = await FirebaseAuth.instance.fetchSignInMethodsForEmail(
  //       email,
  //     );
  //
  //     final exists = methods.isNotEmpty;
  //
  //     setState(() => _emailExists = exists);
  //
  //     if (exists) {
  //       await _redirectToSignInWithMessage();
  //       return true;
  //     }
  //
  //     return false;
  //   } on FirebaseAuthException catch (e) {
  //     // If Firebase considers the email invalid, treat as "not exists" and let validation handle it
  //     print('⚠️ fetchSignInMethodsForEmail failed: ${e.code} ${e.message}');
  //     return false;
  //   } finally {
  //     if (mounted) setState(() => _checkingEmail = false);
  //   }
  // }

  Future<void> _redirectToSignInWithMessage() async {
    Get.snackbar(
      'Account already exists',
      'You already have an account. Please sign in to continue.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.orange.withOpacity(0.9),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );

    // Let the snackbar appear first
    await Future.delayed(const Duration(milliseconds: 800));

    // ✅ Use your defined AppRoutes constant
    Get.offAllNamed(AppRoutes.signIn);
  }

  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 15;

  // Get AuthController
  late final AuthController _authController;

  @override
  void initState() {
    super.initState();
    _authController = Get.find<AuthController>();
  }

  @override
  void dispose() {
    _emailDebounce?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  // State variables (add phone back temporarily)
  String? _selectedAccountType;
  String _locationCity = '';
  String _locationState = '';
  final Set<String> _selectedGoals = {};
  DateTime? _sobrietyDate;
  String _phone = ''; // Keep phone as local variable

  // Create account fields - keeping as local state since AuthController integration had issues
  String _fullName = '';
  String _email = '';
  String _password = '';
  String _confirmPassword = '';
  bool _acceptTerms = false;

  // Permissions
  bool _notificationsEnabled = true;
  bool _locationEnabled = true;
  bool _biometricEnabled = true;
  bool _cameraEnabled = true;
  bool _contactsEnabled = true;

  // Check-in state
  int? _selectedMood;
  int? _selectedCraving;
  String _checkInNote = '';

  // Plan selection
  String? _selectedPlan;

  bool _isCreatingAccount = false;

  final List<String> _screenLabels = [
    'Welcome',
    'Account Type',
    'Location',
    'Goals',
    'Plan Preview',
    'Sobriety Date',
    'Create Account',
    'Permissions',
    'First Check-In',
    'Meet Celion',
    'Dating & Community',
    'Work & Emergency',
    'Healing & Content',
    'Choose Plan',
    'All Set!',
  ];

  final Map<String, Map<String, String>> _goalFeatures = {
    'stay-sober': {
      'icon': '🎯',
      'title': 'Daily Sobriety Focus',
      'desc': 'Morning intentions and evening accountability',
    },
    'early-warning': {
      'icon': '🛡️',
      'title': 'Early Warning System',
      'desc': 'Biometric monitoring with relapse prediction',
    },
    '12-step': {
      'icon': '✨',
      'title': '12-Step Alchemy Program',
      'desc': 'Guided spiritual work with Celion',
    },
    'spiritual': {
      'icon': '🙏',
      'title': 'Spiritual Practice',
      'desc': 'Gratitude, meditation, and reflection',
    },
    'dating': {
      'icon': '💝',
      'title': 'Sober Match Access',
      'desc': 'Connect with others in recovery',
    },
    'work': {
      'icon': '💼',
      'title': 'Work Exchange Program',
      'desc': 'Recovery-friendly employment opportunities',
    },
    'events': {
      'icon': '🎉',
      'title': 'Events Portal',
      'desc': 'Sober concerts, meetups, and activities',
    },
    'healing': {
      'icon': '🎵',
      'title': 'Frequency Healing',
      'desc': 'Curated soundscapes for recovery',
    },
    'court': {
      'icon': '⚖️',
      'title': 'Court Compliance Tools',
      'desc': 'Electric Court Cards and verified tracking',
    },
    'track': {
      'icon': '📊',
      'title': 'Progress Analytics',
      'desc': 'Milestone Vault and comprehensive tracking',
    },
  };

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      setState(() => _currentPage++);
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      setState(() => _currentPage--);
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToPage(int page) {
    setState(() => _currentPage = page);
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  // ✅ NEW: Handle account creation with all onboarding data
  Future<void> _handleAccountCreation() async {
    // ✅ prevent double-tap
    if (_isCreatingAccount) return;

    // ✅ validate fields
    if (!_canCreateAccount()) return;

    setState(() => _isCreatingAccount = true);

    try {
      print('🚀 Starting account creation from onboarding...');

      // Show loading dialog
      Get.dialog(
        WillPopScope(
          onWillPop: () async => false,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2332),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFF00E5FF),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Creating your account...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        barrierDismissible: false,
      );

      // ✅ Create account via controller
      await _authController.createAccountFromOnboarding(
        email: _email.trim(),
        phone: _phone.trim(),
        password: _password,
        fullName: _fullName.trim(),
        accountType: _selectedAccountType,
        location: _locationCity.isNotEmpty && _locationState.isNotEmpty
            ? '$_locationCity, $_locationState'
            : null,
        goals: _selectedGoals.toList(),
        sobrietyDate: _sobrietyDate,
        permissions: {
          'notifications': _notificationsEnabled,
          'location': _locationEnabled,
          'biometric': _biometricEnabled,
          'camera': _cameraEnabled,
          'contacts': _contactsEnabled,
        },
        initialMood: _selectedMood,
        initialCraving: _selectedCraving,
        initialNote: _checkInNote.isNotEmpty ? _checkInNote : null,
        selectedPlan: _selectedPlan,
      );

      // ✅ Record signup stats
      try {
        await _recordNewSignupStats();
      } catch (e) {
        print('⚠️ Signup stats recording failed (non-blocking): $e');
      }

      // Close loading dialog
      if (Get.isDialogOpen == true) Get.back();

      print('✅ Account creation completed successfully');
    } on FirebaseAuthException catch (e) {
      // Close loading dialog
      if (Get.isDialogOpen == true) Get.back();

      print('❌ FirebaseAuthException: ${e.code} - ${e.message}');

      // ✅ If email is already registered, redirect to sign in
      if (e.code == 'email-already-in-use') {
        print('🚫 Email already in use - redirecting to sign in');

        Get.snackbar(
          'Account already exists',
          'This email is already registered. Please sign in to continue.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.withOpacity(0.9),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );

        await Future.delayed(const Duration(milliseconds: 800));
        Get.offAllNamed(AppRoutes.signIn);
        return;
      }

      // Other Firebase auth errors
      Get.snackbar(
        'Error',
        e.message ?? 'Authentication error. Please try again.',
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      // Close loading dialog
      if (Get.isDialogOpen == true) Get.back();

      print('❌ Account creation error: $e');

      Get.snackbar(
        'Error',
        'An unexpected error occurred: $e',
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) setState(() => _isCreatingAccount = false);
    }
  }

  // ✅ NEW: Record app signup stats (global + optional per city/state)
  // ✅ NEW: Record app signup stats (global + optional per city/state)
  Future<void> _recordNewSignupStats() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final now = DateTime.now();

    // Optional: derive safe city/state key for per-location stats
    String safe(String v) => v
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    final hasLocation = _locationCity.isNotEmpty && _locationState.isNotEmpty;
    final cityStateId = hasLocation
        ? '${safe(_locationState)}_${safe(_locationCity)}'
        : null;

    // ✅ NEW: User Management collection reference
    final userManagementRef = FirebaseFirestore.instance
        .collection('user_management')
        .doc(uid);

    final signupsRef = FirebaseFirestore.instance
        .collection('app_signups')
        .doc(uid);

    final globalStatsRef = FirebaseFirestore.instance
        .collection('app_stats')
        .doc('signups');

    final cityStatsRef = cityStateId == null
        ? null
        : FirebaseFirestore.instance
              .collection('app_signup_stats_by_city')
              .doc(cityStateId);

    await FirebaseFirestore.instance.runTransaction((txn) async {
      // ✅ READS FIRST
      final existingSignup = await txn.get(signupsRef);
      final globalSnap = await txn.get(globalStatsRef);
      final citySnap = cityStatsRef == null
          ? null
          : await txn.get(cityStatsRef);

      // Prevent double-counting if this runs twice
      if (existingSignup.exists) return;

      // ✅ WRITES AFTER READS

      // ✅ NEW: 1) Create user_management record with full details
      txn.set(userManagementRef, {
        'uid': uid,
        'email': _email.trim(),
        'fullName': _fullName.trim(),
        'phone': _phone.trim(),
        'accountType': _selectedAccountType,
        'city': _locationCity.isNotEmpty ? _locationCity : null,
        'state': _locationState.isNotEmpty ? _locationState : null,
        'location': _locationCity.isNotEmpty && _locationState.isNotEmpty
            ? '$_locationCity, $_locationState'
            : null,
        'goals': _selectedGoals.toList(),
        'sobrietyDate': _sobrietyDate?.toIso8601String(),
        'permissions': {
          'notifications': _notificationsEnabled,
          'location': _locationEnabled,
          'biometric': _biometricEnabled,
          'camera': _cameraEnabled,
          'contacts': _contactsEnabled,
        },
        'selectedPlan': _selectedPlan,
        'status': 'active', // ✅ Active status
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastActiveAt': FieldValue.serverTimestamp(),
      });

      // 2) Create per-user signup record (audit trail + prevents duplicates)
      txn.set(signupsRef, {
        'uid': uid,
        'email': _email.trim(),
        'fullName': _fullName.trim(),
        'accountType': _selectedAccountType,
        'city': _locationCity.isNotEmpty ? _locationCity : null,
        'state': _locationState.isNotEmpty ? _locationState : null,
        'selectedPlan': _selectedPlan,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 3) Ensure global stats doc exists
      if (!globalSnap.exists) {
        txn.set(globalStatsRef, {
          'totalSignups': 0,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // 4) Increment global signup counter
      txn.set(globalStatsRef, {
        'totalSignups': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 5) Optional: per city/state stats
      if (cityStatsRef != null) {
        if (citySnap != null && !citySnap.exists) {
          txn.set(cityStatsRef, {
            'city': _locationCity,
            'state': _locationState,
            'totalSignups': 0,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        txn.set(cityStatsRef, {
          'totalSignups': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  children: [
                    _buildWelcomeScreen(),
                    _buildAccountTypeScreen(),
                    _buildLocationScreen(),
                    _buildGoalsScreen(),
                    _buildPlanPreviewScreen(),
                    _buildSobrietyDateScreen(),
                    _buildCreateAccountScreen(),
                    _buildPermissionsScreen(),
                    _buildFirstCheckInScreen(),
                    _buildMeetCelionScreen(),
                    _buildDatingCommunityScreen(),
                    _buildWorkEmergencyScreen(),
                    _buildHealingContentScreen(),
                    _buildChoosePlanScreen(),
                    _buildAllSetScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      color: Colors.transparent,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          Text(
            '9:41 AM',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1a1a1a),
            ),
          ),
          Text('📶 5G 🔋 100%', style: TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final progress = (_currentPage + 1) / _totalPages;
    return Container(
      height: 5,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFe8e8e8),
        borderRadius: BorderRadius.circular(3),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
            ),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }

  Widget _buildScreenHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFFCCCCCC),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildValueCard({
    required String title,
    required String description,
    bool highlight = false,
    List<String>? bulletPoints,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFF667eea).withValues(alpha: 0.08)
            : const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(16),
        border: highlight
            ? Border.all(color: const Color(0xFF667eea), width: 2)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1a1a1a),
            ),
          ),
          const SizedBox(height: 8),
          if (bulletPoints != null)
            ...bulletPoints.map(
              (point) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        color: Color(0xFF667eea),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        point,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF555555),
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Text(
              description,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF555555),
                height: 1.6,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton(String text, VoidCallback? onPressed) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: onPressed != null
            ? const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              )
            : null,
        color: onPressed == null ? const Color(0xFFCCCCCC) : null,
        borderRadius: BorderRadius.circular(14),
        boxShadow: onPressed != null
            ? [
                BoxShadow(
                  color: const Color(0xFF667eea).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton(String text, VoidCallback onPressed) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF333333),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButtonGroup({
    required String primaryText,
    VoidCallback? onPrimary,
    bool showBack = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          if (showBack && _currentPage > 0) ...[
            Expanded(child: _buildSecondaryButton('Back', _prevPage)),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: showBack && _currentPage > 0 ? 1 : 2,
            child: _buildPrimaryButton(primaryText, onPrimary),
          ),
        ],
      ),
    );
  }

  // ----------------------------
  // Screens (unchanged)
  // ----------------------------

  Widget _buildWelcomeScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Welcome to SOBERSYNQ',
            'The complete recovery ecosystem. Everything you need for lasting sobriety in one place.',
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF667eea), width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  '🔮 Celion AI Oracle',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Your 24/7 soul guidance companion. Detects warning signs, provides wisdom, and supports you through every challenge.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          _buildValueCard(
            title: '🛡️ Early Warning System',
            description:
                'Wearable integration analyzes sleep, heart rate, and stress to predict relapse risk before it happens.',
          ),
          _buildValueCard(
            title: '💝 Sober Dating & Community',
            description:
                'Connect with others in recovery through Sober Match, events portal, and Raw Recovery (18+ verified).',
          ),
          _buildValueCard(
            title: '💼 Work & Life Support',
            description:
                'Recovery-friendly jobs, volunteer opportunities, court verification cards, and emergency SOS features.',
          ),
          _buildButtonGroup(
            primaryText: 'Get started',
            onPrimary: _nextPage,
            showBack: false,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTypeScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Choose your path',
            'Select how you want to use SOBERSYNQ.',
          ),
          _buildAccountTypeCard(
            'personal',
            '🙏',
            'Personal Recovery',
            'Focus on your sobriety journey',
          ),
          _buildAccountTypeCard(
            'sponsor',
            '🤝',
            'Sponsor Account',
            'Support and track your sponsees',
          ),
          _buildAccountTypeCard(
            'court',
            '⚖️',
            'Court-Ordered Recovery',
            'Generate verified proof of compliance',
          ),
          _buildButtonGroup(
            primaryText: 'Continue',
            onPrimary: _selectedAccountType != null ? _nextPage : null,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTypeCard(
    String type,
    String emoji,
    String title,
    String subtitle,
  ) {
    final isSelected = _selectedAccountType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedAccountType = type),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                )
              : null,
          color: isSelected ? null : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF667eea)
                : const Color(0xFFe0e0e0),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF1a1a1a),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? Colors.white70 : const Color(0xFF666666),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Where are you located?',
            'Unlock local features and community connections.',
          ),
          _buildInputField('City, State', 'e.g., Palm Springs, CA', (value) {
            final parts = value.split(',');
            if (parts.length >= 2) {
              _locationCity = parts[0].trim();
              _locationState = parts[1].trim();
            }
          }),
          const SizedBox(height: 16),
          _buildValueCard(
            title: '📍 Location enables',
            description: '',
            bulletPoints: [
              'Events Portal: Sober concerts, meetups, recovery festivals',
              'Sober Match: Dating & friend connections nearby',
              'Work Exchange: Local recovery-friendly jobs',
              'Distress Override 2.0: GPS-based emergency alerts to your support circle',
              'Meeting directory: Find AA/NA/SMART meetings in your area',
            ],
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Your location is encrypted and never shared without permission.',
              style: TextStyle(fontSize: 11, color: Color(0xFF999999)),
              textAlign: TextAlign.center,
            ),
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildInputField(
    String label,
    String hint,
    Function(String) onChanged, {
    bool isPassword = false,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF444444),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          obscureText: isPassword,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(
            color: Color(0xFF1a1a1a),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF999999)),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFe0e0e0), width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFe0e0e0), width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalsScreen() {
    final goals = [
      {'id': 'stay-sober', 'emoji': '🎯', 'label': 'Stay Sober'},
      {'id': 'early-warning', 'emoji': '🛡️', 'label': 'Early Warning'},
      {'id': '12-step', 'emoji': '✨', 'label': '12-Step Work'},
      {'id': 'spiritual', 'emoji': '🙏', 'label': 'Spiritual Growth'},
      {'id': 'dating', 'emoji': '💝', 'label': 'Sober Dating'},
      {'id': 'work', 'emoji': '💼', 'label': 'Find Work'},
      {'id': 'events', 'emoji': '🎉', 'label': 'Sober Events'},
      {'id': 'healing', 'emoji': '🎵', 'label': 'Frequency Healing'},
      {'id': 'court', 'emoji': '⚖️', 'label': 'Court Compliance'},
      {'id': 'track', 'emoji': '📊', 'label': 'Track Progress'},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'What are your priorities?',
            'Select all that apply. We\'ll personalize everything.',
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.4,
            ),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              return _buildGoalCard(
                goal['id']!,
                goal['emoji']!,
                goal['label']!,
              );
            },
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Selected: ${_selectedGoals.length} (pick at least 1)',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF666666),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _buildButtonGroup(
            primaryText: 'Continue',
            onPrimary: _selectedGoals.isNotEmpty ? _nextPage : null,
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(String id, String emoji, String label) {
    final isSelected = _selectedGoals.contains(id);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedGoals.remove(id);
          } else {
            _selectedGoals.add(id);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                )
              : null,
          color: isSelected ? null : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF667eea)
                : const Color(0xFFe0e0e0),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF1a1a1a),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanPreviewScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Your personalized plan',
            'Based on your goals, here\'s what\'s ready for you.',
          ),
          if (_selectedGoals.isEmpty)
            _buildValueCard(
              title: 'Select goals to see your plan!',
              description: '',
            )
          else
            ..._selectedGoals.map((goalId) {
              final feature = _goalFeatures[goalId];
              if (feature == null) return const SizedBox.shrink();
              return _buildPlanModule(
                '${feature['icon']} ${feature['title']}',
                feature['desc']!,
              );
            }),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF667eea), width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  '🔮 Celion orchestrates everything',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Your AI Oracle coordinates all features, learns your patterns, and provides personalized guidance across your entire recovery journey.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          _buildButtonGroup(primaryText: 'Build my plan', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildPlanModule(String title, String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(14),
        border: const Border(
          left: BorderSide(color: Color(0xFF667eea), width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1a1a1a),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF666666),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSobrietyDateScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'When did you start?',
            'Track your milestones and unlock achievement badges.',
          ),
          const Text(
            'Your Sobriety Date',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _sobrietyDate ?? DateTime.now(),
                firstDate: DateTime(1950),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: Color(0xFF667eea),
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (date != null) {
                setState(() => _sobrietyDate = date);
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _sobrietyDate != null
                      ? const Color(0xFF667eea) // ✅ Highlight when selected
                      : const Color(0xFFe0e0e0),
                  width: 2,
                ),
              ),
              child: Text(
                _sobrietyDate != null
                    ? '${_sobrietyDate!.month}/${_sobrietyDate!.day}/${_sobrietyDate!.year}'
                    : 'Tap to select date',
                style: TextStyle(
                  fontSize: 14,
                  color: _sobrietyDate != null
                      ? const Color(0xFF1a1a1a)
                      : const Color(0xFF999999),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildValueCard(
            title: '🏆 Milestone Vault unlocks',
            description: '',
            bulletPoints: [
              '24 hours, 7 days, 30 days, 90 days badges',
              '1 year chip and anniversary celebrations',
              'Personal recovery timeline with photos',
              'Recovery Lineage tracking (your sponsor tree)',
              'Shareable milestones for social media',
            ],
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  // ----------------------------
  // Create Account screen (unchanged)
  // ----------------------------
  Widget _buildCreateAccountScreen() {
    return Container(
      color: const Color(0xFF0A0E1A),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),

                // Progress bar at top
                _buildProgressBar(),

                const SizedBox(height: 20),

                // Card container with dark theme
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2332).withOpacity(0.6),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      const Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Subtitle
                      Text(
                        "Let's set up your profile and start the journey.",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Gradient divider line
                      Container(
                        height: 3,
                        width: 120,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00E5FF), Color(0xFF9C27B0)],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Full Name Field Label
                      Text(
                        'Full Name',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Full Name Field
                      TextField(
                        onChanged: (v) => setState(() => _fullName = v),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Your name',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2332),
                          prefixIcon: Icon(
                            Icons.person_outline,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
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

                      const SizedBox(height: 20),

                      // Email Field Label
                      Text(
                        'Email Address',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Email Field
                      TextField(
                        onChanged: (v) {
                          final typed = v.trim().toLowerCase();
                          final looksLikeEmail =
                              typed.contains('@') && typed.contains('.');

                          _emailDebounce?.cancel();

                          setState(() {
                            _email = v;
                            _emailExists = false;
                            _lastCheckedEmail = '';
                            _pendingEmailCheck =
                                looksLikeEmail; // lock immediately if it looks like email
                          });

                          if (!looksLikeEmail) return;

                          final int nonce = ++_emailCheckNonce;

                          _emailDebounce = Timer(
                            const Duration(milliseconds: 450),
                            () async {
                              if (!mounted) return;
                              if (nonce != _emailCheckNonce) return;

                              final exists = await _checkEmailExistsOnly();

                              if (!mounted) return;
                              if (nonce != _emailCheckNonce) return;

                              if (exists) {
                                await _redirectToSignInWithMessage();
                              }
                            },
                          );
                        },

                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'name@email.com',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2332),
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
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

                      const SizedBox(height: 20),

                      // ✅ Email status indicator
                      if (_checkingEmail)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              const SizedBox(
                                height: 14,
                                width: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Checking email...',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (!_checkingEmail && _emailExists)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB020).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(
                                  0xFFFFB020,
                                ).withOpacity(0.55),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  color: Color(0xFFFFB020),
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'This email is already registered.',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Text(
                                            'Please sign in to continue.',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(
                                                0.8,
                                              ),
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          GestureDetector(
                                            onTap: () => Get.offAllNamed(
                                              AppRoutes.signIn,
                                            ),
                                            child: const Text(
                                              'Sign in',
                                              style: TextStyle(
                                                color: Color(0xFF00E5FF),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Phone Number Field Label
                      Text(
                        'Phone Number',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Phone Number Field
                      TextField(
                        onChanged: (v) => setState(() => _phone = v),
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: '(555) 555-5555',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2332),
                          prefixIcon: Icon(
                            Icons.phone_outlined,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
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
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Required for Sober Signal and Distress Override features',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Password Field Label
                      Text(
                        'Create Password',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Password Field
                      TextField(
                        onChanged: (v) => setState(() => _password = v),
                        obscureText: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: '8+ characters',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2332),
                          prefixIcon: Icon(
                            Icons.lock_outline,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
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

                      const SizedBox(height: 20),

                      // Confirm Password Field Label
                      Text(
                        'Confirm Password',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Confirm Password Field
                      TextField(
                        onChanged: (v) => setState(() => _confirmPassword = v),
                        obscureText: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: '8+ characters',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2332),
                          prefixIcon: Icon(
                            Icons.lock_outline,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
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

                      const SizedBox(height: 24),

                      // Terms and Conditions Checkbox
                      GestureDetector(
                        onTap: () =>
                            setState(() => _acceptTerms = !_acceptTerms),
                        behavior: HitTestBehavior.opaque,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFF00E5FF),
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(6),
                                color: _acceptTerms
                                    ? const Color(0xFF00E5FF)
                                    : Colors.transparent,
                              ),
                              child: _acceptTerms
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white.withOpacity(0.7),
                                    height: 1.4,
                                  ),
                                  children: const [
                                    TextSpan(
                                      text: 'By continuing, you agree to our ',
                                    ),
                                    TextSpan(
                                      text: 'Terms of Service',
                                      style: TextStyle(
                                        color: Color(0xFF00E5FF),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextSpan(text: ' and '),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: TextStyle(
                                        color: Color(0xFF00E5FF),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Privacy & Security Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A2332),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.1),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '🔒 Privacy & Security',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...[
                              'End-to-end encrypted journal & conversations',
                              'HIPAA-compliant data storage',
                              'Anonymous profiles in Sober Match (until you reveal)',
                              'Full control over data sharing',
                            ].map(
                              (point) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '• ',
                                      style: TextStyle(
                                        color: Color(0xFF00E5FF),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        point,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.white.withOpacity(0.7),
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Continue Button with gradient
                      // Continue Button with gradient

                      // ✅ Continue Button (HARD LOCKED while checking/pending email)
                      // ✅ Continue Button (HARD LOCKED while checking/pending email)
                      Builder(
                        builder: (context) {
                          final locked = _checkingEmail || _pendingEmailCheck;
                          final canContinue = !locked && _canCreateAccount();

                          return IgnorePointer(
                            ignoring: locked,
                            child: Opacity(
                              opacity: locked ? 0.55 : 1.0,
                              child: Container(
                                width: double.infinity,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: canContinue
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFF4FC3F7),
                                            Color(0xFF9C27B0),
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        )
                                      : null,
                                  color: canContinue
                                      ? null
                                      : Colors.grey.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: canContinue
                                      ? [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF4FC3F7,
                                            ).withOpacity(0.4),
                                            blurRadius: 20,
                                            offset: const Offset(0, 10),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: canContinue
                                        ? () async {
                                            _emailDebounce?.cancel();

                                            final exists =
                                                await _checkEmailExistsOnly();
                                            if (exists) {
                                              await _redirectToSignInWithMessage();
                                              return;
                                            }

                                            _nextPage();
                                          }
                                        : null,
                                    borderRadius: BorderRadius.circular(16),
                                    child: Center(
                                      child: locked
                                          ? const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                              ),
                                            )
                                          : const Text(
                                              'Continue',
                                              style: TextStyle(
                                                fontSize: 16,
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
                          );
                        },
                      ),

                      // Container(
                      //   width: double.infinity,
                      //   height: 56,
                      //   decoration: BoxDecoration(
                      //     gradient: _canCreateAccount()
                      //         ? const LinearGradient(
                      //             colors: [
                      //               Color(0xFF4FC3F7),
                      //               Color(0xFF9C27B0),
                      //             ],
                      //             begin: Alignment.centerLeft,
                      //             end: Alignment.centerRight,
                      //           )
                      //         : null,
                      //     color: _canCreateAccount()
                      //         ? null
                      //         : Colors.grey.withOpacity(0.3),
                      //     borderRadius: BorderRadius.circular(16),
                      //     boxShadow: _canCreateAccount()
                      //         ? [
                      //             BoxShadow(
                      //               color: const Color(
                      //                 0xFF4FC3F7,
                      //               ).withOpacity(0.4),
                      //               blurRadius: 20,
                      //               offset: const Offset(0, 10),
                      //             ),
                      //           ]
                      //         : null,
                      //   ),
                      //   child: Material(
                      //     color: Colors.transparent,
                      //     child: InkWell(
                      //       onTap: _canCreateAccount()
                      //           ? () async {
                      //               _emailDebounce?.cancel();
                      //
                      //               // ✅ HARD BLOCK: don't allow continue while checking/pending
                      //               if (_pendingEmailCheck || _checkingEmail)
                      //                 return;
                      //
                      //               final exists =
                      //                   await _checkEmailExistsOnly();
                      //               if (exists) {
                      //                 await _redirectToSignInWithMessage();
                      //                 return;
                      //               }
                      //
                      //               _nextPage();
                      //             }
                      //           : null,
                      //
                      //       borderRadius: BorderRadius.circular(16),
                      //       child: _checkingEmail
                      //           ? const SizedBox(
                      //               height: 20,
                      //               width: 20,
                      //               child: CircularProgressIndicator(
                      //                 strokeWidth: 2,
                      //                 valueColor: AlwaysStoppedAnimation<Color>(
                      //                   Colors.white,
                      //                 ),
                      //               ),
                      //             )
                      //           : const Center(
                      //               child: Text(
                      //                 'Continue',
                      //                 style: TextStyle(
                      //                   fontSize: 16,
                      //                   fontWeight: FontWeight.bold,
                      //                   color: Colors.white,
                      //                   letterSpacing: 0.5,
                      //                 ),
                      //               ),
                      //             ),
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Back button
                Center(
                  child: TextButton(
                    onPressed: _prevPage,
                    child: Text(
                      'Back',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _canCreateAccount() {
    if (_pendingEmailCheck || _checkingEmail) return false;
    if (!_emailCheckedForCurrentValue) return false;

    return !_emailExists &&
        _fullName.isNotEmpty &&
        _email.isNotEmpty &&
        _phone.isNotEmpty &&
        _password.isNotEmpty &&
        _confirmPassword.isNotEmpty &&
        _password == _confirmPassword &&
        _password.length >= 8 &&
        _acceptTerms;
  }

  Widget _buildPermissionsScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Enable core features',
            'These make SOBERSYNQ work at its best. All optional.',
          ),
          _buildPermissionCard(
            '🔔 Notifications',
            'Check-in reminders, Celion insights, event alerts, milestone celebrations, and emergency support notifications.',
            _notificationsEnabled,
            (v) => setState(() => _notificationsEnabled = v),
          ),
          _buildPermissionCard(
            '📍 Location Services',
            'Powers events portal, Work Exchange local jobs, and Distress Override GPS alerts. Required for Sober Match when available.',
            _locationEnabled,
            (v) => setState(() => _locationEnabled = v),
          ),
          _buildPermissionCard(
            '💓 Biometric Tracking',
            'Early Warning System: Connect Apple Health/Google Fit for sleep, heart rate, and HRV monitoring. Celion predicts relapse risk.',
            _biometricEnabled,
            (v) => setState(() => _biometricEnabled = v),
          ),
          _buildPermissionCard(
            '📸 Camera & Photos',
            'Daily gratitude uploads, milestone photos for Vault, and QR code scanning.',
            _cameraEnabled,
            (v) => setState(() => _cameraEnabled = v),
          ),
          _buildPermissionCard(
            '📞 Contacts',
            'Build your support circle, invite sponsors to Recovery Lineage, and enable emergency contact alerts for Distress Override.',
            _contactsEnabled,
            (v) => setState(() => _contactsEnabled = v),
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildPermissionCard(
    String title,
    String description,
    bool value,
    Function(bool) onChanged,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFe8e8e8), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1a1a1a),
                ),
              ),
              GestureDetector(
                onTap: () => onChanged(!value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 50,
                  height: 28,
                  decoration: BoxDecoration(
                    color: value
                        ? const Color(0xFF667eea)
                        : const Color(0xFFDDDDDD),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: value
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF666666),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstCheckInScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'How are you feeling?',
            'Your first check-in establishes your baseline.',
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildEmojiButton(1, '😢', 'Struggling'),
              _buildEmojiButton(2, '😟', 'Tough'),
              _buildEmojiButton(3, '😐', 'Okay'),
              _buildEmojiButton(4, '🙂', 'Good'),
              _buildEmojiButton(5, '😊', 'Strong'),
            ],
          ),
          const SizedBox(height: 20),

          if (_selectedMood != null) ...[
            const Text(
              'Any cravings?',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1a1a1a),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildCravingButton(0, '😌', 'None'),
                _buildCravingButton(1, '😐', 'Mild'),
                _buildCravingButton(2, '😬', 'Moderate'),
                _buildCravingButton(3, '😰', 'Strong'),
                _buildCravingButton(4, '🆘', 'Urgent'),
              ],
            ),
            const SizedBox(height: 16),
          ],

          if (_selectedCraving != null) ...[
            const Text(
              'Add a note? (optional)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1a1a1a),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              maxLines: 3,
              onChanged: (v) => _checkInNote = v,
              style: const TextStyle(color: Color(0xFF1a1a1a), fontSize: 14),
              decoration: InputDecoration(
                hintText: 'What\'s on your mind? Celion will remember.',
                hintStyle: const TextStyle(
                  color: Color(0xFF999999),
                  fontSize: 14,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFe0e0e0),
                    width: 2,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFe0e0e0),
                    width: 2,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF667eea),
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          if ((_selectedMood != null && _selectedMood! <= 2) ||
              (_selectedCraving != null && _selectedCraving! >= 3))
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFff453a).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFff453a), width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🚨 Activate Sober Signal?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFff453a),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your craving level indicates you might need immediate support.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF555555)),
                  ),
                  const SizedBox(height: 8),
                  ...[
                    'Sober Signal: Alert your support circle now',
                    'Distress Override: Send GPS location to emergency contacts',
                    'SAMHSA Helpline: 1-800-662-4357',
                    'Celion Emergency: Immediate AI intervention',
                  ].map(
                    (point) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '• ',
                            style: TextStyle(
                              color: Color(0xFFff453a),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              point,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF555555),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          _buildButtonGroup(
            primaryText: 'Complete check-in',
            onPrimary: _selectedMood != null && _selectedCraving != null
                ? _nextPage
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildEmojiButton(int value, String emoji, String label) {
    final isSelected = _selectedMood == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedMood = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  )
                : null,
            color: isSelected ? null : const Color(0xFFF8F8F8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF667eea)
                  : const Color(0xFFe0e0e0),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF1a1a1a),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCravingButton(int value, String emoji, String label) {
    final isSelected = _selectedCraving == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedCraving = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  )
                : null,
            color: isSelected ? null : const Color(0xFFF8F8F8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF667eea)
                  : const Color(0xFFe0e0e0),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF1a1a1a),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeetCelionScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Meet Celion',
            'Your AI Oracle companion for recovery.',
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: const [
                Text('🔮', style: TextStyle(fontSize: 60)),
                SizedBox(height: 16),
                Text(
                  'Celion',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Your 24/7 AI Oracle',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),
          _buildValueCard(
            title: '💬 Always Available',
            description: 'Chat anytime, day or night. Celion never sleeps.',
          ),
          _buildValueCard(
            title: '🧠 Learns Your Patterns',
            description: 'Understands your triggers and helps prevent relapse.',
          ),
          _buildValueCard(
            title: '🎯 Personalized Guidance',
            description: 'Tailored advice based on your unique journey.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildDatingCommunityScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Connect & Thrive',
            'Build meaningful connections in recovery.',
          ),
          _buildValueCard(
            title: '💝 Sober Match',
            description:
                'Dating and friendships with verified sober individuals.',
          ),
          _buildValueCard(
            title: '🎉 Events Portal',
            description:
                'Sober concerts, meetups, and recovery festivals near you.',
          ),
          _buildValueCard(
            title: '🔞 Raw Recovery',
            description:
                '18+ verified community for honest, authentic sharing.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildWorkEmergencyScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Work & Safety',
            'Recovery-friendly opportunities and emergency support.',
          ),
          _buildValueCard(
            title: '💼 Work Exchange',
            description: 'Recovery-friendly jobs and volunteer opportunities.',
          ),
          _buildValueCard(
            title: '⚖️ Court Compliance',
            description: 'Electric Court Cards with verified tracking.',
          ),
          _buildValueCard(
            title: '🆘 Distress Override',
            description: 'Emergency GPS alerts to your support circle.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildHealingContentScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Healing & Growth',
            'Tools for spiritual and emotional recovery.',
          ),
          _buildValueCard(
            title: '🎵 Frequency Healing',
            description: 'Curated soundscapes designed for recovery.',
          ),
          _buildValueCard(
            title: '✨ 12-Step Alchemy',
            description: 'Guided spiritual work with Celion.',
          ),
          _buildValueCard(
            title: '📖 Recovery Content',
            description: 'Articles, videos, and resources for growth.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildChoosePlanScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Choose Your Plan',
            'Start your journey with the right support level.',
          ),
          _buildPlanCard('Free', 'Essential Features', '\$0', 'forever', false),
          _buildPlanCard(
            'Premium',
            'Full Access',
            '\$29.99',
            'per month',
            true,
          ),
          _buildPlanCard(
            'Lifetime',
            'One-Time Payment',
            '\$299',
            'Lifetime',
            false,
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  Widget _buildPlanCard(
    String title,
    String subtitle,
    String price,
    String period,
    bool isRecommended,
  ) {
    return GestureDetector(
      onTap: () => setState(() => _selectedPlan = title),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: _selectedPlan == title
              ? const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                )
              : null,
          color: _selectedPlan == title ? null : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _selectedPlan == title
                ? const Color(0xFF667eea)
                : const Color(0xFFe0e0e0),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isRecommended)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '⭐ RECOMMENDED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _selectedPlan == title
                        ? Colors.white
                        : const Color(0xFF667eea),
                  ),
                ),
              ),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _selectedPlan == title
                    ? Colors.white
                    : const Color(0xFF1a1a1a),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: _selectedPlan == title
                    ? Colors.white70
                    : const Color(0xFF666666),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: _selectedPlan == title
                        ? Colors.white
                        : const Color(0xFF667eea),
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    period,
                    style: TextStyle(
                      fontSize: 14,
                      color: _selectedPlan == title
                          ? Colors.white70
                          : const Color(0xFF666666),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllSetScreen() {
    return Container(
      color: Colors.transparent,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildProgressBar(),
            const SizedBox(height: 40),
            // Success icon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Center(
                child: Text('✨', style: TextStyle(fontSize: 60)),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'You\'re all set!',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Welcome to your recovery journey. Celion is ready to support you every step of the way.',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFFCCCCCC),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            // Features summary
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'Your Recovery Toolkit',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureRow('🔮', 'Celion AI Oracle'),
                  _buildFeatureRow('🛡️', 'Early Warning System'),
                  _buildFeatureRow('💝', 'Sober Community'),
                  _buildFeatureRow('📊', 'Progress Tracking'),
                  _buildFeatureRow('🎯', 'Daily Check-ins'),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Stats preview
            Row(
              children: [
                _buildStatCard('Day 1', 'Your Journey'),
                const SizedBox(width: 12),
                _buildStatCard('24/7', 'Support'),
                const SizedBox(width: 12),
                _buildStatCard('∞', 'Possibilities'),
              ],
            ),
            const SizedBox(height: 32),
            // ✅ FIXED: Start button with proper navigation
            Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withValues(alpha: 0.5),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isCreatingAccount ? null : _handleAccountCreation,
                  // ✅ NEW - create account here
                  borderRadius: BorderRadius.circular(14),
                  child: Center(
                    child: _isCreatingAccount
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Start my journey',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'You can update your preferences anytime in Settings',
              style: TextStyle(fontSize: 12, color: Color(0xFF999999)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF667eea),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF666666),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
