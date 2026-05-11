// lib/screens/daily_challenges_screen.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
  late AnimationController _blessingController;
  late Animation<double> _blessingAnimation;
  late DailyChallengesController controller;

  @override
  void initState() {
    super.initState();

    // Initialize the GetX controller
    controller = Get.put(DailyChallengesController());

    _blessingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    _blessingAnimation = CurvedAnimation(
      parent: _blessingController,
      curve: Curves.easeInOut,
    );

    // Set the animation controller in the GetX controller
    controller.blessingController = _blessingController;
    controller.blessingAnimation = _blessingAnimation;
  }

  @override
  void dispose() {
    _blessingController.dispose();
    super.dispose();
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
          onPressed: () {
            // Close any open overlays first
            Get.closeAllSnackbars();

            // Check if there's a page to go back to
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              // Fallback: use Get.back with overlay closing
              Get.back(closeOverlays: true);
            }
          },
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
          child: Obx(
            () => Stack(
              children: [
                // Main content
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 24),
                      if (controller.dailyOracle.value != null)
                        _buildOracleCard(),
                      const SizedBox(height: 24),
                      _buildPersonalizationControls(),
                      const SizedBox(height: 16),
                      _buildHabitsSection(),
                      const SizedBox(height: 24),
                      if (controller.selectedHabits.isNotEmpty)
                        _buildProgressSummary(),
                      const SizedBox(height: 100), // Space for bottom nav
                    ],
                  ),
                ),

                // Loading overlay for habit generation
                if (controller.isGeneratingHabits.value)
                  _buildGeneratingOverlay(),

                // Blessing overlay
                if (controller.showBlessing.value) _buildBlessingOverlay(),

                // Modal
                if (controller.showModal.value) _buildHabitSelectionModal(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGeneratingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.7),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7C3AED), Color(0xFF9333EA)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.5),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Generating Your Habits...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Personalizing based on your journey',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalizationControls() {
    return Obx(
      () => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFA78BFA).withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome,
                  color: Color(0xFF67E8F9),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Personalize Your Habits',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE9D5FF),
                    ),
                  ),
                ),
                // Regenerate button
                GestureDetector(
                  onTap: controller.isGeneratingHabits.value
                      ? null
                      : () => controller.regenerateHabits(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF06B6D4).withValues(alpha: 0.3),
                          const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF22D3EE).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh,
                          color: controller.isGeneratingHabits.value
                              ? Colors.grey
                              : const Color(0xFF67E8F9),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Refresh',
                          style: TextStyle(
                            color: controller.isGeneratingHabits.value
                                ? Colors.grey
                                : const Color(0xFF67E8F9),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Mood selector
            const Text(
              'How are you feeling today?',
              style: TextStyle(fontSize: 12, color: Color(0xFFC4B5FD)),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildMoodChip('motivated', '💪', 'Motivated'),
                  _buildMoodChip('calm', '🧘', 'Calm'),
                  _buildMoodChip('anxious', '😰', 'Anxious'),
                  _buildMoodChip('tired', '😴', 'Tired'),
                  _buildMoodChip('hopeful', '🌟', 'Hopeful'),
                  _buildMoodChip('struggling', '🌊', 'Struggling'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Focus area selector
            const Text(
              'Focus area (optional)',
              style: TextStyle(fontSize: 12, color: Color(0xFFC4B5FD)),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFocusChip('', Icons.balance, 'Balanced'),
                  _buildFocusChip('body', Icons.favorite, 'Body'),
                  _buildFocusChip('mind', Icons.psychology, 'Mind'),
                  _buildFocusChip('spirit', Icons.auto_awesome, 'Spirit'),
                  _buildFocusChip('shadow', Icons.dark_mode, 'Shadow'),
                  _buildFocusChip('service', Icons.people, 'Service'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodChip(String value, String emoji, String label) {
    final isSelected = controller.userMood.value == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => controller.setUserMood(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF7C3AED).withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFA78BFA)
                  : Colors.white.withValues(alpha: 0.1),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFFC4B5FD),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFocusChip(String value, IconData icon, String label) {
    final isSelected = controller.focusArea.value == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => controller.setFocusArea(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF06B6D4).withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF22D3EE)
                  : Colors.white.withValues(alpha: 0.1),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? const Color(0xFF67E8F9)
                    : const Color(0xFFC4B5FD),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFFC4B5FD),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Obx(
      () => Column(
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
                fontSize: 12,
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
              fontSize: 12,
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
                  'Sacred Streak: ${controller.streak.value} days',
                  style: const TextStyle(
                    color: Color(0xFFFDE68A), // amber-200
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOracleCard() {
    return Obx(() {
      final oracle = controller.dailyOracle.value;
      if (oracle == null) return const SizedBox.shrink();

      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF7C3AED).withValues(alpha: 0.4), // purple-600
              const Color(0xFFEC4899).withValues(alpha: 0.4), // pink-500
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
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE9D5FF), // purple-200
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              oracle.text,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildHabitsSection() {
    return Obx(
      () => Container(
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
              children: [
                // Left side: title + optional AI badge (wraps on small screens)
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      const Text(
                        'Today\'s Micro-Habits',
                        style: TextStyle(
                          fontSize: 18, // HomePage section header size
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE9D5FF), // purple-200
                        ),
                      ),
                      if (controller.selectedHabits.any((h) => h.isDynamic))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Color(0xFF06B6D4).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                size: 12,
                                color: Color(0xFF67E8F9),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'AI',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF67E8F9),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Right side: edit button (kept compact)
                TextButton.icon(
                  onPressed: () => controller.openHabitModal(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(
                    Icons.edit,
                    color: Color(0xFF67E8F9),
                    size: 18,
                  ),
                  label: const Text(
                    'Edit',
                    style: TextStyle(
                      color: Color(0xFF67E8F9),
                      fontSize: 14, // HomePage body size
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
            const Text(
              'Small steps. Sacred consistency. Daily transformation.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFC4B5FD), // violet-300
              ),
            ),
            const SizedBox(height: 24),

            if (controller.selectedHabits.isEmpty)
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
                        fontSize: 12,
                        color: Color(0xFFE9D5FF), // purple-200
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => controller.regenerateHabits(),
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
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Generate Personalized Habits',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              )
            else
              ...controller.selectedHabits.map((habit) {
                final isCompleted = controller.completedToday.contains(
                  habit.id,
                );
                final icon = controller.getCategoryIcon(habit.category);
                final color = controller.getCategoryColor(habit.category);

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: Icon, Text, and Complete button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Icon
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? const Color(
                                      0xFF22C55E,
                                    ).withValues(alpha: 0.2)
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
                          const SizedBox(width: 12),

                          // Text content
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  habit.text,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isCompleted
                                        ? const Color(0xFFD1FAE5) // green-100
                                        : Colors.white,
                                    decoration: isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    height: 1.4,
                                  ),
                                ),
                                if (habit.benefit != null &&
                                    habit.benefit!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    habit.benefit!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isCompleted
                                          ? const Color(
                                              0xFFBBF7D0,
                                            ).withValues(alpha: 0.7)
                                          : const Color(
                                              0xFFC4B5FD,
                                            ).withValues(alpha: 0.8),
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Complete button
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: isCompleted
                                ? null
                                : () => controller.handleComplete(habit.id),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isCompleted
                                    ? const Color(
                                        0xFF22C55E,
                                      ).withValues(alpha: 0.3)
                                    : const Color(
                                        0xFF8B5CF6,
                                      ).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isCompleted
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                size: 26,
                                color: isCompleted
                                    ? const Color(0xFF86EFAC) // green-300
                                    : const Color(0xFFA78BFA), // purple-300
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Chips row - full width below
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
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
                          if (habit.duration != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFF59E0B,
                                ).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(
                                    0xFFFBBF24,
                                  ).withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                habit.duration!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFFDE68A), // amber-200
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSummary() {
    return Obx(() {
      final progress = controller.progress;
      final allComplete = controller.allHabitsComplete;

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
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE9D5FF), // purple-200
                  ),
                ),
                Text(
                  '${controller.completedToday.length} / ${controller.selectedHabits.length}',
                  style: const TextStyle(
                    fontSize: 12,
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
                          fontSize: 12,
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
    });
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
            child: Obx(
              () => Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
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
                  '"${controller.currentBlessing.value}"',
                  style: const TextStyle(
                    fontSize: 12,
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
      ),
    );
  }

  Widget _buildHabitSelectionModal() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => controller.closeHabitModal(),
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
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => controller.closeHabitModal(),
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
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Habit categories
                    Expanded(
                      child: Obx(
                        () => ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          children: HabitCategory.values.map((category) {
                            final habits = HabitLibrary.getHabitsByCategory(
                              category,
                            );
                            final icon = controller.getCategoryIcon(category);
                            final color = controller.getCategoryColor(category);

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
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFE9D5FF), // purple-200
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ...habits.map((habit) {
                                  final isSelected = controller.selectedHabits
                                      .any((h) => h.id == habit.id);

                                  return GestureDetector(
                                    onTap: () =>
                                        controller.toggleHabitSelection(habit),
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
                                              fontSize: 12,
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
                                }),
                                const SizedBox(height: 24),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                    // Save button
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: SizedBox(
                        width: double.infinity,
                        child: Obx(
                          () => ElevatedButton(
                            onPressed: () => controller.saveSelectedHabits(),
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
                              'Save Habits (${controller.selectedHabits.length} selected)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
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
}
