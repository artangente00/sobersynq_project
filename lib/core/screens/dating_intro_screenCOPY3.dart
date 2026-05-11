// lib/screens/dating_intro_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import 'dating_waitlist_flow.dart';
import '../../features/match/presentation/pages/sober_match_page.dart';

class DatingIntroScreen extends StatefulWidget {
  const DatingIntroScreen({super.key});

  @override
  State<DatingIntroScreen> createState() => _DatingIntroScreenState();
}

class _DatingIntroScreenState extends State<DatingIntroScreen> {
  bool _isChecking = false;

  /// Check if user's city has reached 500 waitlist signups
  Future<bool> _checkCityThreshold() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return false;

    try {
      // Get user's city from their profile/document
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      final userCity = userDoc.data()?['city'] as String?;

      if (userCity == null || userCity.isEmpty) {
        return false;
      }

      // Count waitlist entries for this city
      final waitlistSnapshot = await FirebaseFirestore.instance
          .collection('dating_waitlist')
          .where('city', isEqualTo: userCity)
          .get();

      return waitlistSnapshot.docs.length >= 500;
    } catch (e) {
      debugPrint('Error checking city threshold: $e');
      return false;
    }
  }

  /// Handle "Get Started" button press
  Future<void> _handleGetStarted() async {
    setState(() => _isChecking = true);

    final hasReachedThreshold = await _checkCityThreshold();

    if (!mounted) return;

    setState(() => _isChecking = false);

    if (hasReachedThreshold) {
      // City has 500+ users - go directly to Sober Match
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SoberMatchPage()),
      );
    } else {
      // City hasn't reached threshold - show waitlist flow
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const DatingWaitlistFlow()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0f0f23), Color(0xFF1a1a2e), Color(0xFF0f0f23)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header with gradient
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6366f1), Color(0xFFec4899)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      '🌟 SOBERSYNQ DATING',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sober Dating & Recovery Connections',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Main Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0f0f23),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF2a2a3e)),
                        ),
                        child: Column(
                          children: [
                            // Headline
                            const Text(
                              'Find Your Sober Match.\nBuild Real Recovery.',
                              style: TextStyle(
                                color: Color(0xFF6366f1),
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                height: 1.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),

                            // Features Box
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF6366f1,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    '💕',
                                    style: TextStyle(fontSize: 24),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Sober Dating',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Connect with people in recovery',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  const Text(
                                    '🔥',
                                    style: TextStyle(fontSize: 24),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Raw Recovery',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Authentic hookups, sober only',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Alert Box
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFef4444,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFef4444),
                                ),
                              ),
                              child: const Column(
                                children: [
                                  Text(
                                    '⚠️ City-Based Launch',
                                    style: TextStyle(
                                      color: Color(0xFFef4444),
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Dating features unlock when 500 verified users sign up in your city!',
                                    style: TextStyle(
                                      color: Color(0xFFef4444),
                                      fontSize: 12,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Get Started Button (with loading state)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isChecking
                                    ? null
                                    : _handleGetStarted,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF6366f1),
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: const Color(
                                    0xFF6366f1,
                                  ).withOpacity(0.5),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 0,
                                ),
                                child: _isChecking
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      )
                                    : const Text(
                                        'Get Started',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Maybe Later
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Maybe Later',
                          style: TextStyle(color: Colors.white54, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
