// lib/screens/daily_challenges_screen.dart

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sober_synq/core/models/daily_challenge_models.dart';
import 'package:sober_synq/core/data/habit_library.dart';
import '../controllers/daily_challenges_controller.dart';

class DailyChallengesScreen extends StatefulWidget {
  const DailyChallengesScreen({super.key});

  @override
  State<DailyChallengesScreen> createState() => _DailyChallengesScreenState();
}

class _DailyChallengesScreenState extends State<DailyChallengesScreen>
    with SingleTickerProviderStateMixin {
  List<Habit> selectedHabits = [];
  List<String> completedToday = [];
  bool showModal = false;
  String currentBlessing = '';
  bool showBlessing = false;
  OraclePrompt? dailyOracle;
  int streak = 0;
  late AnimationController _blessingController;
  late Animation<double> _blessingAnimation;

  @override
  void initState() {
    super.initState();
    _blessingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    _blessingAnimation = CurvedAnimation(
      parent: _blessingController,
      curve: Curves.easeInOut,
    );
    loadDailyData();
    selectRandomOracle();
  }

  @override
  void dispose() {
    _blessingController.dispose();
    super.dispose();
  }

  Future<void> loadDailyData() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('sobersynq_daily_habits');

    if (saved != null) {
      final data = DailyData.fromJson(jsonDecode(saved));
      final today = DateTime.now().toString().split(' ')[0];

      if (data.date != today) {
        // New day - reset
        resetDaily();
      } else {
        setState(() {
          selectedHabits = data.habits;
          completedToday = data.completed;
          streak = data.streak;
        });
      }
    } else {
      resetDaily();
    }
  }

  void resetDaily() {
    final randomHabits = getRandomHabits(3);
    setState(() {
      selectedHabits = randomHabits;
      completedToday = [];
    });
    saveDailyData(randomHabits, [], 0);
  }

  List<Habit> getRandomHabits(int count) {
    final allHabits = HabitLibrary.getAllHabits();
    allHabits.shuffle();
    return allHabits.take(count).toList();
  }

  void selectRandomOracle() {
    final random = Random();
    setState(() {
      dailyOracle = HabitLibrary
          .oraclePrompts[random.nextInt(HabitLibrary.oraclePrompts.length)];
    });
  }

  Future<void> saveDailyData(
    List<Habit> habits,
    List<String> completed,
    int streakCount,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toString().split(' ')[0];
    final data = DailyData(
      date: today,
      habits: habits,
      completed: completed,
      streak: streakCount,
    );
    await prefs.setString('sobersynq_daily_habits', jsonEncode(data.toJson()));
  }

  void handleComplete(String habitId) {
    if (completedToday.contains(habitId)) return;

    final newCompleted = [...completedToday, habitId];
    setState(() {
      completedToday = newCompleted;
    });

    // Check if all habits completed
    final allComplete = selectedHabits.every(
      (h) => newCompleted.contains(h.id),
    );
    final newStreak = allComplete ? streak + 1 : streak;

    setState(() {
      streak = newStreak;
    });
    saveDailyData(selectedHabits, newCompleted, newStreak);

    // Show blessing
    final random = Random();
    final blessing =
        HabitLibrary.blessings[random.nextInt(HabitLibrary.blessings.length)];
    setState(() {
      currentBlessing = blessing;
      showBlessing = true;
    });

    _blessingController.forward(from: 0);

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          showBlessing = false;
        });
      }
    });
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF22D3EE).withValues(alpha: 0.3),
              ),
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF312E81), // indigo-950
              Color(0xFF581C87), // purple-950
              Color(0xFF6B21A8), // violet-900
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Main content
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    if (dailyOracle != null) _buildOracleCard(),
                    const SizedBox(height: 24),
                    _buildHabitsSection(),
                    const SizedBox(height: 24),
                    if (selectedHabits.isNotEmpty) _buildProgressSummary(),
                    const SizedBox(height: 100), // Space for bottom nav
                  ],
                ),
              ),

              // Blessing overlay
              if (showBlessing) _buildBlessingOverlay(),

              // Modal
              if (showModal) _buildHabitSelectionModal(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        // Icon
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(50),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF67E8F9), // cyan-300
            size: 32,
          ),
        ),
        const SizedBox(height: 16),

        // Title
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Color(0xFFC4B5FD), // violet-300
              Color(0xFFD8B4FE), // purple-300
              Color(0xFFF9A8D4), // pink-300
            ],
          ).createShader(bounds),
          child: const Text(
            'Daily Challenges & Micro Habits',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),

        // Subtitle
        const Text(
          'Complete small, meaningful challenges and simple habits each day to build focus, resilience, and lasting positive change—step by step, day by day.',
          style: TextStyle(
            fontSize: 16,
            color: Color(0xFFE9D5FF), // purple-200
            fontWeight: FontWeight.w300,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),

        // Streak counter
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFFF59E0B).withValues(alpha: 0.2), // amber-500
                const Color(0xFFF97316).withValues(alpha: 0.2), // orange-500
              ],
            ),
            borderRadius: BorderRadius.circular(50),
            border: Border.all(
              color: const Color(
                0xFFFBBF24,
              ).withValues(alpha: 0.3), // amber-400
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder(
                duration: const Duration(seconds: 2),
                tween: Tween<double>(begin: 0.6, end: 1.0),
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: value,
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Color(0xFFFCD34D), // amber-300
                        size: 20,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              Text(
                'Sacred Streak: $streak days',
                style: const TextStyle(
                  color: Color(0xFFFDE68A), // amber-200
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOracleCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF7C3AED).withValues(alpha: 0.4), // purple-600
            const Color(
              0xFFEC4899,
            ).withValues(alpha: 0.4), // pink-500 ← FIXED: removed space
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFA78BFA).withValues(alpha: 0.3), // purple-400
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Color(0xFFC4B5FD), // violet-300
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Today\'s Oracle',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE9D5FF), // purple-200
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            dailyOracle!.text,
            style: const TextStyle(
              fontSize: 18,
              color: Colors.white,
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: dailyOracle!.responses.map((response) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  response,
                  style: const TextStyle(
                    color: Color(0xFFC4B5FD), // violet-300
                    fontSize: 14,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Continued in next part...
  // lib/screens/daily_challenges_screen.dart (PART 2 - Add to the file above)

  Widget _buildHabitsSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFA78BFA).withValues(alpha: 0.2), // purple-400
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Today\'s Micro-Habits',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFE9D5FF), // purple-200
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    showModal = true;
                  });
                },
                icon: const Icon(
                  Icons.edit,
                  color: Color(0xFF67E8F9), // cyan-300
                  size: 18,
                ),
                label: const Text(
                  'Edit',
                  style: TextStyle(
                    color: Color(0xFF67E8F9), // cyan-300
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Small steps. Sacred consistency. Daily transformation.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFC4B5FD), // violet-300
            ),
          ),
          const SizedBox(height: 24),

          if (selectedHabits.isEmpty)
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  const Icon(
                    Icons.auto_awesome,
                    size: 48,
                    color: Color(0xFFA78BFA), // purple-400
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No habits selected yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Color(0xFFE9D5FF), // purple-200
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        showModal = true;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF06B6D4), // cyan-500
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Choose Your First Habits',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            )
          else
            ...selectedHabits.map((habit) {
              final isCompleted = completedToday.contains(habit.id);
              final icon = getCategoryIcon(habit.category);
              final color = getCategoryColor(habit.category);

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isCompleted
                        ? [
                            const Color(
                              0xFF22C55E,
                            ).withValues(alpha: 0.2), // green-500
                            const Color(
                              0xFF16A34A,
                            ).withValues(alpha: 0.15), // green-600
                          ]
                        : [
                            const Color(
                              0xFF8B5CF6,
                            ).withValues(alpha: 0.15), // purple-500
                            const Color(
                              0xFFA855F7,
                            ).withValues(alpha: 0.1), // purple-500
                          ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isCompleted
                        ? const Color(0xFF4ADE80).withValues(
                            alpha: 0.3,
                          ) // green-400
                        : const Color(
                            0xFFA78BFA,
                          ).withValues(alpha: 0.3), // purple-400
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? const Color(0xFF22C55E).withValues(alpha: 0.2)
                            : color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        size: 24,
                        color: isCompleted
                            ? const Color(0xFF86EFAC) // green-300
                            : color.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Text content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.text,
                            style: TextStyle(
                              fontSize: 16,
                              color: isCompleted
                                  ? const Color(0xFFD1FAE5) // green-100
                                  : Colors.white,
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF7C3AED,
                                  ).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(
                                      0xFFA78BFA,
                                    ).withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  habit.chakra,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFC4B5FD), // violet-200
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF06B6D4,
                                  ).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF22D3EE,
                                    ).withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  habit.frequency,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF67E8F9), // cyan-200
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Complete button
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: isCompleted
                          ? null
                          : () => handleComplete(habit.id),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? const Color(0xFF22C55E).withValues(alpha: 0.3)
                              : const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isCompleted
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          size: 28,
                          color: isCompleted
                              ? const Color(0xFF86EFAC) // green-300
                              : const Color(0xFFA78BFA), // purple-300
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildProgressSummary() {
    final progress = selectedHabits.isEmpty
        ? 0.0
        : completedToday.length / selectedHabits.length;
    final allComplete =
        selectedHabits.isNotEmpty &&
        completedToday.length == selectedHabits.length;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF581C87).withValues(alpha: 0.4), // purple-900
            const Color(0xFF9F1239).withValues(alpha: 0.4), // pink-900
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFA78BFA).withValues(alpha: 0.3), // purple-400
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Today\'s Progress',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFE9D5FF), // purple-200
                ),
              ),
              Text(
                '${completedToday.length} / ${selectedHabits.length}',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress bar
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: const Color(0xFF581C87).withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF06B6D4), // cyan-500
                      Color(0xFF3B82F6), // blue-500
                    ],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),

          if (allComplete) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF4ADE80).withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF86EFAC), // green-300
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'All habits complete! You\'re building sacred consistency.',
                      style: TextStyle(
                        color: Color(0xFFBBF7D0), // green-200
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF86EFAC), // green-300
                    size: 20,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBlessingOverlay() {
    return Positioned.fill(
      child: Center(
        child: FadeTransition(
          opacity: _blessingAnimation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 0.8,
              end: 1.0,
            ).animate(_blessingAnimation),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7C3AED), // violet-500
                    Color(0xFF9333EA), // purple-600
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.5),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Text(
                '"$currentBlessing"',
                style: const TextStyle(
                  fontSize: 22,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Habit Selection Modal in next part...
  // lib/screens/daily_challenges_screen.dart (PART 3 - Add to the file above)

  Widget _buildHabitSelectionModal() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () {
          setState(() {
            showModal = false;
          });
        },
        child: Container(
          color: Colors.black.withValues(alpha: 0.8),
          child: Center(
            child: GestureDetector(
              onTap: () {}, // Prevent closing when tapping modal content
              child: Container(
                margin: const EdgeInsets.all(16),
                constraints: const BoxConstraints(
                  maxWidth: 600,
                  maxHeight: 600,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF312E81), // indigo-900
                      Color(0xFF581C87), // purple-900
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFFA78BFA).withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Choose Your Habits',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                showModal = false;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Subtitle
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        'Select 3-5 micro-habits for today. Remember: small, consistent actions create lasting transformation.',
                        style: TextStyle(
                          color: Color(0xFFE9D5FF), // purple-200
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Habit categories
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        children: HabitCategory.values.map((category) {
                          final habits = HabitLibrary.getHabitsByCategory(
                            category,
                          );
                          final icon = getCategoryIcon(category);
                          final color = getCategoryColor(category);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(icon, size: 20, color: color),
                                  const SizedBox(width: 8),
                                  Text(
                                    category.name[0].toUpperCase() +
                                        category.name.substring(1),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFE9D5FF), // purple-200
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...habits.map((habit) {
                                final isSelected = selectedHabits.any(
                                  (h) => h.id == habit.id,
                                );

                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      if (isSelected) {
                                        selectedHabits.removeWhere(
                                          (h) => h.id == habit.id,
                                        );
                                      } else if (selectedHabits.length < 5) {
                                        selectedHabits.add(habit);
                                      }
                                    });
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(
                                              0xFF7C3AED,
                                            ).withValues(alpha: 0.3)
                                          : Colors.white.withValues(
                                              alpha: 0.05,
                                            ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFA78BFA)
                                            : Colors.white.withValues(
                                                alpha: 0.1,
                                              ),
                                        width: isSelected ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          habit.text,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Text(
                                              habit.chakra,
                                              style: const TextStyle(
                                                color: Color(
                                                  0xFFC4B5FD,
                                                ), // purple-300
                                                fontSize: 12,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              habit.frequency,
                                              style: const TextStyle(
                                                color: Color(
                                                  0xFF67E8F9,
                                                ), // cyan-300
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                              const SizedBox(height: 24),
                            ],
                          );
                        }).toList(),
                      ),
                    ),

                    // Save button
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            saveDailyData(
                              selectedHabits,
                              completedToday,
                              streak,
                            );
                            setState(() {
                              showModal = false;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(
                              0xFF06B6D4,
                            ), // cyan-500
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Save Habits (${selectedHabits.length} selected)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
} // End of _DailyChallengesScreenState class
