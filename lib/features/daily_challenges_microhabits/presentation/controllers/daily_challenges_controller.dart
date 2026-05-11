// lib/controllers/daily_challenges_controller.dart

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sober_synq/core/models/daily_challenge_models.dart';
import 'package:sober_synq/core/data/habit_library.dart';
import 'package:sober_synq/core/services/grok_service.dart';

class DailyChallengesController extends GetxController {
  // Services
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final GrokService _openAIService;

  // Observable variables
  final RxList<Habit> selectedHabits = <Habit>[].obs;
  final RxList<String> completedToday = <String>[].obs;
  final RxBool showModal = false.obs;
  final RxString currentBlessing = ''.obs;
  final RxBool showBlessing = false.obs;
  final Rx<OraclePrompt?> dailyOracle = Rx<OraclePrompt?>(null);
  final RxInt streak = 0.obs;
  final RxBool isLoading = false.obs;
  final RxBool isGeneratingHabits = false.obs;
  final RxBool useDynamicHabits =
      true.obs; // Toggle for dynamic vs static habits
  final RxString userMood = ''.obs;
  final RxString focusArea =
      ''.obs; // body, mind, spirit, shadow, service, or empty for balanced

  // Animation controller (will be initialized in the UI)
  late AnimationController blessingController;
  late Animation<double> blessingAnimation;

