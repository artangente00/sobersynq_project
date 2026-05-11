import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/data/us_locations.dart';
import '../../../../core/theme/app_theme.dart';

class SoberDatingOnboardingPage extends StatefulWidget {
  const SoberDatingOnboardingPage({super.key, this.onComplete});

  final VoidCallback? onComplete;

  @override
  State<SoberDatingOnboardingPage> createState() =>
      _SoberDatingOnboardingPageState();
}

class _SoberDatingOnboardingPageState extends State<SoberDatingOnboardingPage> {
  static const String _questionsAssetPath =
      'lib/features/dating_hub/sober_dating/onboarding/sober_dating_onboarding_question.json';
  static const String _matchRatingsAssetPath =
      'lib/features/dating_hub/sober_dating/onboarding/match_rating.json';
  static const Color _pink = Color(0xFFEC4899);
  static const Color _pinkDark = Color(0xFFBE185D);
  static const Color _pinkSoft = Color(0xFFFBCFE8);
  static const Color _neon = Color(0xFFB84BF4);
  static const double _questionIconSize = 56;
  static const Color _surface = Color(0xFF12162B);
  static const Color _surfaceBorder = Color(0xFF2A2F4A);
  static const int _unlockThreshold = 500;

  final TextEditingController _referralController = TextEditingController();
  final Map<String, TextEditingController> _numberControllers =
      <String, TextEditingController>{};
  final ImagePicker _imagePicker = ImagePicker();

  File? _selectedProfileImage;

  List<_QuestionStep> _questionSteps = const <_QuestionStep>[];
  List<_MatchRatingRule> _matchRatingRules = const <_MatchRatingRule>[];
  int _currentStep = 0;
  String? _selectedState;
  String? _selectedCity;
  final Map<String, Set<String>> _answers = <String, Set<String>>{};
  bool _isSubmitting = false;
  bool _isLoadingQuestions = true;
  String? _questionLoadError;
  String? _generatedReferralCode;
  int _soberMatchCount = 0;

  int get _introStepIndex => 0;
  int get _stateStepIndex => 1;
  int get _cityStepIndex => 2;
  int get _firstQuestionStepIndex => 3;
  int get _referralStepIndex => _firstQuestionStepIndex + _questionSteps.length;
  int get _waitingStepIndex => _referralStepIndex + 1;
  int get _interactiveStepCount => _referralStepIndex + 1;

  bool get _showBottomNavigation =>
      false;

  @override
  void initState() {
    super.initState();
    _loadQuestionSteps();
  }

