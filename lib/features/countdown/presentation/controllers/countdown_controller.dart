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
  DateTime? _originalSobrietyDate;
  final Rxn<DateTime> originalSobrietyDateRx = Rxn<DateTime>();

  // ────────────────────────────────────────────────────────────────────────────
  // SOBRIETY TIMER VARIABLES (AC 3.2: Real-time display)
  // ────────────────────────────────────────────────────────────────────────────
  final RxInt years = 0.obs;
  final RxInt months = 0.obs;
  final RxInt days = 0.obs;
  final RxInt hours = 0.obs;
  final RxInt minutes = 0.obs;
  final RxInt seconds = 0.obs;
  final RxInt totalDays = 0.obs;
  final RxInt wholeJourneyTotalDays = 0.obs;
  final RxBool showWholeJourney = true.obs;

  // Flag to check if sobriety date has been set
  final RxBool hasSobrietyDate = false.obs;

  // Milestone tracking
  final RxInt currentWeek = 0.obs;
  final RxString milestoneMessage = 'Start Your Journey'.obs;
  final RxString milestoneDescription =
      'Set your sobriety date to begin tracking.'.obs;

  // NEW: internal milestone key so we only trigger confetti once per milestone
  final RxString lastMilestoneKey = ''.obs;

  // NEW: UI listens to this for confetti overlay (AC 3.4)
  final RxBool showMilestoneConfetti = false.obs;

  // Gate milestone snackbars until Home is fully visible.
  final RxBool allowMilestoneNotifications = false.obs;
  String? _pendingMilestoneTitle;
  String? _pendingMilestoneBody;

  // Today's affirmation
  final RxString todayAffirmation =
      'I am not defined by my past. Each sober moment is proof of my strength, resilience, and infinite capacity for transformation.'
          .obs;
  final RxString affirmationSubtitle = 'You are worthy of love and healing'.obs;

  // Shield status
  final RxBool isShieldActive = true.obs;
  final RxString shieldStatus = ''.obs;
  final RxString shieldDescription = ''.obs;

  // Current badge (mapped to your badge assets)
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

  // ────────────────────────────────────────────────────────────────────────────
  // AC 3.1: SOBRIETY DATE INPUT METHOD
  // ────────────────────────────────────────────────────────────────────────────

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
      // Always move the active sobriety clock to the new date
      final Map<String, dynamic> updates = {
        'sobrietyStartDate': Timestamp.fromDate(date),
      };

      // Only move the whole‑journey anchor if it is not set yet
      // or the new date is earlier than the existing anchor.
      if (_originalSobrietyDate == null ||
          date.isBefore(_originalSobrietyDate!)) {
        updates['originalSobrietyDate'] = Timestamp.fromDate(date);
        _originalSobrietyDate = date;
        originalSobrietyDateRx.value = date;
      }

      // Save to Firestore
      await _firestoreService.updateUserProfile(currentUser.uid, updates);

      // Update local state
      _sobrietyStartDate = date;
      hasSobrietyDate.value = true;

      // Reset milestone state so the correct milestone can fire next tick
      lastMilestoneKey.value = '';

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
  DateTime? get originalSobrietyDate => originalSobrietyDateRx.value;
  int get wholeJourneyYears => wholeJourneyTotalDays.value ~/ 365;
  int get wholeJourneyDays => wholeJourneyTotalDays.value % 365;

  /// Updates the whole-journey anchor date (originalSobrietyDate) without
  /// changing the current streak (sobrietyStartDate).
  ///
  /// Constraint: the anchor cannot be after the current sobrietyStartDate.
  Future<bool> setOriginalSobrietyDate(DateTime date) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return false;

    if (date.isAfter(DateTime.now())) {
      Get.snackbar(
        'Invalid Date',
        'Whole-journey start cannot be in the future.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return false;
    }

    if (_sobrietyStartDate != null && date.isAfter(_sobrietyStartDate!)) {
      Get.snackbar(
        'Invalid Date',
        'Whole-journey start cannot be after your current sobriety start.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return false;
    }

    try {
      await _firestoreService.updateUserProfile(currentUser.uid, {
        'originalSobrietyDate': Timestamp.fromDate(date),
      });
      _originalSobrietyDate = date;
      originalSobrietyDateRx.value = date;
      hasSobrietyDate.value = _sobrietyStartDate != null;
      _updateElapsedTime();
      return true;
    } catch (e) {
      print('Error saving original sobriety date: $e');
      Get.snackbar(
        'Error',
        'Failed to save whole-journey start. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return false;
    }
  }

  Future<void> setShowWholeJourney(bool value) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;
    showWholeJourney.value = value;
    try {
      await _firestoreService.updateUserProfile(currentUser.uid, {
        'showWholeJourney': value,
      });
    } catch (e) {
      print('Error updating showWholeJourney: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ✅ LOAD SOBRIETY DATE FROM FIRESTORE (CALLED AUTOMATICALLY ON INIT)
  // ────────────────────────────────────────────────────────────────────────────

  void _loadSobrietyStartDate() async {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      try {
        final userProfile = await _firestoreService.getUserProfile(
          currentUser.uid,
        );
        if (userProfile != null && userProfile['sobrietyStartDate'] != null) {
          _sobrietyStartDate =
              (userProfile['sobrietyStartDate'] as Timestamp).toDate();

          // Load the saved whole‑journey anchor if present
          final rawOriginal = userProfile['originalSobrietyDate'];
          if (rawOriginal is Timestamp) {
            _originalSobrietyDate = rawOriginal.toDate();
          } else if (rawOriginal is DateTime) {
            _originalSobrietyDate = rawOriginal;
          } else {
            _originalSobrietyDate = _sobrietyStartDate;
            await _firestoreService.updateUserProfile(currentUser.uid, {
              'originalSobrietyDate': Timestamp.fromDate(_sobrietyStartDate!),
            });
          }
          originalSobrietyDateRx.value = _originalSobrietyDate;

          // Safety: if the stored original somehow ends up after the
          // current sobriety start date, correct it back and persist.
          if (_originalSobrietyDate != null &&
              _sobrietyStartDate != null &&
              _originalSobrietyDate!.isAfter(_sobrietyStartDate!)) {
            _originalSobrietyDate = _sobrietyStartDate;
            await _firestoreService.updateUserProfile(currentUser.uid, {
              'originalSobrietyDate': Timestamp.fromDate(_sobrietyStartDate!),
            });
            originalSobrietyDateRx.value = _originalSobrietyDate;
          }
          final rawShowWholeJourney = userProfile['showWholeJourney'];
          showWholeJourney.value = rawShowWholeJourney is bool
              ? rawShowWholeJourney
              : true;
          hasSobrietyDate.value = true;

          // ✅ Automatically start the timer when loading existing date
          _startRealTimeUpdates();
        } else {
          // No sobriety date set yet - user needs to input it (AC 3.1)
          hasSobrietyDate.value = false;
          _originalSobrietyDate = null;
          originalSobrietyDateRx.value = null;
          wholeJourneyTotalDays.value = 0;
        }
      } catch (e) {
        print('Error loading sobriety start date: $e');
        hasSobrietyDate.value = false;
      }
    } else {
      hasSobrietyDate.value = false;
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // AC 3.2: REAL-TIME TIMER UPDATES
  // ────────────────────────────────────────────────────────────────────────────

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
    _updateWholeJourneyElapsedTime(now);

    // ────────────────────────────────────────────────────────────────────────
    // Calculate precise breakdown: years, months, days, hours, minutes, secs
    // ────────────────────────────────────────────────────────────────────────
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

    // Update milestones and badges (AC 3.3 / 3.4)
    _updateMilestones();

    update();
  }

  void _updateWholeJourneyElapsedTime(DateTime now) {
    if (_originalSobrietyDate == null) {
      wholeJourneyTotalDays.value = totalDays.value;
      return;
    }
    if (now.isBefore(_originalSobrietyDate!)) {
      wholeJourneyTotalDays.value = 0;
      return;
    }
    wholeJourneyTotalDays.value = now.difference(_originalSobrietyDate!).inDays;
  }

  // ────────────────────────────────────────────────────────────────────────────
  // AC 3.3 + AC 3.4: MILESTONES, BADGES, CONFETTI, NOTIFICATIONS
  // ────────────────────────────────────────────────────────────────────────────

  void _updateMilestones() {
    final total = totalDays.value;
    final totalWeeks = (total / 7).floor();

    // Update badge
    _updateBadge(total);

    // Update current week
    currentWeek.value = totalWeeks;

    String? milestoneKey;
    String message;
    String description;

    if (total <= 0) {
      milestoneKey = null;
      message = 'Start Your Journey';
      description =
          'Set your sobriety date to begin tracking your healing journey.';
    } else if (total < 30) {
      // Newcomer (Days 1–29)
      milestoneKey = 'day_$total';
      message = 'Day $total of Healing';
      description =
          'Every single sober day matters. You\'re doing something brave.';
    } else if (total < 365) {
      // Monthly milestones (approx.)
      final monthsClean = (total / 30).floor().clamp(1, 11);
      milestoneKey = 'month_$monthsClean';
      message = monthsClean == 1
          ? '1 Month Milestone!'
          : '$monthsClean Months Milestone!';
      description = 'Each month of sobriety strengthens your foundation.';
    } else {
      // Annual milestones (1+ years)
      final yearsClean = (total / 365).floor();
      milestoneKey = 'year_$yearsClean';
      message = yearsClean == 1
          ? '1 Year Milestone!'
          : '$yearsClean Years Milestone!';
      description = yearsClean == 1
          ? "Incredible! You\'ve been sober for over a year. You\'re an inspiration!"
          : 'Your sustained commitment is lighting the way for others.';
    }

    // Update messages for UI
    milestoneMessage.value = message;
    milestoneDescription.value = description;

    // Trigger confetti + notification only when entering a new milestone
    if (milestoneKey != null && milestoneKey != lastMilestoneKey.value) {
      lastMilestoneKey.value = milestoneKey;
      _triggerMilestoneCelebration(message, description);
    }
  }

  /// Map total days into your 5 badge tiers (can be kept as-is)
  void _updateBadge(int totalDays) {
    if (totalDays >= 365) {
      currentBadge.value = 'badge5';
    } else if (totalDays >= 180) {
      currentBadge.value = 'badge4';
    } else if (totalDays >= 90) {
      currentBadge.value = 'badge3';
    } else if (totalDays >= 30) {
      currentBadge.value = 'badge2';
    } else {
      // Newcomer range (Days 0–29)
      currentBadge.value = 'badge1';
    }
  }

  String getBadgeDescription() {
    switch (currentBadge.value) {
      case 'badge5':
        return 'Luminary Guardian – Your presence lights the path for others.';
      case 'badge4':
        return 'Phoenix Ascendant – You rise stronger from every challenge.';
      case 'badge3':
        return 'Sacred Warrior – Your commitment is rewriting your story.';
      case 'badge2':
        return 'Inner Flame – Your courage is burning steadily brighter.';
      default:
        return 'New Dawn – Every sober moment is a powerful choice.';
    }
  }

  /// AC 3.4: Turn on confetti + push notification
  void _triggerMilestoneCelebration(String title, String description) {
    // UI overlays listen to this flag
    showMilestoneConfetti.value = true;

    // Fire a notification (stubbed with snackbar; hook into FCM/local here)
    _sendMilestoneNotification(title, description);
  }

  /// Called by the UI when the confetti animation has finished
  void markConfettiShown() {
    showMilestoneConfetti.value = false;
  }

  /// TODO: integrate with your real push notification system (FCM / local)
  Future<void> _sendMilestoneNotification(String title, String body) async {
    try {
      if (!allowMilestoneNotifications.value) {
        _pendingMilestoneTitle = title;
        _pendingMilestoneBody = body;
        return;
      }

      // For now we show an in-app snackbar as a fallback
      Get.snackbar(
        title,
        body,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );

      // Later you can replace/extend this with:
      // await NotificationService.instance.showMilestoneNotification(
      //   title: title,
      //   body: body,
      // );
    } catch (e) {
      print('Error sending milestone notification: $e');
    }
  }

  void enableMilestoneNotifications() {
    if (allowMilestoneNotifications.value) return;
    allowMilestoneNotifications.value = true;

    if (_pendingMilestoneTitle != null && _pendingMilestoneBody != null) {
      final title = _pendingMilestoneTitle!;
      final body = _pendingMilestoneBody!;
      _pendingMilestoneTitle = null;
      _pendingMilestoneBody = null;
      _sendMilestoneNotification(title, body);
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // AC 3.2: FORMATTED TIME DISPLAYS
  // ────────────────────────────────────────────────────────────────────────────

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

  /// Helper for the Home badge: "127 Days Clean" / "1 Day Clean" / "Today"
  String getHomeDaysCleanDisplay() {
    if (!hasSobrietyDate.value) return 'Set Date';

    final d = totalDays.value;

    if (d <= 0) return 'Today';
    if (d == 1) return '1 Day Clean';
    return '$d Days Clean';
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

  // ────────────────────────────────────────────────────────────────────────────
  // RESET & SHARE METHODS
  // ────────────────────────────────────────────────────────────────────────────

  void resetCountdown() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Reset Clock with Compassion',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This will reset your sobriety date to right now. Your journey continues with renewed strength.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final ctx = Get.overlayContext ?? Get.context;
              if (ctx != null) {
                Navigator.of(ctx).pop(false);
              }
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              final ctx = Get.overlayContext ?? Get.context;
              if (ctx != null) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text(
              'Reset with Compassion',
              style: TextStyle(color: Color(0xFF8B5CF6)),
            ),
          ),
        ],
      ),
      barrierDismissible: false,
    ) ??
        false;

    if (confirmed == true) {
      // Reset to current moment
      final now = DateTime.now();
      final success = await setSobrietyDate(now);

      if (success) {
        Get.snackbar(
          'Journey Reset 🌟',
          'Your sobriety clock has been reset with compassion. Every moment is a new beginning.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF8B5CF6),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    }
  }

  /// Called programmatically (e.g. from wearable risk trigger) after the user
  /// has already confirmed via a separate dialog.
  Future<bool> resetToNow() async {
    return setSobrietyDate(DateTime.now());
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
