import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/utils/ui_scale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';

// ═══════════════════════════════════════════════════════════
// Main Entry Point - Checks Onboarding Status
// ═══════════════════════════════════════════════════════════
class SoberMatchPage extends StatelessWidget {
  const SoberMatchPage({super.key});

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
            backgroundColor: Colors.black,
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        final needsOnboarding = snapshot.data ?? true;

        if (needsOnboarding) {
          return const _SoberMatchOnboarding();
        } else {
          return const _SoberMatchSwipePage();
        }
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Onboarding Flow (Bumble Style)
// ═══════════════════════════════════════════════════════════
class _SoberMatchOnboarding extends StatefulWidget {
  const _SoberMatchOnboarding();

  @override
  State<_SoberMatchOnboarding> createState() => _SoberMatchOnboardingState();
}

class _SoberMatchOnboardingState extends State<_SoberMatchOnboarding> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  String? _selectedGender;
  String? _interestedIn;
  int? _soberDays;
  String? _soberDate;
  List<String> _selectedInterests = [];
  final _bioController = TextEditingController();

  static const int _totalSteps = 5;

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
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const _SoberMatchSwipePage()),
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

  // ✅ FIX: responsive top header so it never overflows
  Widget _buildTopHeader() {
    return Padding(
      padding: EdgeInsets.all(UiScale.s(16)),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final isSmall = w < 380;

          final backSize = isSmall ? UiScale.s(40) : UiScale.s(48);
          final gap = UiScale.s(10);

          // Available width for progress bars:
          final availableForBars = w - (backSize * 2) - (gap * 2);

          const count = _totalSteps;
          final spacing = UiScale.s(isSmall ? 6 : 8);
          final totalSpacing = spacing * (count - 1);

          // Compute bar width to fit exactly (clamped for aesthetics)
          final rawBarW = (availableForBars - totalSpacing) / count;
          final barW = rawBarW.clamp(UiScale.s(18), UiScale.s(52));
          final barH = UiScale.s(4);

          return Row(
            children: [
              SizedBox(
                width: backSize,
                height: backSize,
                child: _currentPage > 0
                    ? IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: _previousPage,
                      )
                    : const SizedBox.shrink(),
              ),
              SizedBox(width: gap),

              // Center progress bars (auto-fit)
              Expanded(
                child: Align(
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      count,
                      (index) => Container(
                        margin: EdgeInsets.only(
                          right: index == count - 1 ? 0 : spacing,
                        ),
                        width: barW,
                        height: barH,
                        decoration: BoxDecoration(
                          color: index <= _currentPage
                              ? Colors.white
                              : Colors.white24,
                          borderRadius: BorderRadius.circular(UiScale.s(2)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(width: gap),

              // Right spacer (keeps progress centered even when back button visible)
              SizedBox(width: backSize, height: backSize),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildTopHeader(),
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
              Padding(
                padding: EdgeInsets.all(UiScale.s(24)),
                child: SizedBox(
                  width: double.infinity,
                  height: UiScale.s(56),
                  child: ElevatedButton(
                    onPressed: _canProceed() ? _nextPage : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white24,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(UiScale.s(28)),
                      ),
                    ),
                    child: Text(
                      _currentPage == 4 ? 'Complete' : 'Continue',
                      style: TextStyle(
                        color: Colors.black,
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
                color: isSelected ? Colors.white : Colors.white10,
                borderRadius: BorderRadius.circular(UiScale.s(24)),
                border: Border.all(
                  color: isSelected ? Colors.white : Colors.white24,
                  width: 2,
                ),
              ),
              child: Text(
                interest,
                style: TextStyle(
                  color: isSelected ? Colors.black : Colors.white,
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
              color: Colors.white10,
              borderRadius: BorderRadius.circular(UiScale.s(16)),
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: TextField(
              controller: _bioController,
              maxLength: 150,
              maxLines: 4,
              style: TextStyle(fontSize: UiScale.s(16), color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Tell people about yourself...',
                hintStyle: TextStyle(
                  color: Colors.white38,
                  fontSize: UiScale.s(16),
                ),
                border: InputBorder.none,
                counterStyle: TextStyle(
                  fontSize: UiScale.s(12),
                  color: Colors.white70,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(height: UiScale.s(16)),
          Text(
            'Tip: Mention your hobbies, what you\'re looking for, or your sobriety journey!',
            style: TextStyle(
              fontSize: UiScale.s(13),
              color: Colors.white54,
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
              color: Colors.white,
              height: 1.1,
            ),
          ),
          SizedBox(height: UiScale.s(8)),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: UiScale.s(16),
              color: Colors.white70,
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
          color: isSelected ? Colors.white : Colors.white10,
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white24,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: isSelected ? Colors.black : Colors.white,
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
                      color: isSelected ? Colors.black : Colors.white,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: UiScale.s(4)),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: UiScale.s(14),
                        color: isSelected ? Colors.black54 : Colors.white70,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: isSelected ? Colors.black : Colors.white24,
              size: UiScale.s(24),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Dark Theme Swipe Page (After Onboarding)
// ═══════════════════════════════════════════════════════════
class _SoberMatchSwipePage extends StatefulWidget {
  const _SoberMatchSwipePage();

  @override
  State<_SoberMatchSwipePage> createState() => _SoberMatchSwipePageState();
}

class _SoberMatchSwipePageState extends State<_SoberMatchSwipePage>
    with SingleTickerProviderStateMixin {
  final List<_Profile> _profiles = [
    _Profile(
      name: 'Natalia Nora',
      age: 24,
      location: 'Las Vegas, USA',
      bio: 'Beach lover • Coffee addict ☕',
      interests: ['Yoga', 'Coffee', 'Travel'],
      photo:
          'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?q=80&w=1200&auto=format&fit=crop',
      soberDays: 487,
    ),
    _Profile(
      name: 'Jasmine',
      age: 26,
      location: 'Sydney, AU',
      bio: 'Beach walks • Matcha • Night owl 🌙',
      interests: ['Surfing', 'Reading', 'Cooking'],
      photo:
          'https://images.unsplash.com/photo-1517841905240-472988babdf9?q=80&w=1200&auto=format&fit=crop',
      soberDays: 320,
    ),
    _Profile(
      name: 'Maya',
      age: 23,
      location: 'Cebu, PH',
      bio: 'Plant mom 🌿 | Cats > Dogs 🐱',
      interests: ['Gardening', 'Art', 'Meditation'],
      photo:
          'https://images.unsplash.com/photo-1519345182560-3f2917c472ef?q=80&w=1200&auto=format&fit=crop',
      soberDays: 215,
    ),
  ];

  double _dx = 0;
  double _dy = 0;
  double _angle = 0;
  bool _isAnimatingOut = false;

  static const _cardWidthInset = 16.0;
  static const _cardTopInset = 80.0;
  static const _cardBottomInset = 100.0;

  void _onPanUpdate(DragUpdateDetails d) {
    if (_isAnimatingOut) return;
    setState(() {
      _dx += d.delta.dx;
      _dy += d.delta.dy;
      _angle = _dx * 0.0008;
    });
  }

  void _onPanEnd(DragEndDetails d) {
    if (_isAnimatingOut) return;
    final velocityX = d.velocity.pixelsPerSecond.dx;

    const threshold = 160.0;
    if (_dx > threshold || velocityX > 1200) {
      _animateOut(isLike: true);
    } else if (_dx < -threshold || velocityX < -1200) {
      _animateOut(isLike: false);
    } else {
      _resetPosition();
    }
  }

  void _resetPosition() {
    setState(() {
      _dx = 0;
      _dy = 0;
      _angle = 0;
    });
  }

  Future<void> _animateOut({required bool isLike}) async {
    setState(() => _isAnimatingOut = true);

    final sign = isLike ? 1 : -1;
    for (int i = 0; i < 12; i++) {
      await Future.delayed(const Duration(milliseconds: 8));
      setState(() {
        _dx += 40 * sign;
        _dy -= 6;
        _angle += 0.03 * sign;
      });
    }

    setState(() {
      if (_profiles.isNotEmpty) {
        final removed = _profiles.removeAt(0);
        _profiles.add(removed.copyForRecycle());
      }
      _dx = 0;
      _dy = 0;
      _angle = 0;
      _isAnimatingOut = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final insetW = UiScale.s(_cardWidthInset);
    final insetTop = UiScale.s(_cardTopInset);
    final insetBottom = UiScale.s(_cardBottomInset);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'Sober Match',
          style: TextStyle(
            color: Colors.white,
            fontSize: UiScale.s(20),
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(icon: const Icon(Icons.tune_rounded), onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF0B0E1A),
                      const Color(0xFF0B0E1A),
                      const Color(0xFF0B0E1A).withOpacity(0.94),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final h = c.maxHeight;

                  final cardW = w - insetW * 2;
                  final cardH = h - insetTop - insetBottom;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (int i = min(3, _profiles.length - 1); i >= 1; i--)
                        _BackCard(
                          profile: _profiles[i],
                          width: cardW,
                          height: cardH,
                          indexFromTop: i,
                        ),
                      if (_profiles.isNotEmpty)
                        _buildTopCard(_profiles.first, cardW, cardH),
                    ],
                  );
                },
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: UiScale.s(22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RoundAction(
                    tooltip: 'Nope',
                    bg: Colors.white10,
                    border: Colors.redAccent.withOpacity(.35),
                    icon: Icons.close_rounded,
                    iconColor: Colors.redAccent,
                    onTap: () => _animateOut(isLike: false),
                  ),
                  _RoundAction(
                    big: true,
                    tooltip: 'Like',
                    bg: Colors.white10,
                    border: Colors.pinkAccent.withOpacity(.35),
                    icon: Icons.favorite_rounded,
                    iconColor: Colors.pinkAccent,
                    onTap: () => _animateOut(isLike: true),
                  ),
                  _RoundAction(
                    tooltip: 'Info',
                    bg: Colors.white10,
                    border: Colors.blueAccent.withOpacity(.35),
                    icon: Icons.info_rounded,
                    iconColor: Colors.blueAccent,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopCard(_Profile p, double width, double height) {
    final likeOpacity = (_dx / 120).clamp(0.0, 1.0);
    final nopeOpacity = (-_dx / 120).clamp(0.0, 1.0);

    return Positioned(
      left: (MediaQuery.of(context).size.width - width) / 2 + _dx,
      top: UiScale.s(_cardTopInset) + _dy,
      child: Transform.rotate(
        angle: _angle,
        child: GestureDetector(
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          child: _ProfileCard(
            profile: p,
            width: width,
            height: height,
            overlay: Stack(
              children: [
                Positioned(
                  top: UiScale.s(20),
                  right: UiScale.s(20),
                  child: Opacity(
                    opacity: likeOpacity,
                    child: const _Badge(
                      text: 'LIKE',
                      color: Colors.greenAccent,
                    ),
                  ),
                ),
                Positioned(
                  top: UiScale.s(20),
                  left: UiScale.s(20),
                  child: Opacity(
                    opacity: nopeOpacity,
                    child: const _Badge(text: 'NOPE', color: Colors.redAccent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackCard extends StatelessWidget {
  const _BackCard({
    required this.profile,
    required this.width,
    required this.height,
    required this.indexFromTop,
  });

  final _Profile profile;
  final double width;
  final double height;
  final int indexFromTop;

  @override
  Widget build(BuildContext context) {
    final scale = 1 - indexFromTop * 0.04;
    final dy = indexFromTop * UiScale.s(8.0);

    return Positioned(
      left: (MediaQuery.of(context).size.width - width) / 2,
      top: UiScale.s(_SoberMatchSwipePageState._cardTopInset) + dy,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topCenter,
        child: _ProfileCard(profile: profile, width: width, height: height),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.width,
    required this.height,
    this.overlay,
  });

  final _Profile profile;
  final double width;
  final double height;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final radius = UiScale.s(16.0);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(profile.photo, fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(.75),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          if (overlay != null) overlay!,
          Positioned(
            left: UiScale.s(16),
            top: UiScale.s(16),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.s(12),
                vertical: UiScale.s(4),
              ),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withOpacity(0.9),
                borderRadius: BorderRadius.circular(UiScale.s(12)),
              ),
              child: Text(
                'New here',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                  fontSize: UiScale.s(11),
                ),
              ),
            ),
          ),
          Positioned(
            right: UiScale.s(16),
            top: UiScale.s(16),
            child: Container(
              width: UiScale.s(36),
              height: UiScale.s(36),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.ios_share_rounded,
                color: Colors.white,
                size: UiScale.s(18),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: EdgeInsets.all(UiScale.s(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${profile.name}, ${profile.age}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: UiScale.s(28),
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: UiScale.s(4)),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: UiScale.s(14),
                        color: Colors.white,
                      ),
                      SizedBox(width: UiScale.s(4)),
                      Text(
                        profile.location,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(14),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: UiScale.s(4)),
                  Row(
                    children: [
                      Icon(
                        Icons.local_drink_outlined,
                        size: UiScale.s(14),
                        color: Colors.white,
                      ),
                      SizedBox(width: UiScale.s(4)),
                      Text(
                        'Sober ${profile.soberDays} days',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(14),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: UiScale.s(12)),
                  Text(
                    profile.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(14),
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: UiScale.s(16)),
                  Container(
                    padding: EdgeInsets.all(UiScale.s(12)),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Things you can bond over',
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: UiScale.s(12),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: UiScale.s(8)),
                        Wrap(
                          spacing: UiScale.s(8),
                          runSpacing: UiScale.s(8),
                          children: profile.interests
                              .take(3)
                              .map(
                                (interest) => Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: UiScale.s(12),
                                    vertical: UiScale.s(6),
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(
                                      UiScale.s(16),
                                    ),
                                    border: Border.all(
                                      color: Colors.black12,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    interest,
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontSize: UiScale.s(13),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.onTap,
    required this.iconColor,
    required this.bg,
    required this.border,
    this.big = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final Color bg;
  final Color border;
  final bool big;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final size = UiScale.s(big ? 72.0 : 60.0);
    final iconSize = UiScale.s(big ? 32.0 : 26.0);

    Widget btn = InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          border: Border.all(color: border, width: UiScale.s(1.2)),
          boxShadow: [
            BoxShadow(
              color: iconColor.withOpacity(.25),
              blurRadius: UiScale.s(16),
              spreadRadius: UiScale.s(1),
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );

    if (tooltip != null) {
      btn = Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.25,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(12),
          vertical: UiScale.s(6),
        ),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: UiScale.s(2)),
          borderRadius: BorderRadius.circular(UiScale.s(10)),
          color: Colors.black.withOpacity(.2),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: UiScale.s(14),
          ),
        ),
      ),
    );
  }
}

class _Profile {
  final String name;
  final int age;
  final String location;
  final String bio;
  final String photo;
  final List<String> interests;
  final int soberDays;

  const _Profile({
    required this.name,
    required this.age,
    required this.location,
    required this.bio,
    required this.photo,
    required this.interests,
    required this.soberDays,
  });

  _Profile copyForRecycle() => _Profile(
    name: name,
    age: age,
    location: location,
    bio: bio,
    photo: photo,
    interests: interests,
    soberDays: soberDays,
  );
}
