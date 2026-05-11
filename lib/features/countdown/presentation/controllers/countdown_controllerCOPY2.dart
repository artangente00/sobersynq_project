import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/firebase_auth_service.dart';

class CountdownController extends GetxController {
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();

  Timer? _timer;
  DateTime? _sobrietyStartDate;

  // ─────────────────────────────────────────────────────────────────────────────
  // SOBRIETY TIMER VARIABLES (AC 3.2: Real-time display)
  // ─────────────────────────────────────────────────────────────────────────────
  final RxInt years = 0.obs;
  final RxInt months = 0.obs;
  final RxInt days = 0.obs;
  final RxInt hours = 0.obs;
  final RxInt minutes = 0.obs;
  final RxInt seconds = 0.obs;
  final RxInt totalDays = 0.obs;

  // Flag to check if sobriety date has been set
  final RxBool hasSobrietyDate = false.obs;

  // Milestone tracking
  final RxInt currentWeek = 0.obs;
  final RxString milestoneMessage = 'Start Your Journey'.obs;
  final RxString milestoneDescription =
      'Set your sobriety date to begin tracking.'.obs;

  // Today's affirmation
  final RxString todayAffirmation =
      'I am not defined by my past. Each sober moment is proof of my strength, resilience, and infinite capacity for transformation.'
          .obs;
  final RxString affirmationSubtitle = 'You are worthy of love and healing'.obs;

  // Shield status
  final RxBool isShieldActive = true.obs;
  final RxString shieldStatus = 'Protected & Strong'.obs;
  final RxString shieldDescription = 'Energetic Shield Active'.obs;

  // Badge system
  final RxString currentBadge = 'badge1'.obs;

  @override
  void onInit() {
    super.onInit();
    _loadSobrietyStartDate();
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // AC 3.1: SOBRIETY DATE INPUT METHOD
  // ─────────────────────────────────────────────────────────────────────────────

  /// Sets the sobriety start date/time. Called from profile creation or settings.
  Future<bool> setSobrietyDate(DateTime date) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        'Error',
        'Please sign in to set your sobriety date.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return false;
    }

