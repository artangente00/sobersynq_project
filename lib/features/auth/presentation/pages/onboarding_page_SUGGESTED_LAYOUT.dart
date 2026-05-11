// lib/features/auth/presentation/pages/onboarding_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_background.dart';
import '../controllers/auth_controller.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 15;

  // State variables
  String? _selectedAccountType;
  String _locationCity = '';
  String _locationState = '';
  final Set<String> _selectedGoals = {};
  DateTime? _sobrietyDate;
  String _email = '';
  String _phone = '';
  String _password = '';

  // Permissions
  bool _notificationsEnabled = true;
  bool _locationEnabled = true;
  bool _biometricEnabled = true;
  bool _cameraEnabled = true;
  bool _contactsEnabled = false;

  // Check-in state
  int? _selectedMood;
  int? _selectedCraving;
  String _checkInNote = '';

  // Plan selection
  String? _selectedPlan;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ match previous onboarding page
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ✅ keep your mock status bar, but let the background show
              _buildStatusBar(),

              // Page content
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
      // ✅ was Colors.white; make it transparent so CustomBackground is visible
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

  // --------------------------
  // EVERYTHING BELOW IS YOUR ORIGINAL UPDATED FILE CONTENT
  // (unchanged)
  // --------------------------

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
            color: Color(0xFF1a1a1a),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF666666),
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

  // ============================================================
  // SCREEN 1: WELCOME
  // ============================================================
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
          _buildValueCard(
            title: '🔮 Celion AI Oracle',
            description:
                'Your 24/7 soul guidance companion. Detects warning signs, provides wisdom, and supports you through every challenge.',
            highlight: true,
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

  // ============================================================
  // SCREEN 2: ACCOUNT TYPE
  // ============================================================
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

  // ============================================================
  // SCREEN 3: LOCATION
  // ============================================================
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

  // ============================================================
  // SCREEN 4: GOALS
  // ============================================================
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

  // ============================================================
  // SCREEN 5: PLAN PREVIEW
  // ============================================================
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
          _buildValueCard(
            title: '🔮 Celion orchestrates everything',
            description:
                'Your AI Oracle coordinates all features, learns your patterns, and provides personalized guidance across your entire recovery journey.',
            highlight: true,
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

  // ============================================================
  // SCREEN 6: SOBRIETY DATE
  // ============================================================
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
              color: Color(0xFF444444),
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
                border: Border.all(color: const Color(0xFFe0e0e0), width: 2),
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

  // ============================================================
  // SCREEN 7: CREATE ACCOUNT
  // ============================================================
  Widget _buildCreateAccountScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Create your account',
            'Secure your data across all devices.',
          ),
          _buildInputField(
            'Email Address',
            'you@example.com',
            (v) => _email = v,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          _buildInputField(
            'Phone Number',
            '(555) 555-5555',
            (v) => _phone = v,
            keyboardType: TextInputType.phone,
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Required for Sober Signal and Distress Override features',
              style: TextStyle(fontSize: 11, color: Color(0xFF999999)),
            ),
          ),
          const SizedBox(height: 16),
          _buildInputField(
            'Create Password',
            '8+ characters',
            (v) => _password = v,
            isPassword: true,
          ),
          const SizedBox(height: 16),
          _buildValueCard(
            title: '🔒 Privacy & Security',
            description: '',
            bulletPoints: [
              'End-to-end encrypted journal & conversations',
              'HIPAA-compliant data storage',
              'Anonymous profiles in Sober Match (until you reveal)',
              'Full control over data sharing',
            ],
          ),
          _buildButtonGroup(
            primaryText: 'Create account',
            onPrimary: _nextPage,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SCREEN 8: PERMISSIONS
  // ============================================================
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

  // ============================================================
  // SCREEN 9: FIRST CHECK-IN
  // ============================================================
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
          // Mood selection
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

          // Craving section (appears after mood is selected)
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

          // Note section (appears after craving is selected)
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

          // Urgent support (appears if mood <= 2 or craving >= 3)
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

  // ============================================================
  // SCREEN 10: MEET CELION
  // ============================================================
  Widget _buildMeetCelionScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Meet Celion 🔮',
            'Your Soul Guidance Oracle—trained in recovery wisdom, 12-step principles, and compassionate support.',
          ),
          _buildValueCard(
            title: '🔮 What Celion does',
            description:
                'Early relapse detection: Analyzes check-ins, biometrics, and patterns to spot warning signs.\n\n24/7 availability: Always here when cravings hit or you need to talk.\n\n12-Step companion: Guides you through Alchemy work with exercises and reflection.\n\nPersonalized insights: Learns your triggers and what keeps you strong.',
            highlight: true,
          ),
          _buildValueCard(
            title: '💬 Ask Celion anything',
            description: '',
            bulletPoints: [
              '"I\'m having a craving. Help."',
              '"Guide me through Step 4"',
              '"What\'s my relapse risk today?"',
              '"Why am I feeling anxious?"',
              '"Recommend a healing frequency"',
              '"Find sober events this weekend"',
            ],
          ),
          _buildValueCard(
            title: '🛡️ Privacy & Limits',
            description:
                'Conversations are encrypted. Celion never shares your data. You control history. Celion is not a replacement for therapy, medical care, or human connection.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  // ============================================================
  // SCREEN 11: DATING & COMMUNITY
  // ============================================================
  Widget _buildDatingCommunityScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Sober Match & Community',
            'Connect with others in recovery—dating, friendships, and support.',
          ),
          _buildValueCard(
            title: '💝 Sober Match (Opens at 500 Local Members)',
            description:
                'Recovery-focused dating app integrated into SOBERSYNQ. Find romantic connections who understand your journey.\n\nWhen your city reaches 500 members, Sober Match opens with ID.me verification (\$5 one-time fee) for safety and age confirmation.',
            highlight: true,
          ),
          _buildValueCard(
            title: '🔞 Raw Recovery (Opens with Sober Match)',
            description:
                'Verified adult community for deeper connections. Share openly about struggles, relationships, and recovery. Requires ID.me age verification.',
          ),
          _buildValueCard(
            title: '🎉 Events Portal',
            description:
                'Discover sober concerts, recovery festivals, meetups, and activities in your area. Never feel left out—sobriety is social!',
          ),
          _buildValueCard(
            title: '🤝 Recovery Lineage',
            description:
                'Build your sponsor family tree. Track your recovery heritage from your sponsor back through generations. See your impact on sponsees.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  // ============================================================
  // SCREEN 12: WORK & EMERGENCY
  // ============================================================
  Widget _buildWorkEmergencyScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Work & Emergency Support',
            'Recovery-friendly employment and crisis intervention tools.',
          ),
          _buildValueCard(
            title: '💼 Sober Work Exchange',
            description:
                'Find recovery-friendly employers who understand your journey. Post your skills. Browse jobs that welcome people in recovery. Volunteer opportunities to give back.',
            highlight: true,
          ),
          _buildValueCard(
            title: '🚨 Sober Signal (Real-Time SOS)',
            description:
                'One-tap emergency alert to your support circle when you\'re in crisis. Sends your location, craving level, and requests immediate check-in calls.',
          ),
          _buildValueCard(
            title: '📍 Distress Override 2.0',
            description:
                'GPS-based group alerts. If you\'re at high-risk location (old dealer, bar) and craving spikes, automatically notifies your support network with live location.',
          ),
          _buildValueCard(
            title: '⚖️ Electric Court Cards',
            description:
                'Generate verified proof of recovery compliance for legal requirements. Track meeting attendance. Export reports for probation officers. QR code verification.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  // ============================================================
  // SCREEN 13: HEALING & CONTENT
  // ============================================================
  Widget _buildHealingContentScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Healing & Enrichment',
            'Frequencies, marketplace, and recovery content.',
          ),
          _buildValueCard(
            title: '🎵 Frequency Healing Library',
            description:
                'Curated binaural beats, solfeggio frequencies, and healing soundscapes. Reduce cravings, improve sleep, calm anxiety. Celion recommends frequencies based on your state.',
            highlight: true,
          ),
          _buildValueCard(
            title: '🛍️ SOBERSYNQ Marketplace',
            description:
                'Recovery gear, sobriety chips, inspirational apparel, and tools. Ambassador products. Support the community while getting quality recovery merchandise.',
          ),
          _buildValueCard(
            title: '🏪 Community Marketplace',
            description:
                'Buy and sell recovery-related items with other members. Secondhand books, unused chips, recovery art. Safe commerce within the community.',
          ),
          _buildValueCard(
            title: '🎙️ Podcast Hub: From A to Zen',
            description:
                'Original SOBERSYNQ podcast featuring recovery stories, expert interviews, and spiritual guidance. Listen while you track your journey.',
          ),
          _buildButtonGroup(primaryText: 'Continue', onPrimary: _nextPage),
        ],
      ),
    );
  }

  // ============================================================
  // SCREEN 14: CHOOSE PLAN
  // ============================================================
  Widget _buildChoosePlanScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Choose your plan',
            'Get full access to all features.',
          ),
          // Annual Plan (Recommended)
          _buildPricingCard(
            title: 'Annual Plan',
            subtitle: 'Best Value',
            price: '\$216',
            period: '\$18/month yearly',
            isRecommended: true,
            onTap: () {
              setState(() => _selectedPlan = 'annual');
              _nextPage();
            },
          ),
          // Monthly Plan
          _buildPricingCard(
            title: 'Monthly Plan',
            subtitle: 'Pay as you go',
            price: '\$20',
            period: 'per month',
            isRecommended: false,
            onTap: () {
              setState(() => _selectedPlan = 'monthly');
              _nextPage();
            },
          ),
          // Trial info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const Text(
                  '72-hour free trial • Cancel anytime • Secure payment',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Scholarships not yet available. We\'re a 501(c)(3) nonprofit working to make SOBERSYNQ free for those in need.',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: _nextPage,
              child: const Text(
                'Continue with 72-hour full access trial',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF666666),
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const Center(
            child: Text(
              'After 72 hours, reduces to free version: basic check-ins, milestone tracking, and limited Celion',
              style: TextStyle(fontSize: 10, color: Color(0xFF999999)),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          _buildSecondaryButton('Back', _prevPage),
        ],
      ),
    );
  }

  Widget _buildPricingCard({
    required String title,
    required String subtitle,
    required String price,
    required String period,
    required bool isRecommended,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: isRecommended
              ? const Color(0xFF667eea).withValues(alpha: 0.1)
              : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isRecommended
                ? const Color(0xFF667eea)
                : const Color(0xFFe0e0e0),
            width: 3,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (isRecommended)
              Positioned(
                top: -32,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF667eea),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'SAVE 10%',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1a1a1a),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            color: isRecommended
                                ? const Color(0xFF667eea)
                                : const Color(0xFF666666),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          price,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF667eea),
                          ),
                        ),
                        Text(
                          period,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...[
                  'All features included',
                  'Unlimited Celion conversations',
                  'Sober Match premium',
                  'Priority support',
                ].map(
                  (feature) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        const Text(
                          '✓ ',
                          style: TextStyle(
                            color: Color(0xFF667eea),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          feature,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF444444),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: isRecommended
                        ? const LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          )
                        : null,
                    color: isRecommended ? null : const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'Choose ${title.split(' ')[0]}',
                      style: TextStyle(
                        color: isRecommended
                            ? Colors.white
                            : const Color(0xFF333333),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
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

  // ============================================================
  // SCREEN 15: ALL SET
  // ============================================================
  Widget _buildAllSetScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(),
          _buildScreenHeader(
            'Welcome to SOBERSYNQ! 🎉',
            'Everything is ready. Your recovery starts now.',
          ),
          // Stats Grid
          Row(
            children: [
              _buildStatCard('0', 'Days sober'),
              const SizedBox(width: 10),
              _buildStatCard('1', 'Check-ins'),
              const SizedBox(width: 10),
              _buildStatCard('🔮', 'Celion ready'),
            ],
          ),
          const SizedBox(height: 16),
          // Plan modules
          _buildPlanModule(
            '📝 Today\'s gratitude',
            '"Name one thing you\'re grateful for right now"',
          ),
          _buildPlanModule(
            '✨ 12-Step Alchemy',
            'Step 1: "We admitted we were powerless..." Begin reflection',
          ),
          _buildPlanModule(
            '🌙 Tonight at 9:00 PM',
            'Celion will guide your first 10-Step Nightly Reflection',
          ),
          _buildPlanModule(
            '🎯 Explore now',
            'Sober Match • Events Portal • Work Exchange • Frequency Library • Talk to Celion',
          ),
          const SizedBox(height: 16),
          // Referral code
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF667eea).withValues(alpha: 0.1),
                  const Color(0xFF764ba2).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF667eea), width: 2),
            ),
            child: Column(
              children: [
                const Text(
                  'Invite Others',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1a1a1a),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'SOBERSYNQ2026',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Courier',
                    color: Color(0xFF667eea),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Share recovery support with someone you care about',
                  style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildPrimaryButton('Go to home screen', () {
            // Navigate to home or complete onboarding
            final authController = Get.find<AuthController>();
            authController.skipOnboarding();
          }),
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