  @override
  void dispose() {
    _referralController.dispose();
    for (final c in _numberControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/icons/dating/soberdating_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const ColoredBox(color: Color(0xFF0B0B16));
            },
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF0B0B16).withValues(alpha: 0.2),
                  const Color(0xFF0B0B16).withValues(alpha: 0.5),
                  const Color(0xFF0B0B16).withValues(alpha: 0.75),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 0.9,
                colors: [
                  Color(0x22000000),
                  Color(0xAA0B0B16),
                ],
                stops: [0.0, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: KeyedSubtree(
                      key: ValueKey<int>(_currentStep),
                      child: _buildStepBody(),
                    ),
                  ),
                ),
                if (_showBottomNavigation &&
                    _currentStep != _introStepIndex)
                  _buildBottomNavigation(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody() {
    if (_isLoadingQuestions) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_questionLoadError != null) {
      return _buildQuestionLoadErrorState();
    }

    return Column(
      children: [
        if (_currentStep != _introStepIndex)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _buildFlowHeader(),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              _currentStep == _introStepIndex ? 20 : 8,
              20,
              _showBottomNavigation ? 16 : 24,
            ),
            child: _currentStep == _introStepIndex
                ? Center(child: _buildIntroStep())
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_currentStep == _stateStepIndex) _buildStateStep(),
                        if (_currentStep == _cityStepIndex) _buildCityStep(),
                        if (_isQuestionStep(_currentStep)) _buildQuestionStep(),
                        if (_currentStep == _referralStepIndex)
                          _buildReferralStep(),
                        if (_currentStep == _waitingStepIndex)
                          _buildWaitingStep(),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecurringHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2C2A3D)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF201C33),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/icons/dating/dating_icon.png',
                height: 42,
                width: 42,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.favorite_rounded,
                      color: Colors.white, size: 22);
                },
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sober Dating',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Real connections rooted in recovery',
                  style: TextStyle(
                    color: const Color(0xFF9CA3AF),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroStep() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF2C2A3D)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 70,
            width: 70,
            decoration: BoxDecoration(
              color: const Color(0xFF201C33),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF2E2A4A)),
            ),
            alignment: Alignment.center,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/icons/dating/dating_icon.png',
                height: 70,
                width: 70,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.favorite_rounded,
                      color: Colors.white, size: 32);
                },
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Find Your Sober Match.\nBuild Real Recovery',
            style: AppTheme.headingLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'You\'re early — and that\'s powerful',
            style: AppTheme.bodyLarge.copyWith(
              color: const Color(0xFFA78BFA),
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Text(
            'We\'re unlocking sober dating and raw recovery in your area once 500 people sign up.',
            style: AppTheme.bodyLarge.copyWith(
              color: const Color(0xFFA1A1AA),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          _buildGradientButton(
            label: 'Find Your Sober Match',
            icon: Icons.favorite_rounded,
            onPressed: () => setState(() => _currentStep = _stateStepIndex),
          ),
        ],
      ),
    );
  }

  Widget _buildFlowHeader() {
    int stageIndex;
    if (_currentStep <= _cityStepIndex) {
      stageIndex = 0;
    } else if (_isQuestionStep(_currentStep)) {
      final question = _questionForStep(_currentStep);
      const aboutYouIds = {
        'full_name',
        'tagline',
        'date_of_birth',
        'profile_photo',
      };
      stageIndex = aboutYouIds.contains(question.id) ? 1 : 2;
    } else if (_currentStep == _referralStepIndex) {
      stageIndex = 2;
    } else {
      stageIndex = 3;
    }
    return Column(
      children: [
        Row(
          children: [
            _buildCircleIconButton(
              icon: Icons.arrow_back_rounded,
              onTap: _handleBack,
            ),
            const Spacer(),
            Image.asset(
              'assets/icons/dating/sobersynq_dating_logo.png',
              height: 42,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(height: 42);
              },
            ),
            const Spacer(),
            const SizedBox(width: 44),
          ],
        ),
        const SizedBox(height: 16),
        _buildStepIndicator(stageIndex),
      ],
    );
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF1E1B2D),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: 44,
          width: 44,
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildStepIndicator(int activeIndex) {
    const labels = ['Location', 'About You', 'Preferences', 'Finish'];
    return LayoutBuilder(
      builder: (context, constraints) {
        final dotSize = 10.0;
        final spacing = (constraints.maxWidth - (dotSize * 4)) / 3;
        return Column(
          children: [
            SizedBox(
              height: 12,
              child: Row(
                children: List.generate(labels.length * 2 - 1, (index) {
                  final stepIndex = index ~/ 2;
                  final isDot = index.isEven;
                  if (isDot) {
                    final isActive = stepIndex <= activeIndex;
                    return Container(
                      height: dotSize,
                      width: dotSize,
                      decoration: BoxDecoration(
                        color: isActive
                            ? const Color(0xFF8B5CF6)
                            : const Color(0xFF2C2A3D),
                        shape: BoxShape.circle,
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF8B5CF6)
                                      .withValues(alpha: 0.5),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                    );
                  } else {
                    final isActive = stepIndex < activeIndex;
                    return Expanded(
                      child: Container(
                        height: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: isActive
                            ? const Color(0xFF8B5CF6)
                            : const Color(0xFF2C2A3D),
                      ),
                    );
                  }
                }),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(labels.length, (index) {
                final isActive = index == activeIndex;
                return Expanded(
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      color: isActive
                          ? const Color(0xFF8B5CF6)
                          : Colors.white.withValues(alpha: 0.45),
                      fontSize: 11,
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGradientButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool enabled = true,
  }) {
    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: enabled
              ? const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                )
              : const LinearGradient(
                  colors: [Color(0xFF2A2A3D), Color(0xFF2A2A3D)],
                ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (enabled
                      ? const Color(0xFF6366F1)
                      : const Color(0xFF2A2A3D))
                  .withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildStateStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Image.asset(
            'assets/icons/dating/location_icon.png',
            height: 78,
            width: 78,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.location_on,
                  color: Color(0xFFA78BFA), size: 40);
            },
          ),
        ),
        const SizedBox(height: 10),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            children: [
              TextSpan(text: 'Where do '),
              TextSpan(
                text: 'you live?',
                style: TextStyle(color: Color(0xFFA78BFA)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFA1A1AA),
              height: 1.5,
            ),
            children: [
              TextSpan(
                text: 'Your state helps us connect you with\n',
              ),
              TextSpan(
                text: 'nearby sober singles ',
                style: TextStyle(color: Color(0xFFA78BFA)),
              ),
              TextSpan(text: 'who are also\nlooking to date.'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'SELECT YOUR STATE',
          style: AppTheme.caption.copyWith(
            color: const Color(0xFF9CA3AF),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        _buildStateDropdown(),
        const SizedBox(height: 18),
        _buildPrivacyCard(),
        const SizedBox(height: 22),
        _buildGradientButton(
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: _handleNext,
          enabled: _selectedState != null,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.lock, size: 14, color: Color(0xFF6B7280)),
            SizedBox(width: 6),
            Text(
              'Your privacy comes first.',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildStateDropdown() {
    Widget buildStateRow(String label, {Color? textColor}) {
      return Row(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B2D),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.location_on,
              color: Color(0xFFA78BFA),
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(color: textColor ?? Colors.white, fontSize: 15),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF17182A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7C6BFF)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedState,
          isExpanded: true,
          dropdownColor: const Color(0xFF1B1B2B),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white70),
          hint:
              buildStateRow('Select your state', textColor: const Color(0xFF9CA3AF)),
          style: const TextStyle(color: Colors.white, fontSize: 15),
          selectedItemBuilder: (context) {
            return UsStates.all
                .map((state) => Align(
                      alignment: Alignment.centerLeft,
                      child: buildStateRow(state),
                    ))
                .toList();
          },
          items: UsStates.all
              .map((state) => DropdownMenuItem(
                    value: state,
                    child: Text(state),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              _handleStateSelected(value);
            }
          },
        ),
      ),
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16162A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D2D46)),
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF201C33),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.verified_user,
                color: Color(0xFFA78BFA)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'We\'ll never post your location.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'It\'s only used to show you people\nin your area.',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityStep() {
    final cities = UsCities.getCitiesForState(_selectedState ?? '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            height: 78,
            width: 78,
            decoration: BoxDecoration(
              color: const Color(0xFF201C33),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2E2A4A)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFA78BFA).withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.location_city,
              color: Color(0xFFA78BFA),
              size: 34,
            ),
          ),
        ),
        const SizedBox(height: 18),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            children: [
              TextSpan(text: 'Choose Your '),
              TextSpan(
                text: 'City',
                style: TextStyle(color: Color(0xFFA78BFA)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'We\'ll show you sober singles near you.\nPick your city to get started.',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFFA1A1AA),
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        _buildStateSelectedCard(),
        const SizedBox(height: 16),
        Text(
          'SELECT YOUR CITY',
          style: AppTheme.caption.copyWith(
            color: const Color(0xFF9CA3AF),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        _buildCityDropdown(cities),
        const SizedBox(height: 16),
        _buildGradientButton(
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: _handleNext,
          enabled: _selectedCity != null,
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildStateSelectedCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16162A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D2D46)),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF201C33),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.location_on,
                color: Color(0xFFA78BFA), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'State selected:',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _selectedState ?? '—',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _currentStep = _stateStepIndex),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFA78BFA),
              backgroundColor: const Color(0xFF201C33),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  Widget _buildCityDropdown(List<String> cities) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF17182A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7C6BFF)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCity,
          isExpanded: true,
          dropdownColor: const Color(0xFF1B1B2B),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white70),
          hint: const Text(
            'Choose your city',
            style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
          ),
          style: const TextStyle(color: Colors.white, fontSize: 15),
          items: cities
              .map((city) => DropdownMenuItem(
                    value: city,
                    child: Text(city),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              _handleCitySelected(value);
            }
          },
        ),
      ),
    );
  }

  Widget _buildCityList(List<String> cities) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF16162A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D2D46)),
      ),
      child: Column(
        children: cities.map((city) {
          final isSelected = _selectedCity == city;
          return InkWell(
            onTap: () => _handleCitySelected(city),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF2A2444)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.location_on,
                      size: 18,
                      color: isSelected
                          ? const Color(0xFFA78BFA)
                          : Colors.white.withValues(alpha: 0.5)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      city,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (isSelected)
                    const Icon(Icons.check,
                        color: Color(0xFFA78BFA), size: 18),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
  Widget _buildQuestionStep() {
    final question = _questionForStep(_currentStep);
    final answers = _answers[question.id] ?? <String>{};

    if (question.id == 'full_name') {
      return _buildNameStep(question, answers);
    }
    if (question.id == 'tagline') {
      return _buildTaglineStep(question);
    }

    final Widget leadingIcon = question.id == 'date_of_birth'
        ? Image.asset(
            'assets/icons/dating/cake.png',
            height: _questionIconSize,
            width: _questionIconSize,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.cake,
                  color: Color(0xFFFF5CBF), size: 28);
            },
          )
        : question.id == 'profile_photo'
            ? Image.asset(
                'assets/icons/dating/camera.png',
                height: _questionIconSize,
                width: _questionIconSize,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.camera_alt_rounded,
                      color: Color(0xFFFF5CBF), size: 28);
                },
              )
            : question.id == 'full_name'
                ? Image.asset(
                    'assets/icons/dating/name.png',
                    height: _questionIconSize,
                    width: _questionIconSize,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.person,
                          color: Color(0xFFFF5CBF), size: 28);
                    },
                  )
                : question.icon.isNotEmpty
                    ? Text(question.icon,
                        style: const TextStyle(fontSize: 28))
                    : const SizedBox.shrink();

    return _buildNeonQuestionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (question.icon.isNotEmpty || question.id == 'date_of_birth') ...[
                leadingIcon,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  question.question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (question.allowsMultiple) ...[
            const SizedBox(height: 10),
            Text(
              'Multiple choice',
              style: AppTheme.caption.copyWith(
                color: _pinkSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (question.inputType == _QuestionInputType.imagePicker) ...[
            Center(child: _buildImagePicker(question)),
            if (question.id == 'profile_photo') ...[
              const SizedBox(height: 18),
              _buildGradientButton(
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: _handleNext,
                enabled: _selectedProfileImage != null,
              ),
            ],
          ]
          else if (question.inputType == _QuestionInputType.multilineTextInput)
            _buildMultilineTextInput(question)
          else if (question.isTextInput) _buildTextInput(question)
          else if (question.isNumberInput)
            _buildNumberInput(question)
          else if (question.isDatePicker)
            _buildDatePickerCard(
              selectedValue: answers.isEmpty ? null : answers.first,
              onTap: () => _handleDateQuestionTap(question),
            )
          else ...[
            ...question.options.map(
              (option) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildOptionCard(
                  label: option,
                  isSelected: answers.contains(option),
                  onTap: () => _handleQuestionOptionTap(question, option),
                ),
              ),
            ),
            if (question.id == 'recovery_support_group') ...[
              const SizedBox(height: 8),
              _buildGradientButton(
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: _handleNext,
                enabled: answers.isNotEmpty,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildReferralStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Referral code',
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'If another member invited you, enter their referral code. Leave it blank if you joined on your own.',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.76),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _referralController,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter referral code',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.42),
                  ),
                  filled: true,
                  fillColor: _surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 18,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: _neon.withValues(alpha: 0.35),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: _neon.withValues(alpha: 0.35),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: _neon, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitWaitlist,
          style: ElevatedButton.styleFrom(
            backgroundColor: _pink,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _pink.withValues(alpha: 0.5),
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            elevation: 0,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text(
                  'Submit',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }

  Widget _buildTaglineStep(_QuestionStep question) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFB84BF4), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB84BF4).withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/icons/dating/tagline.png',
                height: _questionIconSize,
                width: _questionIconSize,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.local_fire_department,
                      color: Color(0xFFFF5CBF), size: 24);
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.description,
            style: const TextStyle(
              color: Color(0xFFB6B6C5),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          _buildMultilineTextInput(question),
        ],
      ),
    );
  }

  Widget _buildNameStep(_QuestionStep question, Set<String> answers) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFB84BF4), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB84BF4).withValues(alpha: 0.3),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/icons/dating/name.png',
                height: _questionIconSize,
                width: _questionIconSize,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.person,
                      color: Color(0xFFFF5CBF), size: 28);
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.description,
            style: const TextStyle(
              color: Color(0xFFB6B6C5),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          _buildNameInput(question),
          const SizedBox(height: 18),
          _buildGradientButton(
            label: 'Continue',
            icon: Icons.arrow_forward_rounded,
            onPressed: _handleNext,
            enabled: answers.isNotEmpty,
          ),
        ],
      ),
    );
  }

  Widget _buildNameInput(_QuestionStep question) {
    final controller = _numberControllers.putIfAbsent(
      question.id,
      () => TextEditingController(),
    );
    return TextField(
      controller: controller,
      keyboardType: TextInputType.name,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: 'Enter your full name',
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
        counterText: '',
        filled: true,
        fillColor: const Color(0xFF1B1B2B),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2D2D46)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2D2D46)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFB84BF4), width: 1.3),
        ),
      ),
      onChanged: (value) {
        setState(() {
          if (value.trim().isNotEmpty) {
            _answers[question.id] = <String>{value.trim()};
          } else {
            _answers.remove(question.id);
          }
        });
      },
    );
  }

  Widget _buildWaitingStep() {
    final referralCode =
        _generatedReferralCode ?? _buildReferralCode(FirebaseAuth.instance.currentUser!);
    final locationLabel =
        '${_selectedCity ?? 'City'}, ${_selectedState ?? 'State'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 4),
        Image.asset(
          'assets/icons/dating/sobersynq_dating_logo.png',
          height: 52,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const SizedBox(height: 52);
          },
        ),
        const SizedBox(height: 12),
        Text(
          'You\'re Already In.',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'You\'re all set up.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF141321).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _neon.withValues(alpha: 0.7), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: _neon.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on,
                      color: Color(0xFFB6B6C5), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      locationLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Dating + Recovery',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Your referral code',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B1B2B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _neon.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        referralCode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: referralCode),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Referral code copied')),
                        );
                      },
                      style: TextButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF6D5AF6).withValues(alpha: 0.2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'What\'s next?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'We\'ll notify you as soon as dating unlocks in your city.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: () => widget.onComplete?.call(),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: BorderSide(color: _neon.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text(
            'Back to Home',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionLoadErrorState() {
    return Center(
      child: _buildCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Unable to load onboarding questions.',
              style: AppTheme.headingMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _questionLoadError ?? 'Unknown error',
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.72),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _loadQuestionSteps,
              style: ElevatedButton.styleFrom(
                backgroundColor: _pink,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionLayout({
    required String title,
    required String description,
    required List<Widget> children,
  }) {
    final isState = title.toLowerCase().contains('state');
    final isCity = title.toLowerCase().contains('city');
    final label = isState
        ? 'SELECT YOUR STATE'
        : isCity
            ? 'SELECT YOUR CITY'
            : title.toUpperCase();
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF201C33),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2E2A4A)),
              ),
              alignment: Alignment.center,
              child: Image.asset(
                'assets/icons/dating/location_icon.png',
                height: 22,
                width: 22,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.location_on,
                      color: Color(0xFFA78BFA), size: 22);
                },
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            isState ? 'Where do you live?' : title,
            style: AppTheme.headingLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: AppTheme.bodyMedium.copyWith(
              color: const Color(0xFFA1A1AA),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: const Color(0xFF9CA3AF),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF2C2A3D)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildNeonQuestionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _neon, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: _neon.withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSelectableTile({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF17182A),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF7C6BFF)
                  : const Color(0xFF2D2D46),
              width: isSelected ? 1.4 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF7C6BFF).withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.white.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected ? _neon.withValues(alpha: 0.16) : _surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? _neon : _surfaceBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? _pinkSoft
                  : Colors.white.withValues(alpha: 0.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDatePickerCard({
    required String? selectedValue,
    required VoidCallback onTap,
  }) {
    final hasSelection = selectedValue != null && selectedValue.isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: hasSelection ? _neon.withValues(alpha: 0.16) : _surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: hasSelection ? _neon : _surfaceBorder,
            width: hasSelection ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasSelection
                        ? _formatDateForDisplay(selectedValue)
                        : 'Select date',
                    style: AppTheme.bodyLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasSelection
                        ? 'Tap to update your sobriety date.'
                        : 'Open the date picker to choose your sobriety date.',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.calendar_month_rounded,
              color: hasSelection
                  ? _pinkSoft
                  : Colors.white.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker(_QuestionStep question) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _pickImage(question),
          child: Container(
            height: 180,
            width: 180,
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _selectedProfileImage != null ? _neon : _surfaceBorder,
                width: _selectedProfileImage != null ? 1.5 : 1,
              ),
            ),
            child: _selectedProfileImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: Image.file(
                      _selectedProfileImage!,
                      fit: BoxFit.cover,
                      width: 180,
                      height: 180,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_rounded,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tap to upload',
                        style: AppTheme.bodyMedium.copyWith(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (_selectedProfileImage != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _pickImage(question),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Change photo'),
            style: TextButton.styleFrom(foregroundColor: _pinkSoft),
          ),
        ],
      ],
    );
  }

  Future<void> _pickImage(_QuestionStep question) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Choose photo source',
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: _pinkSoft, size: 28),
                title: const Text('Camera',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: _pinkSoft, size: 28),
                title: const Text('Gallery',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    final pickedFile = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (pickedFile == null || !mounted) return;

    setState(() {
      _selectedProfileImage = File(pickedFile.path);
      _answers[question.id] = <String>{pickedFile.path};
    });
  }

  Widget _buildNumberInput(_QuestionStep question) {
    final controller = _numberControllers.putIfAbsent(
      question.id,
      () => TextEditingController(),
    );
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      maxLength: question.maxLength > 0 ? question.maxLength : null,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        hintText: question.maxLength == 4 ? 'e.g. 1995' : 'Enter number',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
        counterStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _pink.withValues(alpha: 0.18)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _pink.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _pink, width: 1.4),
        ),
      ),
      onChanged: (value) {
        setState(() {
          if (value.trim().isNotEmpty) {
            _answers[question.id] = <String>{value.trim()};
          } else {
            _answers.remove(question.id);
          }
        });
      },
    );
  }

  Widget _buildTextInput(_QuestionStep question) {
    final controller = _numberControllers.putIfAbsent(
      question.id,
      () => TextEditingController(),
    );
    return TextField(
      controller: controller,
      keyboardType: TextInputType.name,
      textCapitalization: TextCapitalization.words,
      maxLength: question.maxLength > 0 ? question.maxLength : null,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: 'Enter your full name',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
        counterText: '',
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _pink.withValues(alpha: 0.18)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _pink.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _pink, width: 1.4),
        ),
      ),
      onChanged: (value) {
        setState(() {
          if (value.trim().isNotEmpty) {
            _answers[question.id] = <String>{value.trim()};
          } else {
            _answers.remove(question.id);
          }
        });
      },
    );
  }

  Widget _buildMultilineTextInput(_QuestionStep question) {
    final controller = _numberControllers.putIfAbsent(question.id, () {
      final existing = _answers[question.id];
      return TextEditingController(
        text: existing != null && existing.isNotEmpty ? existing.first : '',
      );
    });
    final hasAnswer = (_answers[question.id] ?? <String>{}).isNotEmpty;

    const taglineExamples = [
      '"Sober, radiant, unapologetic."',
      '"Here for the real ones."',
      '"Recovery gave me my sparkle back."',
      '"Healing never looked this good."',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 3,
          minLines: 2,
          maxLength: question.maxLength > 0 ? question.maxLength : null,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Write something that captures your vibe\u2026',
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 16,
            ),
            counterStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
            ),
            filled: true,
            fillColor: _surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide:
                  BorderSide(color: const Color(0xFFB84BF4).withValues(alpha: 0.35)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide:
                  BorderSide(color: const Color(0xFFB84BF4).withValues(alpha: 0.35)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFB84BF4), width: 1.4),
            ),
          ),
          onChanged: (value) {
            setState(() {
              if (value.trim().isNotEmpty) {
                _answers[question.id] = <String>{value.trim()};
              } else {
                _answers.remove(question.id);
              }
            });
          },
        ),
        const SizedBox(height: 14),
        Text(
          'Examples:',
          style: AppTheme.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.5),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        ...taglineExamples.map(
          (example) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              example,
              style: AppTheme.bodyMedium.copyWith(
                color: _pinkSoft.withValues(alpha: 0.7),
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildGradientButton(
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: _handleNext,
          enabled: hasAnswer,
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    final hideNext = _currentStep == _referralStepIndex;
    final isNextEnabled = _canAdvanceFromCurrentStep;
    final hideBack = _currentStep <= _introStepIndex;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0D18).withValues(alpha: 0.98),
        border:
            const Border(top: BorderSide(color: Color(0xFF2C2A3D))),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: hideBack ? 0 : 1,
            child: IgnorePointer(
              ignoring: hideBack,
              child: _buildCircleButton(
                icon: Icons.arrow_back_rounded,
                onTap: _handleBack,
              ),
            ),
          ),
          const Spacer(),
          Opacity(
            opacity: hideNext ? 0 : 1,
            child: IgnorePointer(
              ignoring: hideNext,
              child: _buildGradientCircleButton(
                icon: Icons.arrow_forward_rounded,
                onTap: isNextEnabled ? _handleNext : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback? onTap,
    Color backgroundColor = _surface,
    Color iconColor = Colors.white,
  }) {
    return Material(
      color: backgroundColor,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: 54,
          width: 54,
          child: Icon(icon, color: iconColor),
        ),
      ),
    );
  }

  Widget _buildGradientCircleButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        width: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  bool get _canAdvanceFromCurrentStep {
    if (_currentStep == _introStepIndex) {
      return true;
    }
    if (_currentStep == _stateStepIndex) {
      return _selectedState != null;
    }
    if (_currentStep == _cityStepIndex) {
      return _selectedCity != null;
    }
    if (_isQuestionStep(_currentStep)) {
      return (_answers[_questionForStep(_currentStep).id] ?? <String>{})
          .isNotEmpty;
    }
    return false;
  }

  bool _isQuestionStep(int step) {
    return step >= _firstQuestionStepIndex && step < _referralStepIndex;
  }

  _QuestionStep _questionForStep(int step) {
    return _questionSteps[step - _firstQuestionStepIndex];
  }

  void _handleBack() {
    if (_currentStep == _introStepIndex) {
      Navigator.of(context).maybePop();
      return;
    }

    setState(() {
      _currentStep -= 1;
    });
  }

  void _handleNext() {
    if (!_canAdvanceFromCurrentStep) {
      return;
    }

    setState(() {
      _currentStep += 1;
    });
  }

  void _handleStateSelected(String state) {
    setState(() {
      _selectedState = state;
      _selectedCity = null;
    });
  }

  void _handleCitySelected(String city) {
    setState(() {
      _selectedCity = city;
    });
  }

  void _handleQuestionOptionTap(_QuestionStep question, String option) {
    if (question.allowsMultiple) {
      setState(() {
        final selectedAnswers = _answers.putIfAbsent(
          question.id,
          () => <String>{},
        );
        if (selectedAnswers.contains(option)) {
          selectedAnswers.remove(option);
        } else {
          selectedAnswers.add(option);
        }
      });
      return;
    }

    setState(() {
      _answers[question.id] = <String>{option};
    });
    _scheduleAdvance(_currentStep);
  }

  Future<void> _handleDateQuestionTap(_QuestionStep question) async {
    final currentValue = _answers[question.id];
    final initialDate = _parseStoredDate(
      currentValue == null || currentValue.isEmpty ? null : currentValue.first,
    );
    final now = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _pink,
              onPrimary: Colors.white,
              surface: _surface,
              onSurface: Colors.white,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    setState(() {
      _answers[question.id] = <String>{_formatDateForStorage(selectedDate)};
    });
    _scheduleAdvance(_currentStep);
  }

  void _scheduleAdvance(int expectedStep) {
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (!mounted || _currentStep != expectedStep) {
        return;
      }
      _handleNext();
    });
  }

  Future<void> _loadQuestionSteps() async {
    setState(() {
      _isLoadingQuestions = true;
      _questionLoadError = null;
    });

    try {
      final payloads = await Future.wait([
        rootBundle.loadString(_questionsAssetPath),
        rootBundle.loadString(_matchRatingsAssetPath),
      ]);
      final decodedQuestions = jsonDecode(payloads[0]);
      final decodedMatchRatings = jsonDecode(payloads[1]);
      if (decodedQuestions is! List) {
        throw const FormatException('Expected a list of onboarding questions.');
      }
      if (decodedMatchRatings is! List) {
        throw const FormatException('Expected a list of match rating rules.');
      }

      final questionSteps = decodedQuestions
          .whereType<Map<String, dynamic>>()
          .map(_QuestionStep.fromJson)
          .toList();
      final matchRatingRules = decodedMatchRatings
          .whereType<Map<String, dynamic>>()
          .map(_MatchRatingRule.fromJson)
          .toList();

      if (!mounted) return;

      setState(() {
        _questionSteps = questionSteps;
        _matchRatingRules = matchRatingRules;
        _isLoadingQuestions = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _questionLoadError = error.toString();
        _isLoadingQuestions = false;
      });
    }
  }

  Future<void> _submitWaitlist() async {
    if (_selectedState == null || _selectedCity == null || _isSubmitting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Submit onboarding',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Save your sober dating waitlist entry for $_selectedCity, $_selectedState?',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.76)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _pink,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final firestore = FirebaseFirestore.instance;
      final waitlistRef = firestore.collection('dating_waitlist_sober_dating').doc(user.uid);
      final statsRef = firestore
          .collection('dating_waitlist_stats')
          .doc(_buildStatsDocId(_selectedState!, _selectedCity!));
      final submittedAnswers = _buildAnswersPayload();
      // Avoid querying the whole dating waitlist during signup.
      // Some deployed Firestore rules allow the user's own waitlist doc write
      // but deny broad collection reads, which causes noisy permission errors
      // and blocks this submit flow from staying clean.
      final matchedUsers = const <Map<String, dynamic>>[];
      final referredBy = _referralController.text.trim().isEmpty
          ? null
          : _referralController.text.trim().toUpperCase();
      final referralCode = _generatedReferralCode ?? _buildReferralCode(user);

      // Upload profile photo if selected
      String? profilePhotoUrl;
      if (_selectedProfileImage != null) {
        final storagePath =
            'dating_photos/sober_dating/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = FirebaseStorage.instance.ref(storagePath);
        await ref.putFile(_selectedProfileImage!);
        profilePhotoUrl = await ref.getDownloadURL();

        // Also save to profile_photos storage
        final profileRef =
            FirebaseStorage.instance.ref('profile_photos/${user.uid}.jpg');
        await profileRef.putFile(_selectedProfileImage!);
      }

      final fullName =
          (_answers['full_name'] ?? <String>{}).firstOrNull ?? '';
      final tagLine =
          (_answers['tagline'] ?? <String>{}).firstOrNull ?? '';

      final waitlistData = <String, dynamic>{
        'city': _selectedCity,
        'state': _selectedState,
        'userId': user.uid,
        'timestamp': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'referralCode': referralCode,
        'referredBy': referredBy,
        'answers': submittedAnswers,
        'matched_users': matchedUsers,
      };

      if (fullName.isNotEmpty) waitlistData['fullName'] = fullName;
      if (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty) {
        waitlistData['profilePhotoUrl'] = profilePhotoUrl;
      }
      if (tagLine.isNotEmpty) waitlistData['tagLine'] = tagLine;

      await waitlistRef.set(waitlistData, SetOptions(merge: true));

      // Increment stats then read back to get the actual count.
      await statsRef.set({
        'city': _selectedCity,
        'state': _selectedState,
        'soberMatchCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final statsSnap = await statsRef.get();
      final fetchedCount =
          (statsSnap.data()?['soberMatchCount'] as num?)?.toInt() ?? 0;

      if (!mounted) {
        return;
      }

      setState(() {
        _generatedReferralCode = referralCode;
        _soberMatchCount = fetchedCount;
        _isSubmitting = false;
      });

      setState(() {
        _currentStep = _waitingStepIndex;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _pinkDark,
          content: Text('Unable to submit onboarding: $error'),
        ),
      );
    }
  }

  List<Map<String, dynamic>> _buildAnswersPayload() {
    return _questionSteps
        .where((question) =>
            question.inputType != _QuestionInputType.imagePicker &&
            (_answers[question.id] ?? <String>{}).isNotEmpty)
        .map(
          (question) => <String, dynamic>{
            'questionId': question.id,
            'icon': question.icon,
            'display_name': question.displayName,
            'questionAnswers': (_answers[question.id] ?? <String>{}).toList(),
          },
        )
        .toList();
  }

  Future<List<Map<String, dynamic>>> _buildMatchedUsers({
    required FirebaseFirestore firestore,
    required String currentUserId,
    required String state,
    required String city,
    required List<Map<String, dynamic>> submittedAnswers,
  }) async {
    // Matching is intentionally disabled during client-side onboarding.
    // The previous implementation queried `dating_waitlist` by state, which
    // fails under the currently deployed Firestore permissions and blocks save.
    return const <Map<String, dynamic>>[];
  }

  Map<String, _StoredAnswer> _buildAnswerLookup(
    List<Map<String, dynamic>> answers,
  ) {
    final lookup = <String, _StoredAnswer>{};

    for (final answer in answers) {
      final questionId = answer['questionId']?.toString() ?? '';
      if (questionId.isEmpty) {
        continue;
      }

      _QuestionStep? question;
      for (final item in _questionSteps) {
        if (item.id == questionId) {
          question = item;
          break;
        }
      }
      lookup[questionId] = _StoredAnswer(
        questionId: questionId,
        icon: answer['icon']?.toString() ?? question?.icon ?? '',
        displayName:
            answer['display_name']?.toString() ?? question?.displayName ?? '',
        answers:
            (answer['questionAnswers'] as List<dynamic>? ?? const <dynamic>[])
                .map((item) => item.toString())
                .where((item) => item.isNotEmpty)
                .toList(),
      );
    }

    return lookup;
  }

  _MatchComputationResult _compareAnswers({
    required Map<String, _StoredAnswer> submittedLookup,
    required Map<String, _StoredAnswer> candidateLookup,
  }) {
    var matchedCount = 0;
    final whyYouMatch = <String>[];

    for (final question in _questionSteps) {
      final submitted = submittedLookup[question.id];
      final candidate = candidateLookup[question.id];
      if (submitted == null || candidate == null) {
        continue;
      }

      final sharedAnswers = submitted.answers
          .where((answer) => candidate.answers.contains(answer))
          .toSet()
          .toList();
      if (sharedAnswers.isEmpty) {
        continue;
      }

      matchedCount += 1;
      final icon = submitted.icon.isNotEmpty ? '${submitted.icon} ' : '';
      final displayName = submitted.displayName.isNotEmpty
          ? submitted.displayName
          : question.displayName;
      whyYouMatch.add('$icon$displayName: ${sharedAnswers.join(', ')}');
    }

    final totalQuestions = _questionSteps.isEmpty ? 1 : _questionSteps.length;
    final matchRating = ((matchedCount / totalQuestions) * 100).round().clamp(
      0,
      100,
    );

    return _MatchComputationResult(
      matchRating: matchRating,
      whyYouMatch: whyYouMatch,
    );
  }

  String _matchDescriptionForRating(int rating) {
    for (final rule in _matchRatingRules) {
      if (rule.contains(rating)) {
        return rule.description;
      }
    }

    return 'not match';
  }

  DateTime? _parseStoredDate(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }

    return DateTime.tryParse(value);
  }

  String _formatDateForStorage(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String _formatDateForDisplay(String? value) {
    final date = _parseStoredDate(value);
    if (date == null) {
      return value ?? '';
    }

    const months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _buildStatsDocId(String state, String city) {
    String normalize(String value) {
      return value
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'_+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
    }

    return '${normalize(state)}_${normalize(city)}';
  }

  String _buildReferralCode(User user) {
    String compactCode(String? value) {
      final compact = (value ?? 'XX').replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
      if (compact.isEmpty) {
        return 'XX';
      }
      if (compact.length == 1) {
        return '${compact.toUpperCase()}X';
      }
      return compact.substring(0, 2).toUpperCase();
    }

    return 'SD-${compactCode(_selectedState)}${compactCode(_selectedCity)}-${user.uid.substring(0, 4).toUpperCase()}';
  }

  Future<void> _showReferralCodeModal() async {
    final referralCode = _generatedReferralCode;
    if (referralCode == null || referralCode.isEmpty) {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Your referral code',
            style: TextStyle(color: Colors.white),
          ),
          content: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _pink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _pink.withValues(alpha: 0.22)),
            ),
            child: Text(
              referralCode,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
}

class _QuestionStep {
  const _QuestionStep({
    required this.id,
    required this.question,
    required this.icon,
    required this.displayName,
    required this.description,
    required this.options,
    this.inputType = _QuestionInputType.singleSelect,
    this.allowsMultiple = false,
    this.maxLength = 0,
  });

  final String id;
  final String question;
  final String icon;
  final String displayName;
  final String description;
  final List<String> options;
  final _QuestionInputType inputType;
  final bool allowsMultiple;
  final int maxLength;

  bool get isDatePicker => inputType == _QuestionInputType.datePicker;
  bool get isNumberInput => inputType == _QuestionInputType.numberInput;
  bool get isTextInput => inputType == _QuestionInputType.textInput;

  factory _QuestionStep.fromJson(Map<String, dynamic> json) => _QuestionStep(
    id: json['id']?.toString() ?? '',
    question: json['question']?.toString() ?? '',
    icon: json['icon']?.toString() ?? '',
    displayName: _displayNameFromJson(json),
    description: json['description']?.toString() ?? '',
    options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
        .map((option) => option.toString())
        .toList(),
    inputType: _questionInputTypeFromJson(json['input_type']?.toString()),
    allowsMultiple: json['allowsMultiple'] == true,
    maxLength: int.tryParse(json['max_length']?.toString() ?? '') ?? 0,
  );

  static String _displayNameFromJson(Map<String, dynamic> json) {
    final provided = json['display_name']?.toString().trim();
    if (provided != null && provided.isNotEmpty) {
      return provided;
    }

    return _statementFromQuestion(json['question']?.toString() ?? '');
  }

  static String _statementFromQuestion(String question) {
    final trimmed = question.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    final withoutQuestionMark = trimmed.replaceAll(RegExp(r'\?+$'), '').trim();
    if (withoutQuestionMark.isEmpty) {
      return trimmed;
    }

    return withoutQuestionMark[0].toUpperCase() +
        withoutQuestionMark.substring(1);
  }

  static _QuestionInputType _questionInputTypeFromJson(String? value) {
    switch (value) {
      case 'datepicker':
        return _QuestionInputType.datePicker;
      case 'number_input':
        return _QuestionInputType.numberInput;
      case 'text_input':
        return _QuestionInputType.textInput;
      case 'image_picker':
        return _QuestionInputType.imagePicker;
      case 'multiline_text_input':
        return _QuestionInputType.multilineTextInput;
      case 'single_select':
      case null:
      default:
        return _QuestionInputType.singleSelect;
    }
  }
}

enum _QuestionInputType { singleSelect, datePicker, numberInput, textInput, imagePicker, multilineTextInput }

class _MatchRatingRule {
  const _MatchRatingRule({
    required this.min,
    required this.max,
    required this.description,
  });

  factory _MatchRatingRule.fromJson(Map<String, dynamic> json) =>
      _MatchRatingRule(
        min: (json['min'] as num?)?.toInt() ?? 0,
        max: (json['max'] as num?)?.toInt() ?? 0,
        description: json['description']?.toString() ?? '',
      );

  final int min;
  final int max;
  final String description;

  bool contains(int value) => value >= min && value <= max;
}

class _StoredAnswer {
  const _StoredAnswer({
    required this.questionId,
    required this.icon,
    required this.displayName,
    required this.answers,
  });

  final String questionId;
  final String icon;
  final String displayName;
  final List<String> answers;
}

class _MatchComputationResult {
  const _MatchComputationResult({
    required this.matchRating,
    required this.whyYouMatch,
  });

  final int matchRating;
  final List<String> whyYouMatch;
}