    // Validate date is not in the future
    if (date.isAfter(DateTime.now())) {
      Get.snackbar(
        'Invalid Date',
        'Sobriety date cannot be in the future.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return false;
    }

    try {
      // Save to Firestore
      await _firestoreService.updateUserProfile(currentUser.uid, {
        'sobrietyStartDate': Timestamp.fromDate(date),
      });

      // Update local state
      _sobrietyStartDate = date;
      hasSobrietyDate.value = true;

      // Start real-time updates
      _startRealTimeUpdates();

      Get.snackbar(
        'Journey Started! 🌟',
        'Your sobriety date has been saved.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );

      return true;
    } catch (e) {
      print('Error saving sobriety date: $e');
      Get.snackbar(
        'Error',
        'Failed to save sobriety date. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return false;
    }
  }

  /// Gets the current sobriety start date
  DateTime? get sobrietyStartDate => _sobrietyStartDate;

  // ─────────────────────────────────────────────────────────────────────────────
  // LOAD SOBRIETY DATE FROM FIRESTORE
  // ─────────────────────────────────────────────────────────────────────────────

  void _loadSobrietyStartDate() async {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      try {
        final userProfile = await _firestoreService.getUserProfile(
          currentUser.uid,
        );
        if (userProfile != null && userProfile['sobrietyStartDate'] != null) {
          _sobrietyStartDate = (userProfile['sobrietyStartDate'] as Timestamp)
              .toDate();
          hasSobrietyDate.value = true;
          _startRealTimeUpdates();
        } else {
          // No sobriety date set yet - user needs to input it (AC 3.1)
          hasSobrietyDate.value = false;
        }
      } catch (e) {
        print('Error loading sobriety start date: $e');
        hasSobrietyDate.value = false;
      }
    } else {
      hasSobrietyDate.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // AC 3.2: REAL-TIME TIMER UPDATES
  // ─────────────────────────────────────────────────────────────────────────────

  void _startRealTimeUpdates() {
    _timer?.cancel();
    _updateElapsedTime();

    // Update every second for real-time display
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateElapsedTime();
    });
  }

  void _updateElapsedTime() {
    if (_sobrietyStartDate == null) return;

    final now = DateTime.now();
    final sobriety = _sobrietyStartDate!;

    if (now.isBefore(sobriety)) return;

    // Calculate total duration for badge/milestone logic
    final duration = now.difference(sobriety);
    totalDays.value = duration.inDays;

    // ─────────────────────────────────────────────────────────────────────────
    // Calculate precise breakdown: years, months, days, hours, minutes, seconds
    // ─────────────────────────────────────────────────────────────────────────
    int yrs = now.year - sobriety.year;
    int mos = now.month - sobriety.month;
    int dys = now.day - sobriety.day;
    int hrs = now.hour - sobriety.hour;
    int mins = now.minute - sobriety.minute;
    int secs = now.second - sobriety.second;

    // Adjust for negative seconds
    if (secs < 0) {
      secs += 60;
      mins--;
    }
    // Adjust for negative minutes
    if (mins < 0) {
      mins += 60;
      hrs--;
    }
    // Adjust for negative hours
    if (hrs < 0) {
      hrs += 24;
      dys--;
    }
    // Adjust for negative days
    if (dys < 0) {
      mos--;
      // Get days in the previous month
      final prevMonth = DateTime(now.year, now.month, 0);
      dys += prevMonth.day;
    }
    // Adjust for negative months
    if (mos < 0) {
      mos += 12;
      yrs--;
    }

    // Update reactive variables
    years.value = yrs;
    months.value = mos;
    days.value = dys;
    hours.value = hrs;
    minutes.value = mins;
    seconds.value = secs;

    // Update milestones and badges
    _updateMilestones();
    update();
  }

  void _updateMilestones() {
    final total = totalDays.value;
    final totalWeeks = (total / 7).floor();

    currentWeek.value = totalWeeks;
    _updateBadge(total);
    shieldDescription.value = getBadgeDescription();

    // Update milestone messages
    if (total >= 730) {
      milestoneMessage.value = '${years.value}+ Years Milestone!';
      milestoneDescription.value =
          "Incredible! Your dedication to sobriety is truly inspiring!";
    } else if (total >= 365) {
      milestoneMessage.value = '1 Year Milestone!';
      milestoneDescription.value =
          "Incredible! You've been sober for over a year. You're an inspiration!";
    } else if (total >= 180) {
      milestoneMessage.value = '6 Months Milestone!';
      milestoneDescription.value =
          "Half a year of sobriety! Your strength and determination are remarkable.";
    } else if (total >= 90) {
      milestoneMessage.value = '3 Months Milestone!';
      milestoneDescription.value =
          "Three months of sobriety! You're building a strong foundation.";
    } else if (total >= 30) {
      milestoneMessage.value = '1 Month Milestone!';
      milestoneDescription.value =
          "One month of sobriety! Every day is a victory worth celebrating.";
    } else if (total >= 7) {
      milestoneMessage.value =
          '$totalWeeks Week${totalWeeks > 1 ? 's' : ''} Milestone!';
      milestoneDescription.value =
          "You're taking it one day at a time. Keep going!";
    } else if (total >= 1) {
      milestoneMessage.value = '$total Day${total > 1 ? 's' : ''} Strong!';
      milestoneDescription.value =
          "Every sober day is a step toward healing and growth.";
    } else {
      milestoneMessage.value = 'Day 1 Begins!';
      milestoneDescription.value = "Your journey starts now. You've got this!";
    }
  }

  void _updateBadge(int total) {
    if (total < 7) {
      currentBadge.value = 'badge1';
    } else if (total < 365) {
      currentBadge.value = 'badge2';
    } else {
      currentBadge.value = 'badge3';
    }
  }

  String getBadgePath() {
    return 'assets/images/${currentBadge.value}.png';
  }

  String getBadgeDescription() {
    final total = totalDays.value;
    if (total < 7) {
      return 'Starting Your Journey';
    } else if (total < 30) {
      return 'Building Momentum';
    } else if (total < 90) {
      return 'Growing Stronger';
    } else if (total < 365) {
      return 'Building Strength';
    } else {
      return 'Sobriety Champion';
    }
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // AC 3.2: FORMATTED TIME DISPLAYS
  // ─────────────────────────────────────────────────────────────────────────────

  /// Returns a compact time display (e.g., "1y 2mo 5d")
  String getFormattedTimeDisplay() {
    if (!hasSobrietyDate.value) return 'Set Date';

    final parts = <String>[];

    if (years.value > 0) {
      parts.add('${years.value}y');
    }
    if (months.value > 0 || years.value > 0) {
      parts.add('${months.value}mo');
    }
    if (days.value > 0 || months.value > 0 || years.value > 0) {
      parts.add('${days.value}d');
    }

    if (parts.isEmpty) {
      // Less than a day - show hours
      return '${hours.value}h ${minutes.value}m';
    }

    return parts.join(' ');
  }

  /// Returns the real-time clock display (e.g., "05:32:17")
  String getRealTimeDisplay() {
    final h = hours.value.toString().padLeft(2, '0');
    final m = minutes.value.toString().padLeft(2, '0');
    final s = seconds.value.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Returns a detailed breakdown for expanded view
  String getDetailedDisplay() {
    if (!hasSobrietyDate.value) return 'Not set';

    final buffer = StringBuffer();

    if (years.value > 0) {
      buffer.write('${years.value} ${years.value == 1 ? 'Year' : 'Years'}');
    }
    if (months.value > 0) {
      if (buffer.isNotEmpty) buffer.write(', ');
      buffer.write('${months.value} ${months.value == 1 ? 'Month' : 'Months'}');
    }
    if (days.value > 0 || (years.value == 0 && months.value == 0)) {
      if (buffer.isNotEmpty) buffer.write(', ');
      buffer.write('${days.value} ${days.value == 1 ? 'Day' : 'Days'}');
    }

    return buffer.toString();
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // RESET & SHARE METHODS
  // ─────────────────────────────────────────────────────────────────────────────

  void resetCountdown() {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Reset Countdown',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Are you sure you want to reset your sobriety countdown? This action cannot be undone.',
          style: TextStyle(color: Colors.grey[300], fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey[400], fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              performReset();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5722),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void performReset() async {
    // Reset to current date/time
    final success = await setSobrietyDate(DateTime.now());

    if (success) {
      milestoneMessage.value = 'New Journey Begins';
      milestoneDescription.value =
          'Every restart is a new beginning, not a failure.';
    }
  }

  void shareProgress() {
    final message =
        'I\'ve been sober for ${getDetailedDisplay()}! 🌟 #SoberSynq #Recovery';
    Get.snackbar(
      'Share Progress',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
    // TODO: Implement actual sharing via share_plus package
  }

  void goBack() {
    Get.back();
  }
}
