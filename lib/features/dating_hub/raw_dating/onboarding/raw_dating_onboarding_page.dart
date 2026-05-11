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
import '../active_raw_dating/active_raw_dating_page.dart';
import '../services/raw_dating_service.dart';

class RawDatingOnboardingPage extends StatefulWidget {
  const RawDatingOnboardingPage({super.key});

  @override
  State<RawDatingOnboardingPage> createState() =>
      _RawDatingOnboardingPageState();
}

class _RawDatingOnboardingPageState extends State<RawDatingOnboardingPage> {
  static const String _questionsAssetPath =
      'lib/features/dating_hub/raw_dating/onboarding/raw_dating_onboarding_questions.json';
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFCA5A5);
  static const Color _redDark = Color(0xFF991B1B);
  static const Color _surface = Color(0xFF18181B);
  static const Color _surfaceBorder = Color(0xFF3F3F46);
  static const int _unlockThreshold = 500;

  static const List<String> _taglineExamples = [
    '"Sober, bold, unapologetic."',
    '"Here for the real ones."',
    '"Recovery gave me my edge back."',
    '"Healing never looked this good."',
  ];

  final RawDatingService _service = RawDatingService();
  final Map<String, Set<String>> _answers = <String, Set<String>>{};
  final Map<String, TextEditingController> _textControllers =
      <String, TextEditingController>{};
  final TextEditingController _referralController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  File? _selectedProfileImage;

  List<_RawQuestionStep> _questionSteps = const <_RawQuestionStep>[];
  bool _isLoading = true;
  String? _loadError;
  bool _isSubmitting = false;
  int _currentStep = 0;
  String? _selectedState;
  String? _selectedCity;
  int _rawRecoveryCount = 0;

  // Steps: 0=intro, 1=state, 2=city, 3..N=questions, N+1=referral, N+2=submit, N+3=waiting
  int get _introStepIndex => 0;
  int get _stateStepIndex => 1;
  int get _cityStepIndex => 2;
  int get _firstQuestionStepIndex => 3;
  int get _referralStepIndex => _firstQuestionStepIndex + _questionSteps.length;
  int get _submitStepIndex => _referralStepIndex + 1;
  int get _waitingStepIndex => _submitStepIndex + 1;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _referralController.dispose();
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF991B1B), Color(0xFF7F1D1D), Color(0xFF1C1917)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.35, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey<int>(_currentStep),
                    child: _buildBody(),
                  ),
                ),
              ),
              if (!_isLoading &&
                  _loadError == null &&
                  _currentStep != _introStepIndex &&
                  _currentStep != _submitStepIndex &&
                  _currentStep != _waitingStepIndex)
                _buildBottomNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Body ──────────────────────────────────────────────────────────

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _redSoft));
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _buildCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Unable to load raw recovery onboarding.',
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  _loadError ?? '',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadQuestions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        if (_currentStep != _introStepIndex)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: _buildRecurringHeader(),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              _currentStep == _introStepIndex ? 20 : 8,
              20,
              16,
            ),
            child: _currentStep == _introStepIndex
                ? Center(child: _buildIntroStep())
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_currentStep == _stateStepIndex) _buildStateStep(),
                        if (_currentStep == _cityStepIndex) _buildCityStep(),
                        if (_isQuestionStep(_currentStep))
                          _buildQuestionStep(),
                        if (_currentStep == _referralStepIndex)
                          _buildReferralStep(),
                        if (_currentStep == _submitStepIndex)
                          _buildSubmitStep(),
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

  // ─── Intro ─────────────────────────────────────────────────────────

  Widget _buildIntroStep() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _redDark.withValues(alpha: 0.55),
            _red.withValues(alpha: 0.22),
            AppTheme.surfaceColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.45, 1.0],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _red.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: _red.withValues(alpha: 0.18),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 90,
            width: 90,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _redDark.withValues(alpha: 0.4),
                  _red.withValues(alpha: 0.2),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(color: _red.withValues(alpha: 0.4)),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: _redSoft,
              size: 50,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'RAW Recovery',
            style: AppTheme.headingLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Text(
            'Direct chemistry. Clear consent. Real boundaries.',
            style: AppTheme.bodyLarge.copyWith(
              color: _redSoft,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Set what you want, what you are into, and what is a hard no before anyone reaches out.',
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => setState(() => _currentStep = _stateStepIndex),
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 4,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.local_fire_department_rounded, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Get Into RAW Recovery',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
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

  // ─── Recurring header ──────────────────────────────────────────────

  Widget _buildRecurringHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF991B1B), Color(0xFFDC2626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _red.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RAW Recovery',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Set your boundaries before connecting',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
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

  // ─── State / City ──────────────────────────────────────────────────

  Widget _buildStateStep() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose your state',
            style: AppTheme.headingMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'We use your location to group waitlist demand by region.',
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 18),
          ...UsStates.all.map(
            (state) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildSelectableTile(
                label: state,
                isSelected: _selectedState == state,
                onTap: () {
                  setState(() {
                    _selectedState = state;
                    _selectedCity = null;
                  });
                  _scheduleAdvance(_stateStepIndex);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityStep() {
    final cities = UsCities.getCitiesForState(_selectedState ?? '');
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose your city',
            style: AppTheme.headingMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _selectedState == null
                ? 'Select a state first.'
                : 'This is where your waitlist count will be tracked.',
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 18),
          ...cities.map(
            (city) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildSelectableTile(
                label: city,
                isSelected: _selectedCity == city,
                onTap: () {
                  setState(() => _selectedCity = city);
                  _scheduleAdvance(_cityStepIndex);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Question step ─────────────────────────────────────────────────

  Widget _buildQuestionStep() {
    final question = _questionSteps[_currentStep - _firstQuestionStepIndex];
    final answers = _answers[question.id] ?? <String>{};

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (question.icon.isNotEmpty) ...[
                Text(question.icon, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  question.question,
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.description,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          if (question.allowsMultiple) ...[
            const SizedBox(height: 10),
            Text(
              'Multiple choice',
              style: AppTheme.caption.copyWith(
                color: _redSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (question.inputType == 'image_picker')
            Center(child: _buildImagePicker(question))
          else if (question.inputType == 'multiline_text_input')
            _buildMultilineTextInput(question)
          else if (question.inputType == 'text_input')
            _buildTextInput(question)
          else if (question.inputType == 'number_input')
            _buildNumberInput(question)
          else if (question.inputType == 'datepicker')
            _buildDatePickerCard(
              selectedValue: answers.isEmpty ? null : answers.first,
              onTap: () => _handleDateQuestionTap(question),
            )
          else
            ...question.options.map(
              (option) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildSelectableTile(
                  label: option,
                  isSelected: answers.contains(option),
                  onTap: () => _handleQuestionOptionTap(question, option),
                  trailingIcon: question.allowsMultiple
                      ? (answers.contains(option)
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded)
                      : (answers.contains(option)
                            ? Icons.check_circle_rounded
                            : Icons.arrow_forward_ios_rounded),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Image picker ──────────────────────────────────────────────────

  Widget _buildImagePicker(_RawQuestionStep question) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _showImageSourcePicker(question),
          child: Container(
            height: 180,
            width: 180,
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _selectedProfileImage != null ? _red : _surfaceBorder,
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
            onPressed: () => _showImageSourcePicker(question),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Change photo'),
            style: TextButton.styleFrom(foregroundColor: _redSoft),
          ),
        ],
      ],
    );
  }

  Future<void> _showImageSourcePicker(_RawQuestionStep question) async {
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
                    color: _redSoft, size: 28),
                title: const Text('Camera',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: _redSoft, size: 28),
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

  // ─── Multiline text input (tagline) ────────────────────────────────

  Widget _buildMultilineTextInput(_RawQuestionStep question) {
    final controller = _textControllers.putIfAbsent(question.id, () {
      final existing = _answers[question.id];
      final c = TextEditingController(
        text: existing != null && existing.isNotEmpty ? existing.first : '',
      );
      c.addListener(() {
        final value = c.text.trim();
        setState(() {
          if (value.isNotEmpty) {
            _answers[question.id] = <String>{value};
          } else {
            _answers.remove(question.id);
          }
        });
      });
      return c;
    });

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
            hintText: 'Write something that captures your vibe…',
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
              borderSide: BorderSide(color: _red.withValues(alpha: 0.18)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: _red.withValues(alpha: 0.18)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: _red, width: 1.4),
            ),
          ),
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
        ..._taglineExamples.map(
          (example) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              example,
              style: AppTheme.bodyMedium.copyWith(
                color: _redSoft.withValues(alpha: 0.7),
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Text / Number inputs ──────────────────────────────────────────

  Widget _buildTextInput(_RawQuestionStep question) {
    final controller = _textControllers.putIfAbsent(question.id, () {
      final existing = _answers[question.id];
      final c = TextEditingController(
        text: existing != null && existing.isNotEmpty ? existing.first : '',
      );
      c.addListener(() {
        final value = c.text.trim();
        setState(() {
          if (value.isNotEmpty) {
            _answers[question.id] = <String>{value};
          } else {
            _answers.remove(question.id);
          }
        });
      });
      return c;
    });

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
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.3),
          fontSize: 18,
          fontWeight: FontWeight.w400,
        ),
        counterText: '',
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _red.withValues(alpha: 0.18)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _red.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _red, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildNumberInput(_RawQuestionStep question) {
    final controller = _textControllers.putIfAbsent(question.id, () {
      final existing = _answers[question.id];
      final c = TextEditingController(
        text: existing != null && existing.isNotEmpty ? existing.first : '',
      );
      c.addListener(() {
        final value = c.text.trim();
        setState(() {
          if (value.isNotEmpty) {
            _answers[question.id] = <String>{value};
          } else {
            _answers.remove(question.id);
          }
        });
      });
      return c;
    });

    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      maxLength: question.maxLength > 0 ? question.maxLength : null,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: 4,
      ),
      textAlign: TextAlign.center,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText: 'e.g. 1990',
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.3),
          fontSize: 22,
          fontWeight: FontWeight.w400,
        ),
        counterText: '',
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _red.withValues(alpha: 0.18)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _red.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _red, width: 1.4),
        ),
      ),
    );
  }

  // ─── Date picker ───────────────────────────────────────────────────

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
          color: hasSelection ? _red.withValues(alpha: 0.18) : _surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: hasSelection ? _red : _surfaceBorder,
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
                        ? 'Tap to change your date of birth.'
                        : 'Open the date picker to choose your date of birth.',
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
                  ? _redSoft
                  : Colors.white.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDateQuestionTap(_RawQuestionStep question) async {
    final currentValue = _answers[question.id];
    final initialDate = _parseStoredDate(
      currentValue == null || currentValue.isEmpty ? null : currentValue.first,
    );
    final now = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate ?? DateTime(now.year - 25),
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _red,
              onPrimary: Colors.white,
              surface: _surface,
              onSurface: Colors.white,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (selectedDate == null || !mounted) return;

    setState(() {
      _answers[question.id] = <String>{_formatDateForStorage(selectedDate)};
    });
    _scheduleAdvance(_currentStep);
  }

  // ─── Referral step ─────────────────────────────────────────────────

  Widget _buildReferralStep() {
    return _buildCard(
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
                  color: _red.withValues(alpha: 0.18),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(
                  color: _red.withValues(alpha: 0.18),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: _red, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Submit step ───────────────────────────────────────────────────

  Widget _buildSubmitStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Review your setup',
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your boundaries, preferences, and consent settings can be updated later in the app.',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ..._questionSteps
                  .where((q) => q.inputType != 'image_picker')
                  .map((question) {
                final values =
                    (_answers[question.id] ?? <String>{}).toList();
                if (values.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(question.icon),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${question.displayName}: ${values.join(', ')}',
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.86),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (_selectedProfileImage != null) ...[
                Row(
                  children: [
                    const Text('📸'),
                    const SizedBox(width: 10),
                    Text(
                      'Profile photo: Selected',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: _red,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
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
                  'Enter RAW Recovery',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
        ),
      ],
    );
  }

  // ─── Bottom navigation (no dots, just left/right arrows) ──────────

  Widget _buildBottomNavigation() {
    final hideNext = _currentStep == _submitStepIndex ||
        _currentStep == _referralStepIndex;
    final hideBack = _currentStep <= _introStepIndex;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1917).withValues(alpha: 0.98),
        border: Border(top: BorderSide(color: _red.withValues(alpha: 0.15))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          if (_currentStep == _referralStepIndex)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ElevatedButton(
                  onPressed: () =>
                      setState(() => _currentStep = _submitStepIndex),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          Opacity(
            opacity: hideNext ? 0 : 1,
            child: IgnorePointer(
              ignoring: hideNext,
              child: _buildCircleButton(
                icon: Icons.arrow_forward_rounded,
                onTap: _canAdvance ? _handleNext : null,
                backgroundColor: _canAdvance
                    ? _red
                    : Colors.white.withValues(alpha: 0.08),
                iconColor: _canAdvance
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.34),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Shared widgets ────────────────────────────────────────────────

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _red.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: _red.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          const BoxShadow(
            color: Color.fromRGBO(6, 8, 18, 0.28),
            blurRadius: 20,
            offset: Offset(0, 10),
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
    IconData? trailingIcon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: isSelected ? _red.withValues(alpha: 0.16) : _surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _red : _surfaceBorder,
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
              trailingIcon ?? Icons.arrow_forward_ios_rounded,
              size: 18,
              color: isSelected
                  ? _redSoft
                  : Colors.white.withValues(alpha: 0.35),
            ),
          ],
        ),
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

  // ─── Logic ─────────────────────────────────────────────────────────

  bool get _canAdvance {
    if (_currentStep == _introStepIndex) return true;
    if (_currentStep == _stateStepIndex) return _selectedState != null;
    if (_currentStep == _cityStepIndex) return _selectedCity != null;
    if (_isQuestionStep(_currentStep)) {
      return (_answers[
                  _questionSteps[_currentStep - _firstQuestionStepIndex].id] ??
              <String>{})
          .isNotEmpty;
    }
    return false;
  }

  bool _isQuestionStep(int step) {
    return step >= _firstQuestionStepIndex && step < _referralStepIndex;
  }

  void _handleBack() {
    if (_currentStep <= _introStepIndex) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _currentStep -= 1);
  }

  void _handleNext() {
    if (!_canAdvance) return;
    setState(() => _currentStep += 1);
  }

  void _handleQuestionOptionTap(_RawQuestionStep question, String option) {
    if (question.allowsMultiple) {
      setState(() {
        final selected = _answers.putIfAbsent(question.id, () => <String>{});
        if (selected.contains(option)) {
          selected.remove(option);
        } else {
          selected.add(option);
        }
      });
      return;
    }
    setState(() => _answers[question.id] = <String>{option});
    _scheduleAdvance(_currentStep);
  }

  void _scheduleAdvance(int expectedStep) {
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (!mounted || _currentStep != expectedStep) return;
      _handleNext();
    });
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final rawJson = await rootBundle.loadString(_questionsAssetPath);
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) {
        throw const FormatException('Expected a list of onboarding questions.');
      }

      final questions = decoded
          .whereType<Map<String, dynamic>>()
          .map(_RawQuestionStep.fromJson)
          .toList();

      if (!mounted) return;

      setState(() {
        _questionSteps = questions;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Upload profile photo if selected
      String? profilePhotoUrl;
      if (_selectedProfileImage != null) {
        final storagePath =
            'dating_photos/raw_dating/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = FirebaseStorage.instance.ref(storagePath);
        await ref.putFile(_selectedProfileImage!);
        profilePhotoUrl = await ref.getDownloadURL();

        final profileRef =
            FirebaseStorage.instance.ref('profile_photos/${user.uid}.jpg');
        await profileRef.putFile(_selectedProfileImage!);
      }

      final fullName =
          (_answers['full_name'] ?? <String>{}).firstOrNull ?? '';
      final tagLine =
          (_answers['tagline'] ?? <String>{}).firstOrNull ?? '';
      final referredBy = _referralController.text.trim().isEmpty
          ? null
          : _referralController.text.trim().toUpperCase();

      final answers = _buildAnswersPayload();

      await _service.submitWaitlist(
        state: _selectedState,
        city: _selectedCity,
        answers: answers,
        matchedUsers: const <Map<String, dynamic>>[],
        fullName: fullName,
        profilePhotoUrl: profilePhotoUrl,
        tagLine: tagLine,
        referredBy: referredBy,
      );

      // Read back the rawRecoveryCount for the waiting step.
      final statsDocId = _buildStatsDocId(_selectedState!, _selectedCity!);
      final statsSnap = await FirebaseFirestore.instance
          .collection('dating_waitlist_stats')
          .doc(statsDocId)
          .get();
      final fetchedCount =
          (statsSnap.data()?['rawRecoveryCount'] as num?)?.toInt() ?? 0;

      if (!mounted) return;

      setState(() {
        _rawRecoveryCount = fetchedCount;
        _currentStep = _waitingStepIndex;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _redDark,
          content: Text('Unable to join raw recovery: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  List<Map<String, dynamic>> _buildAnswersPayload() {
    return _questionSteps
        .where((question) => question.inputType != 'image_picker')
        .map((question) {
      final values = (_answers[question.id] ?? <String>{}).toList();
      return <String, dynamic>{
        'questionId': question.id,
        'icon': question.icon,
        'display_name': question.displayName,
        'questionAnswers': values,
      };
    }).toList();
  }

  // ─── Waiting step ─────────────────────────────────────────────────

  Widget _buildWaitingStep() {
    final remaining =
        (_unlockThreshold - _rawRecoveryCount).clamp(0, _unlockThreshold);

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 72,
            width: 72,
            decoration: BoxDecoration(
              color: _red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.hourglass_bottom_rounded,
              color: _redSoft,
              size: 36,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Waiting for unlock',
            style: AppTheme.headingMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'RAW Recovery unlocks when $_unlockThreshold members join from $_selectedCity, $_selectedState. Right now your city is at $_rawRecoveryCount.',
            style: AppTheme.bodyLarge.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _surfaceBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '$_rawRecoveryCount / $_unlockThreshold members',
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: (_rawRecoveryCount / _unlockThreshold).clamp(0.0, 1.0),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: const AlwaysStoppedAnimation<Color>(_red),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$remaining more members needed before the feature opens.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const ActiveRawDatingPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              'Continue to RAW Recovery',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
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

  // ─── Date helpers ──────────────────────────────────────────────────

  DateTime? _parseStoredDate(String? value) {
    if (value == null || value.isEmpty) return null;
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
    if (date == null) return value ?? '';
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

// ─── Model ─────────────────────────────────────────────────────────────

class _RawQuestionStep {
  const _RawQuestionStep({
    required this.id,
    required this.question,
    required this.icon,
    required this.displayName,
    required this.description,
    required this.options,
    required this.allowsMultiple,
    this.inputType = 'single_select',
    this.maxLength = 0,
  });

  factory _RawQuestionStep.fromJson(Map<String, dynamic> json) =>
      _RawQuestionStep(
        id: json['id']?.toString() ?? '',
        question: json['question']?.toString() ?? '',
        icon: json['icon']?.toString() ?? '',
        displayName: json['display_name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
            .map((item) => item.toString())
            .toList(),
        allowsMultiple: json['allowsMultiple'] == true,
        inputType: json['input_type']?.toString() ?? 'single_select',
        maxLength: (json['max_length'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String question;
  final String icon;
  final String displayName;
  final String description;
  final List<String> options;
  final bool allowsMultiple;
  final String inputType;
  final int maxLength;
}
