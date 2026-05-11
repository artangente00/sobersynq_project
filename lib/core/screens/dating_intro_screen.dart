// lib/core/screens/dating_intro_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import 'dating_waitlist_flow.dart';
import '../../features/dating/presentation/pages/sober_match_page.dart';

class DatingIntroScreen extends StatefulWidget {
  const DatingIntroScreen({super.key});

  @override
  State<DatingIntroScreen> createState() => _DatingIntroScreenState();
}

class _DatingIntroScreenState extends State<DatingIntroScreen> {
  bool _isChecking = false;
  bool _hasSignedUp = false;
  Map<String, dynamic>? _existingSignup;
  bool _checkedExistingSignup = false;

  @override
  void initState() {
    super.initState();
    _checkExistingSignup();
  }

  /// Check if user has already signed up for waitlist
  Future<void> _checkExistingSignup() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _checkedExistingSignup = true;
          _hasSignedUp = false;
          _existingSignup = null;
        });
      }
      return;
    }

    try {
      // First, try direct doc lookup (docId == userId)
      final directDoc = await FirebaseFirestore.instance
          .collection('dating_waitlist')
          .doc(userId)
          .get();

      if (directDoc.exists) {
        setState(() {
          _hasSignedUp = true;
          _existingSignup = directDoc.data();
          _checkedExistingSignup = true;
        });
        return;
      }

      final waitlistQuery = await FirebaseFirestore.instance
          .collection('dating_waitlist')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (waitlistQuery.docs.isNotEmpty) {
        setState(() {
          _hasSignedUp = true;
          _existingSignup = waitlistQuery.docs.first.data();
          _checkedExistingSignup = true;
        });
        return;
      }
    } catch (e) {
      debugPrint('Error checking existing signup: $e');
    } finally {
      if (mounted) {
        setState(() {
          _checkedExistingSignup = true;
        });
      }
    }
  }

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
          image: DecorationImage(
            image: AssetImage('assets/icons/dating/soberdating_background.png'),
            fit: BoxFit.cover,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0f0f23), Color(0xFF1a1a2e), Color(0xFF0f0f23)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/icons/dating/sobersynq_dating_logo.png',
                        height: 56,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(height: 56);
                        },
                      ),
                      const SizedBox(height: 20),
                      Column(
                        children: [
                          const Text(
                            'Find your people.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          _buildGradientText(
                            'Stay sober.',
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Meaningful connections with people who understand your recovery journey.',
                            style: TextStyle(
                              color: Color(0xFFA1A1AA),
                              fontSize: 13,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildFeatureCard(
                        iconPath: 'assets/icons/dating/dating_icon.png',
                        title: 'Sober Dating',
                        description:
                            'Recovery-aware dating with shared values and real intentions.',
                        pillText: 'Sober only',
                        pillTextColor: Color(0xFFC084FC),
                      ),
                      const SizedBox(height: 16),
                      _buildFeatureCard(
                        iconPath: 'assets/icons/dating/raw_icon.png',
                        title: 'Raw Recovery',
                        description:
                            'Honest, consent-first connections for adults in recovery.',
                        pillText: 'Verified',
                        pillTextColor: Color(0xFFFB7185),
                      ),
                      const SizedBox(height: 20),
                      if (_hasSignedUp && _existingSignup != null) ...[
                        _buildAlreadySignedUpBanner(),
                        const SizedBox(height: 20),
                      ],
                      _buildCityLaunchNotice(),
                      const SizedBox(height: 24),
                      _buildGradientButton(),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Maybe later',
                          style: TextStyle(color: Color(0xFF9CA3AF)),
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

  Widget _buildGradientText(
    String text, {
    required double fontSize,
    required FontWeight fontWeight,
    required Gradient gradient,
  }) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return gradient.createShader(
          Rect.fromLTWH(0, 0, bounds.width, bounds.height),
        );
      },
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: 1.1,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildFeatureCard({
    required String iconPath,
    required String title,
    required String description,
    required String pillText,
    required Color pillTextColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141428),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF24243a)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Image.asset(
              iconPath,
              height: 28,
              width: 28,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.image_not_supported,
                  color: Colors.white54,
                  size: 20,
                );
              },
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                _buildPill(text: pillText, textColor: pillTextColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPill({required String text, required Color textColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCityLaunchNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1626),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2C2340)),
      ),
      child: Column(
        children: const [
          Text(
            'City-based launch',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Dating features unlock when 500 verified users sign up in your city.',
            style: TextStyle(
              color: Color(0xFFA1A1AA),
              fontSize: 12,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton() {
    return GestureDetector(
      onTap: _isChecking ? null : _handleGetStarted,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: _isChecking
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text(
                  'Get started',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildAlreadySignedUpBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1833),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9D7BFF), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "You're already on the waitlist.",
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'This account has already submitted the dating survey.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const DatingWaitlistFlow(startAtConfirmation: true),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366f1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'View Confirmation',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white.withOpacity(0.8),
                    side: const BorderSide(color: Color(0xFF3A2F5C)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Back to Home',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
