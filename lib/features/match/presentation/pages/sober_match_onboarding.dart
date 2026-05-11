import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/utils/ui_scale.dart';

// Main onboarding page that checks if user needs onboarding
class SoberMatchOnboardingCheck extends StatelessWidget {
  const SoberMatchOnboardingCheck({super.key});

  Future<bool> _checkOnboardingStatus() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return true;

    final doc = await FirebaseFirestore.instance
        .collection('sober_match_profiles')
        .doc(userId)
        .get();

    return !doc.exists;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkOnboardingStatus(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFFBBC05),
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        final needsOnboarding = snapshot.data ?? true;

        if (needsOnboarding) {
          return const SoberMatchOnboardingFlow();
        } else {
          // Navigate to main Sober Match page
          return const SoberMatchPage(); // Your existing page
        }
      },
    );
  }
}

// Onboarding flow with multiple steps
class SoberMatchOnboardingFlow extends StatefulWidget {
  const SoberMatchOnboardingFlow({super.key});

  @override
  State<SoberMatchOnboardingFlow> createState() =>
      _SoberMatchOnboardingFlowState();
}

class _SoberMatchOnboardingFlowState extends State<SoberMatchOnboardingFlow> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // User data to collect
  String? _selectedGender;
  String? _interestedIn;
  int? _soberDays;
  String? _soberDate;
  List<String> _selectedInterests = [];
  String? _bio;

  final _bioController = TextEditingController();

  @override
  void dispose() {
    _pageController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _canProceed() {
    switch (_currentPage) {
      case 0:
        return _selectedGender != null;
      case 1:
        return _interestedIn != null;
      case 2:
        return _soberDays != null;
      case 3:
        return _selectedInterests.isNotEmpty;
      case 4:
        return _bioController.text.trim().isNotEmpty;
      default:
        return false;
    }
  }

  Future<void> _completeOnboarding() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('sober_match_profiles')
          .doc(userId)
          .set({
            'userId': userId,
            'gender': _selectedGender,
            'interestedIn': _interestedIn,
            'soberDays': _soberDays,
            'soberDate': _soberDate,
            'interests': _selectedInterests,
            'bio': _bioController.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
            'isActive': true,
            'likes': [],
            'passes': [],
            'matches': [],
          });

      if (mounted) {
        // Navigate to main Sober Match page
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SoberMatchPage()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBBC05),
      body: SafeArea(
        child: Column(
          children: [
            // Header with progress
            Padding(
              padding: EdgeInsets.all(UiScale.s(16)),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: _previousPage,
                    )
                  else
                    SizedBox(width: UiScale.s(48)),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (index) => Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: UiScale.s(4),
                          ),
                          width: UiScale.s(40),
                          height: UiScale.s(4),
                          decoration: BoxDecoration(
                            color: index <= _currentPage
                                ? Colors.black
                                : Colors.black26,
                            borderRadius: BorderRadius.circular(UiScale.s(2)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: UiScale.s(48)),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _buildGenderPage(),
                  _buildInterestedInPage(),
                  _buildSobrietyPage(),
                  _buildInterestsPage(),
                  _buildBioPage(),
                ],
              ),
            ),

            // Continue button
            Padding(
              padding: EdgeInsets.all(UiScale.s(24)),
              child: SizedBox(
                width: double.infinity,
                height: UiScale.s(56),
                child: ElevatedButton(
                  onPressed: _canProceed() ? _nextPage : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    disabledBackgroundColor: Colors.black26,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiScale.s(28)),
                    ),
                  ),
                  child: Text(
                    _currentPage == 4 ? 'Complete' : 'Continue',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderPage() {
    return _OnboardingPage(
      title: 'I am a',
      subtitle: 'Select your gender',
      child: Column(
        children: [
          _SelectionCard(
            title: 'Woman',
            icon: Icons.female_rounded,
            isSelected: _selectedGender == 'woman',
            onTap: () => setState(() => _selectedGender = 'woman'),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: 'Man',
            icon: Icons.male_rounded,
            isSelected: _selectedGender == 'man',
            onTap: () => setState(() => _selectedGender = 'man'),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: 'Non-binary',
            icon: Icons.transgender_rounded,
            isSelected: _selectedGender == 'non-binary',
            onTap: () => setState(() => _selectedGender = 'non-binary'),
          ),
        ],
      ),
    );
  }

  Widget _buildInterestedInPage() {
    return _OnboardingPage(
      title: 'Show me',
      subtitle: 'Who would you like to meet?',
      child: Column(
        children: [
          _SelectionCard(
            title: 'Women',
            icon: Icons.female_rounded,
            isSelected: _interestedIn == 'women',
            onTap: () => setState(() => _interestedIn = 'women'),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: 'Men',
            icon: Icons.male_rounded,
            isSelected: _interestedIn == 'men',
            onTap: () => setState(() => _interestedIn = 'men'),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: 'Everyone',
            icon: Icons.people_rounded,
            isSelected: _interestedIn == 'everyone',
            onTap: () => setState(() => _interestedIn = 'everyone'),
          ),
        ],
      ),
    );
  }

  Widget _buildSobrietyPage() {
    return _OnboardingPage(
      title: 'My Sobriety',
      subtitle: 'How long have you been sober?',
      child: Column(
        children: [
          _SelectionCard(
            title: 'Less than 30 days',
            subtitle: 'Starting my journey',
            isSelected: _soberDays == 15,
            onTap: () => setState(() {
              _soberDays = 15;
              _soberDate = DateTime.now()
                  .subtract(const Duration(days: 15))
                  .toIso8601String();
            }),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: '1-6 months',
            subtitle: 'Building momentum',
            isSelected: _soberDays == 90,
            onTap: () => setState(() {
              _soberDays = 90;
              _soberDate = DateTime.now()
                  .subtract(const Duration(days: 90))
                  .toIso8601String();
            }),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: '6-12 months',
            subtitle: 'Going strong',
            isSelected: _soberDays == 270,
            onTap: () => setState(() {
              _soberDays = 270;
              _soberDate = DateTime.now()
                  .subtract(const Duration(days: 270))
                  .toIso8601String();
            }),
          ),
          SizedBox(height: UiScale.s(16)),
          _SelectionCard(
            title: 'Over 1 year',
            subtitle: 'Living sober',
            isSelected: _soberDays == 400,
            onTap: () => setState(() {
              _soberDays = 400;
              _soberDate = DateTime.now()
                  .subtract(const Duration(days: 400))
                  .toIso8601String();
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildInterestsPage() {
    final interests = [
      'Fitness',
      'Yoga',
      'Meditation',
      'Coffee',
      'Music',
      'Art',
      'Reading',
      'Cooking',
      'Travel',
      'Nature',
      'Photography',
      'Movies',
      'Gaming',
      'Sports',
      'Dancing',
      'Writing',
    ];

    return _OnboardingPage(
      title: 'My Interests',
      subtitle: 'Select at least 3 interests',
      child: Wrap(
        spacing: UiScale.s(12),
        runSpacing: UiScale.s(12),
        children: interests.map((interest) {
          final isSelected = _selectedInterests.contains(interest);
          return InkWell(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedInterests.remove(interest);
                } else {
                  _selectedInterests.add(interest);
                }
              });
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.s(20),
                vertical: UiScale.s(12),
              ),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black : Colors.white,
                borderRadius: BorderRadius.circular(UiScale.s(24)),
                border: Border.all(
                  color: isSelected ? Colors.black : Colors.black26,
                  width: 2,
                ),
              ),
              child: Text(
                interest,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                  fontSize: UiScale.s(14),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBioPage() {
    return _OnboardingPage(
      title: 'About Me',
      subtitle: 'Write a short bio (max 150 characters)',
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(UiScale.s(16)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(UiScale.s(16)),
              border: Border.all(color: Colors.black12, width: 2),
            ),
            child: TextField(
              controller: _bioController,
              maxLength: 150,
              maxLines: 4,
              style: TextStyle(fontSize: UiScale.s(16), color: Colors.black),
              decoration: InputDecoration(
                hintText: 'Tell people about yourself...',
                hintStyle: TextStyle(
                  color: Colors.black38,
                  fontSize: UiScale.s(16),
                ),
                border: InputBorder.none,
                counterStyle: TextStyle(fontSize: UiScale.s(12)),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(height: UiScale.s(16)),
          Text(
            'Tip: Mention your hobbies, what you\'re looking for, or your sobriety journey!',
            style: TextStyle(
              fontSize: UiScale.s(13),
              color: Colors.black54,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _OnboardingPage({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(UiScale.s(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: UiScale.s(32),
              fontWeight: FontWeight.w900,
              color: Colors.black,
              height: 1.1,
            ),
          ),
          SizedBox(height: UiScale.s(8)),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: UiScale.s(16),
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: UiScale.s(32)),
          child,
        ],
      ),
    );
  }
}

class _SelectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectionCard({
    required this.title,
    this.subtitle,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UiScale.s(16)),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(20)),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          border: Border.all(
            color: isSelected ? Colors.black : Colors.black26,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.black,
                size: UiScale.s(32),
              ),
              SizedBox(width: UiScale.s(16)),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: UiScale.s(18),
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: UiScale.s(4)),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: UiScale.s(14),
                        color: isSelected ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: isSelected ? Colors.white : Colors.black26,
              size: UiScale.s(24),
            ),
          ],
        ),
      ),
    );
  }
}

// Placeholder for your existing SoberMatchPage
class SoberMatchPage extends StatelessWidget {
  const SoberMatchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sober Match')),
      body: const Center(child: Text('Main Sober Match Page')),
    );
  }
}