  String? get userId => _auth.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    _openAIService = Get.find<GrokService>();
    loadDailyData();
    selectRandomOracle();
  }

  /// Load daily challenges data for current user
  Future<void> loadDailyData() async {
    print('🔍 ==========================================');
    print('🔍 loadDailyData called');
    print('🔍 userId: $userId');

    if (userId == null) {
      print('❌ No user logged in');
      print('🔍 ==========================================');
      return;
    }

    isLoading.value = true;

    try {
      final today = _getTodayString();
      print('🔍 Loading data for date: $today');
      print('🔍 Firestore path: users/$userId/daily_challenges/$today');

      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_challenges')
          .doc(today)
          .get();

      print('🔍 Document exists: ${doc.exists}');

      if (doc.exists) {
        print('🔍 Document data: ${doc.data()}');
        final data = DailyData.fromJson(doc.data()!);

        // Check if it's still today
        if (data.date == today) {
          selectedHabits.value = data.habits;
          completedToday.value = data.completed;
          streak.value = data.streak;
          print('✅ Loaded existing data for today');
        } else {
          // New day - reset
          print('🔍 Date mismatch - resetting for new day');
          await resetDaily();
        }
      } else {
        // No data for today - reset
        print('🔍 No data for today - resetting');
        await resetDaily();
      }
    } catch (e) {
      print('❌ Error loading daily data: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('🔍 ==========================================');
      Get.snackbar(
        'Error',
        'Failed to load daily challenges. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
      print('🔍 ==========================================');
    }
  }

  /// Reset daily challenges (new day or first time)
  Future<void> resetDaily() async {
    List<Habit> newHabits;

    if (useDynamicHabits.value && _openAIService.isInitialized) {
      // Try to generate dynamic habits
      newHabits = await generateDynamicHabits(3);
    } else {
      // Fall back to static habits
      newHabits = getRandomHabits(3);
    }

    selectedHabits.value = newHabits;
    completedToday.clear();

    // Get streak from yesterday to increment or reset
    final yesterday = _getYesterdayString();
    final streakValue = await _getStreakFromYesterday(yesterday);

    streak.value = streakValue;

    await saveDailyData(newHabits, [], streakValue);
  }

  /// Generate dynamic habits using OpenAI
  Future<List<Habit>> generateDynamicHabits(
    int count, {
    bool showLoading = true,
  }) async {
    if (showLoading) {
      isGeneratingHabits.value = true;
    }

    try {
      // Get user context for personalization
      final userContext = await _getUserContext();

      // Get previously completed habit IDs to avoid repetition
      final previousIds = await _getRecentCompletedHabitIds();

      print('🤖 Generating $count dynamic habits...');
      print('🤖 User mood: ${userMood.value}');
      print('🤖 Focus area: ${focusArea.value}');
      print('🤖 Previous habit IDs: $previousIds');

      final dynamicHabitsData = await _openAIService.generateDynamicMicroHabits(
        count: count,
        userMood: userMood.value.isNotEmpty
            ? userMood.value
            : userContext['mood'],
        recoveryStage: userContext['recoveryStage'],
        sobrietyDays: userContext['sobrietyDays'],
        previousHabitIds: previousIds,
        focusArea: focusArea.value.isNotEmpty ? focusArea.value : null,
      );

      final habits = dynamicHabitsData
          .map((data) => Habit.fromDynamicResponse(data))
          .toList();

      print('✅ Generated ${habits.length} dynamic habits');
      return habits;
    } catch (e) {
      print('❌ Error generating dynamic habits: $e');
      // Fall back to static habits
      return getRandomHabits(count);
    } finally {
      if (showLoading) {
        isGeneratingHabits.value = false;
      }
    }
  }

  /// Get user context for personalization
  Future<Map<String, dynamic>> _getUserContext() async {
    if (userId == null) {
      return {
        'mood': 'motivated',
        'recoveryStage': 'early_recovery',
        'sobrietyDays': 0,
      };
    }

    try {
      // Try to get user profile data
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (userDoc.exists) {
        final data = userDoc.data()!;
        return {
          'mood': data['currentMood'] ?? 'motivated',
          'recoveryStage': data['recoveryStage'] ?? 'early_recovery',
          'sobrietyDays': data['sobrietyDays'] ?? 0,
        };
      }
    } catch (e) {
      print('⚠️ Could not load user context: $e');
    }

    return {
      'mood': 'motivated',
      'recoveryStage': 'early_recovery',
      'sobrietyDays': 0,
    };
  }

  /// Get recently completed habit IDs to avoid repetition
  Future<List<String>> _getRecentCompletedHabitIds() async {
    if (userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_challenges')
          .orderBy('date', descending: true)
          .limit(7) // Last week
          .get();

      final ids = <String>[];
      for (var doc in snapshot.docs) {
        final data = DailyData.fromJson(doc.data());
        ids.addAll(data.completed);
      }

      return ids.toSet().toList(); // Remove duplicates
    } catch (e) {
      print('⚠️ Could not load recent habit IDs: $e');
      return [];
    }
  }

  /// Get random habits from library (fallback)
  List<Habit> getRandomHabits(int count) {
    final allHabits = HabitLibrary.getAllHabits();
    allHabits.shuffle();
    return allHabits.take(count).toList();
  }

  /// Regenerate habits with new dynamic ones
  Future<void> regenerateHabits({int count = 3}) async {
    isGeneratingHabits.value = true;

    try {
      final newHabits = await generateDynamicHabits(count, showLoading: false);
      selectedHabits.value = newHabits;
      completedToday.clear();

      await saveDailyData(newHabits, [], streak.value);

      Get.snackbar(
        'New Habits Generated',
        'Your personalized micro-habits have been refreshed!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF7C3AED).withOpacity(0.9),
        colorText: Colors.white,
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
      );
    } catch (e) {
      print('❌ Error regenerating habits: $e');
      Get.snackbar(
        'Error',
        'Could not generate new habits. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isGeneratingHabits.value = false;
    }
  }

  /// Set user mood for personalization
  void setUserMood(String mood) {
    userMood.value = mood;
  }

  /// Set focus area for habit generation
  void setFocusArea(String area) {
    focusArea.value = area;
  }

  /// Toggle between dynamic and static habits
  void toggleDynamicHabits(bool enabled) {
    useDynamicHabits.value = enabled;
  }

  /// Select random oracle prompt for the day
  void selectRandomOracle() {
    final random = Random();
    dailyOracle.value = HabitLibrary
        .oraclePrompts[random.nextInt(HabitLibrary.oraclePrompts.length)];
  }

  /// Save daily data to Firebase
  Future<void> saveDailyData(
    List<Habit> habits,
    List<String> completed,
    int streakCount,
  ) async {
    print('🔍 ==========================================');
    print('🔍 saveDailyData called');
    print('🔍 userId: $userId');
    print('🔍 habits count: ${habits.length}');
    print('🔍 completed: $completed');
    print('🔍 streakCount: $streakCount');

    if (userId == null) {
      print('❌ userId is null - USER NOT LOGGED IN!');
      print('🔍 ==========================================');
      return;
    }

    try {
      final today = _getTodayString();
      print('🔍 today date: $today');

      final data = DailyData(
        date: today,
        habits: habits,
        completed: completed,
        streak: streakCount,
        usedDynamicHabits: habits.any((h) => h.isDynamic),
      );

      final jsonData = data.toJson();
      print('🔍 JSON data to save: $jsonData');
      print('🔍 Firestore path: users/$userId/daily_challenges/$today');
      print('🔍 About to call Firestore set()...');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_challenges')
          .doc(today)
          .set(jsonData);

      print('✅ Daily data saved successfully to Firestore!');
      print('🔍 ==========================================');
    } catch (e) {
      print('❌ Error saving daily data: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('🔍 ==========================================');
      Get.snackbar(
        'Error',
        'Failed to save your progress. Please check your connection.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    }
  }

  /// Handle habit completion
  Future<void> handleComplete(String habitId) async {
    print('🔍 ==========================================');
    print('🔍 handleComplete called for habitId: $habitId');
    print('🔍 completedToday before: $completedToday');

    if (completedToday.contains(habitId)) {
      print('⚠️ Habit already completed - skipping');
      print('🔍 ==========================================');
      return;
    }

    final newCompleted = [...completedToday, habitId];
    completedToday.value = newCompleted;

    print('🔍 completedToday after: $newCompleted');

    // Check if all habits completed
    final allComplete = selectedHabits.every(
      (h) => newCompleted.contains(h.id),
    );

    print('🔍 allComplete: $allComplete');

    final newStreak = allComplete ? streak.value + 1 : streak.value;
    streak.value = newStreak;

    print('🔍 newStreak: $newStreak');
    print('🔍 Calling saveDailyData...');

    await saveDailyData(selectedHabits, newCompleted, newStreak);

    print('🔍 saveDailyData returned, showing blessing...');
    // Show blessing animation
    _showBlessing();
    print('🔍 ==========================================');
  }

  /// Show blessing animation
  void _showBlessing() {
    final random = Random();
    final blessing =
        HabitLibrary.blessings[random.nextInt(HabitLibrary.blessings.length)];

    currentBlessing.value = blessing;
    showBlessing.value = true;

    blessingController.forward(from: 0);

    Future.delayed(const Duration(seconds: 4), () {
      showBlessing.value = false;
    });
  }

  /// Toggle habit selection in modal
  void toggleHabitSelection(Habit habit) {
    final isSelected = selectedHabits.any((h) => h.id == habit.id);

    if (isSelected) {
      selectedHabits.removeWhere((h) => h.id == habit.id);
    } else if (selectedHabits.length < 5) {
      selectedHabits.add(habit);
    } else {
      Get.snackbar(
        'Limit Reached',
        'You can only select up to 5 habits per day.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withOpacity(0.8),
        colorText: Colors.white,
      );
    }
  }

  /// Save selected habits from modal
  Future<void> saveSelectedHabits() async {
    await saveDailyData(selectedHabits, completedToday, streak.value);
    showModal.value = false;

    Get.snackbar(
      'Success',
      'Your habits have been saved!',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF4CAF50),
      colorText: Colors.white,
    );
  }

  /// Open habit selection modal
  void openHabitModal() {
    showModal.value = true;
  }

  /// Close habit selection modal
  void closeHabitModal() {
    showModal.value = false;
  }

  /// Get streak from yesterday's data
  Future<int> _getStreakFromYesterday(String yesterday) async {
    if (userId == null) return 0;

    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_challenges')
          .doc(yesterday)
          .get();

      if (doc.exists) {
        final data = DailyData.fromJson(doc.data()!);

        // Check if all habits were completed yesterday
        final allCompleted =
            data.habits.isNotEmpty &&
            data.habits.every((h) => data.completed.contains(h.id));

        return allCompleted ? data.streak : 0;
      }

      return 0;
    } catch (e) {
      print('❌ Error getting yesterday streak: $e');
      return 0;
    }
  }

  /// Get today's date as string (YYYY-MM-DD)
  String _getTodayString() {
    return DateTime.now().toString().split(' ')[0];
  }

  /// Get yesterday's date as string (YYYY-MM-DD)
  String _getYesterdayString() {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return yesterday.toString().split(' ')[0];
  }

  /// Get progress percentage
  double get progress {
    if (selectedHabits.isEmpty) return 0.0;
    return completedToday.length / selectedHabits.length;
  }

  /// Check if all habits are complete
  bool get allHabitsComplete {
    return selectedHabits.isNotEmpty &&
        completedToday.length == selectedHabits.length;
  }

  /// Get category icon
  IconData getCategoryIcon(HabitCategory category) {
    switch (category) {
      case HabitCategory.body:
        return Icons.favorite;
      case HabitCategory.mind:
        return Icons.psychology;
      case HabitCategory.spirit:
        return Icons.auto_awesome;
      case HabitCategory.shadow:
        return Icons.dark_mode;
      case HabitCategory.service:
        return Icons.people;
    }
  }

  /// Get category color
  Color getCategoryColor(HabitCategory category) {
    switch (category) {
      case HabitCategory.body:
        return const Color(0xFFEC4899); // Pink
      case HabitCategory.mind:
        return const Color(0xFF8B5CF6); // Purple
      case HabitCategory.spirit:
        return const Color(0xFF06B6D4); // Cyan
      case HabitCategory.shadow:
        return const Color(0xFF6366F1); // Indigo
      case HabitCategory.service:
        return const Color(0xFF10B981); // Green
    }
  }

  /// Get user statistics (for analytics)
  Future<Map<String, dynamic>> getUserStats() async {
    if (userId == null) return {};

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_challenges')
          .orderBy('date', descending: true)
          .limit(30)
          .get();

      int totalDays = snapshot.docs.length;
      int completeDays = 0;
      int totalHabitsCompleted = 0;
      int maxStreak = 0;
      int dynamicHabitDays = 0;

      for (var doc in snapshot.docs) {
        final data = DailyData.fromJson(doc.data());

        final allComplete =
            data.habits.isNotEmpty &&
            data.habits.every((h) => data.completed.contains(h.id));

        if (allComplete) completeDays++;

        totalHabitsCompleted += data.completed.length;

        if (data.streak > maxStreak) maxStreak = data.streak;

        if (data.usedDynamicHabits) dynamicHabitDays++;
      }

      return {
        'totalDays': totalDays,
        'completeDays': completeDays,
        'completionRate': totalDays > 0 ? (completeDays / totalDays) * 100 : 0,
        'totalHabitsCompleted': totalHabitsCompleted,
        'maxStreak': maxStreak,
        'currentStreak': streak.value,
        'dynamicHabitDays': dynamicHabitDays,
      };
    } catch (e) {
      print('❌ Error getting user stats: $e');
      return {};
    }
  }

  @override
  void onClose() {
    blessingController.dispose();
    super.onClose();
  }
}
