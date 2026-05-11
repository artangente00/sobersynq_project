// step_question_page.dart
// ✅ FULL FILE (includes Celion dialog widgets)
// ✅ Uses improved TextToSpeechService (flutter_tts) for Listen button
// ✅ Keeps STT (speech_to_text) as-is
// ✅ Fixes Get.back() crash in voice picker by using Navigator.pop
// ✅ Saves voice preference and syncs with ConfigService.ttsVoice

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:sober_synq/core/models/celion_models.dart';
import 'package:sober_synq/core/services/grok_service.dart';
import 'package:sober_synq/features/celion_chat/presentation/controllers/celion_chat_controller.dart';
import 'package:sober_synq/core/utils/grok_consent_helper.dart';

import 'package:sober_synq/core/services/config_service.dart';
import 'package:sober_synq/core/services/text_to_speech_service.dart';

import '../pages/step_reflection_page.dart';
import '../controllers/twelve_step_alchemy_controller.dart';
import 'all_steps_questions.dart';
import 'package:firebase_core/firebase_core.dart';

class StepQuestionPage extends StatefulWidget {
  final int stepNumber;
  final String? initialQuestionId;

  const StepQuestionPage({
    super.key,
    required this.stepNumber,
    this.initialQuestionId,
  });

  @override
  State<StepQuestionPage> createState() => _StepQuestionPageState();
}

class _StepQuestionPageState extends State<StepQuestionPage> {
  late final TwelveStepAlchemyController controller;
  late final TextEditingController _textController;

  bool get _hasAnswer => _textController.text.trim().isNotEmpty;

  late final List questions;
  int _index = 0;
  bool _loading = true;

  bool _showSaved = false;
  Timer? _savedTimer;

  // ✅ Oracle-style services
  late final ConfigService _config;
  late final TextToSpeechService _ttsService;

  // STT
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  bool _isListening = false;
  bool _speechAvailable = false;

  // UI states
  bool _isCompletingStep = false;
  bool _isSpeaking = false;

  // Voice preset: 'onyx' = male (Neural2-D), 'shimmer' = female (Neural2-F)
  String _selectedVoice = 'onyx';
  final List<String> _availableVoices = const [
    'onyx',
    'shimmer',
  ];

  String _displayVoice(String v) =>
      v.isEmpty ? v : '${v[0].toUpperCase()}${v.substring(1)}';

  CelionMode _modeFromToneValue(String? tone) {
    final value = (tone ?? '').trim().toLowerCase();
    return value == 'direct' ? CelionMode.direct : CelionMode.clinical;
  }

  @override
  void initState() {
    super.initState();

    if (Get.isRegistered<TwelveStepAlchemyController>()) {
      controller = Get.find<TwelveStepAlchemyController>();
    } else {
      controller = Get.put(TwelveStepAlchemyController());
    }

    _config = Get.isRegistered<ConfigService>()
        ? Get.find<ConfigService>()
        : Get.put(ConfigService());

    _ttsService = Get.isRegistered<TextToSpeechService>()
        ? Get.find<TextToSpeechService>()
        : Get.put(TextToSpeechService());

    _textController = TextEditingController();
    questions = getQuestionsForStep(widget.stepNumber);

    if (questions.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.back();
        Get.snackbar(
          'Coming soon',
          'Questions for Step ${widget.stepNumber} are not yet available.',
          snackPosition: SnackPosition.BOTTOM,
        );
      });
      return;
    }

    if (widget.initialQuestionId != null) {
      final idx = questions.indexWhere((q) => q.id == widget.initialQuestionId);
      if (idx != -1) _index = idx;
    }

    _loadVoicePreference();
    _initSTT();
    _loadExisting();
  }

  Future<void> _loadVoicePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cfgVoice = (_config.ttsVoice.value).trim();
      final saved = (prefs.getString('selected_voice') ?? '').trim();

      final resolved = (cfgVoice.isNotEmpty)
          ? cfgVoice
          : (saved.isNotEmpty ? saved : 'alloy');

      if (!mounted) return;
      setState(() => _selectedVoice = resolved.toLowerCase());

      if (_config.ttsVoice.value != _selectedVoice) {
        _config.ttsVoice.value = _selectedVoice;
      }
      await prefs.setString('selected_voice', _selectedVoice);
    } catch (e) {
      debugPrint('Error loading voice preference: $e');
    }
  }

  Future<void> _saveVoicePreference(String voice) async {
    try {
      final v = voice.toLowerCase().trim();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_voice', v);

      _config.ttsVoice.value = v;
    } catch (e) {
      debugPrint('Error saving voice preference: $e');
    }
  }

  Future<void> _initSTT() async {
    _speechAvailable = await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          if (!mounted) return;
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => _isListening = false);
        Get.snackbar(
          'Speech Error',
          error.errorMsg,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      },
    );
  }

  @override
  void dispose() {
    _savedTimer?.cancel();
    _textController.dispose();
    _speechToText.stop();

    _ttsService.stop().catchError((_) {});

    super.dispose();
  }

  Future<void> _safeStopTts() async {
    try {
      await _ttsService.stop();
    } catch (_) {}
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);

    final q = questions[_index];

    String? existing;
    try {
      existing = await controller.loadAnswer(
        stepNumber: widget.stepNumber,
        questionId: q.id,
        section: 'general',
      ).timeout(const Duration(seconds: 6));
    } catch (_) {
      existing = null;
    }

    if (!mounted) return;

    _textController.text = existing ?? '';
    setState(() => _loading = false);
  }

  void _onChanged(String value) {
    setState(() {});
    final q = questions[_index];

    controller.queueAutoSave(
      stepNumber: widget.stepNumber,
      questionId: q.id,
      section: 'general',
      text: value,
    );

    controller.updateResumePosition(
      stepNumber: widget.stepNumber,
      questionId: q.id,
      questionLabel: q.label,
    );

    _savedTimer?.cancel();
    _savedTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _showSaved = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        setState(() => _showSaved = false);
      });
    });
  }

  Future<void> _goTo(int newIndex) async {
    if (newIndex < 0 || newIndex >= questions.length) return;

    await _safeStopTts();
    await _speechToText.stop();

    if (!mounted) return;
    setState(() {
      _isSpeaking = false;
      _isListening = false;
      _index = newIndex;
    });

    await _loadExisting();
  }

  Future<void> _completeStep() async {
    if (_isCompletingStep) return;

    setState(() => _isCompletingStep = true);

    try {
      final q = questions[_index];

      // Save current answer first
      controller.queueAutoSave(
        stepNumber: widget.stepNumber,
        questionId: q.id,
        section: 'general',
        text: _textController.text,
      );

      // Wait a bit for auto-save to complete
      await Future.delayed(const Duration(milliseconds: 900));

      // Try to mark step complete with retry logic
      int retries = 0;
      const maxRetries = 3;
      bool success = false;

      while (retries < maxRetries && !success) {
        try {
          await controller.markStepComplete(widget.stepNumber);
          success = true;
        } catch (e) {
          retries++;
          if (retries < maxRetries) {
            debugPrint('Retry $retries of $maxRetries after error: $e');
            await Future.delayed(
              Duration(seconds: retries),
            ); // Exponential backoff
          } else {
            rethrow; // Throw on final retry
          }
        }
      }

      if (!mounted) return;

      // Navigate to reflection page
      await Get.off(
        () => const StepReflectionPage(),
        arguments: {'stepNumber': widget.stepNumber},
        transition: Transition.rightToLeft,
        duration: const Duration(milliseconds: 250),
      );

      if (!mounted) return;
      setState(() => _isCompletingStep = false);
    } on FirebaseException catch (e) {
      debugPrint('Firebase error completing step: ${e.code} - ${e.message}');
      if (!mounted) return;
      setState(() => _isCompletingStep = false);

      // User-friendly error messages based on error code
      String errorMessage;
      if (e.code == 'unavailable') {
        errorMessage =
            'Network connection issue. Please check your internet and try again.';
      } else if (e.code == 'permission-denied') {
        errorMessage = 'Permission denied. Please make sure you\'re signed in.';
      } else if (e.code == 'deadline-exceeded') {
        errorMessage = 'Request timed out. Please try again.';
      } else {
        errorMessage = 'Failed to complete step: ${e.message}';
      }

      Get.snackbar(
        'Connection Error',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withOpacity(0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
        mainButton: TextButton(
          onPressed: () {
            Get.back(); // Close snackbar
            _completeStep(); // Retry
          },
          child: const Text(
            'Retry',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error completing step: $e');
      if (!mounted) return;
      setState(() => _isCompletingStep = false);

      Get.snackbar(
        'Error',
        'Failed to complete step. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        mainButton: TextButton(
          onPressed: () {
            Get.back(); // Close snackbar
            _completeStep(); // Retry
          },
          child: const Text(
            'Retry',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
  }

  Future<void> _handleListen() async {
    if (_isSpeaking) {
      await _safeStopTts();
      if (!mounted) return;
      setState(() => _isSpeaking = false);
      return;
    }

    if (_isListening) {
      await _speechToText.stop();
      if (mounted) setState(() => _isListening = false);
    }

    final q = questions[_index];
    if (!mounted) return;
    setState(() => _isSpeaking = true);

    try {
      await _ttsService.setVoicePreset(_selectedVoice);
      await _ttsService.speak(q.prompt);
    } catch (e) {
      debugPrint('TTS Error: $e');
    } finally {
      if (mounted) setState(() => _isSpeaking = false);
    }
  }

  Future<void> _handleSpeak() async {
    if (_isListening) {
      await _speechToText.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }

    if (!_speechAvailable) {
      Get.snackbar(
        'Speech Not Available',
        'Speech recognition is not available on this device. Please check your permissions.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withOpacity(0.9),
        colorText: Colors.white,
      );
      return;
    }

    if (_isSpeaking) {
      await _safeStopTts();
      if (mounted) setState(() => _isSpeaking = false);
    }

    if (!mounted) return;
    setState(() => _isListening = true);

    await _speechToText.listen(
      onResult: _onSpeechResult,
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      localeId: 'en_US',
      listenMode: stt.ListenMode.dictation,
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;

    final recognizedText = result.recognizedWords;

    if (recognizedText.isNotEmpty) {
      final currentText = _textController.text;
      final newText = currentText.isEmpty
          ? recognizedText
          : '$currentText $recognizedText';

      _textController.text = newText;
      _textController.selection = TextSelection.fromPosition(
        TextPosition(offset: newText.length),
      );

      _onChanged(newText);
    }

    if (result.finalResult) {
      setState(() => _isListening = false);
    }
  }

  void _handleTalk() {
    final q = questions[_index];

    WidgetsBinding.instance.addPostFrameCallback((_) => maybeShowGrokConsent());

    Get.dialog(
      _CelionConversationDialog(
        questionPrompt: q.prompt,
        stepNumber: widget.stepNumber,
        currentAnswer: _textController.text,
        onInsertText: (text) {
          final currentText = _textController.text;
          final newText = currentText.isEmpty ? text : '$currentText\n\n$text';
          _textController.text = newText;
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: newText.length),
          );
          _onChanged(newText);
        },
      ),
      barrierDismissible: true,
    );
  }

  void _showVoiceSelector() {
    const toneOptions = <String>['clinical', 'direct'];
    String toneLabelFor(String v) =>
        v == 'direct' ? 'Direct Mode' : 'Clinical Mode';

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 620),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor.withOpacity(0.9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Row(
                children: [
                  const Icon(
                    Icons.settings_voice_outlined,
                    color: AppTheme.textPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Celion settings',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Voice',
                style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 6),
              Builder(
                builder: (_) {
                  final femaleVoices = {'nova', 'shimmer'};
                  final isMale = !femaleVoices.contains(
                    _selectedVoice.toLowerCase(),
                  );

                  Future<void> applyVoice(String voice) async {
                    void closeDialogOnly() {
                      if (!mounted) return;
                      final nav = Navigator.of(context, rootNavigator: true);
                      if (nav.canPop()) nav.pop();
                    }

                    if (voice == _selectedVoice) {
                      closeDialogOnly();
                      return;
                    }

                    if (_isSpeaking) {
                      await _safeStopTts();
                      if (mounted) setState(() => _isSpeaking = false);
                    }

                    if (!mounted) return;
                    setState(() => _selectedVoice = voice);
                    await _saveVoicePreference(voice);
                    await _ttsService.setVoicePreset(voice);
                    closeDialogOnly();
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(8),
                            ),
                            onTap: () => applyVoice('onyx'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isMale
                                    ? const Color(
                                        0xFF7C4DFF,
                                      ).withValues(alpha: 0.25)
                                    : Colors.transparent,
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(8),
                                ),
                                border: Border.all(
                                  color: isMale
                                      ? const Color(0xFF7C4DFF)
                                      : Colors.white.withValues(alpha: 0.15),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.man_rounded,
                                    size: 16,
                                    color: isMale
                                        ? const Color(0xFFD3DAF6)
                                        : AppTheme.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Male',
                                    style: AppTheme.caption.copyWith(
                                      color: isMale
                                          ? const Color(0xFFD3DAF6)
                                          : AppTheme.textSecondary,
                                      fontWeight: isMale
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(8),
                            ),
                            onTap: () => applyVoice('shimmer'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !isMale
                                    ? const Color(
                                        0xFF7C4DFF,
                                      ).withValues(alpha: 0.25)
                                    : Colors.transparent,
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(8),
                                ),
                                border: Border.all(
                                  color: !isMale
                                      ? const Color(0xFF7C4DFF)
                                      : Colors.white.withValues(alpha: 0.15),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.woman_rounded,
                                    size: 16,
                                    color: !isMale
                                        ? const Color(0xFFD3DAF6)
                                        : AppTheme.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Female',
                                    style: AppTheme.caption.copyWith(
                                      color: !isMale
                                          ? const Color(0xFFD3DAF6)
                                          : AppTheme.textSecondary,
                                      fontWeight: !isMale
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 2),
              Text(
                'Male maps to Onyx, Female maps to Shimmer.',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto speak responses'),
                  subtitle: const Text(
                    'Automatically play Celion replies when they arrive.',
                  ),
                  value: _config.ttsAutoplay.value,
                  activeColor: AppTheme.buttonColor,
                  onChanged: (val) => _config.saveTtsAutoplay(val),
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Passive Voice Monitoring'),
                  subtitle: const Text(
                    'Off by default. Requires explicit consent.',
                  ),
                  value: _config.passiveVoiceMonitoringEnabled.value,
                  activeColor: AppTheme.buttonColor,
                  onChanged: (val) async {
                    if (!val) {
                      await _config.savePassiveVoiceMonitoringEnabled(false);
                      return;
                    }

                    final accepted = await _showPassiveMonitoringConsent(
                      context,
                    );
                    if (accepted == true) {
                      await _config.savePassiveVoiceMonitoringConsentAccepted(
                        true,
                      );
                      await _config.savePassiveVoiceMonitoringEnabled(true);
                    } else {
                      await _config.savePassiveVoiceMonitoringEnabled(false);
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tone',
                style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 6),
              Obx(
                () => DropdownButtonFormField<String>(
                  value: toneOptions.contains(_config.celionToneMode.value)
                      ? _config.celionToneMode.value
                      : 'clinical',
                  items: toneOptions
                      .map(
                        (mode) => DropdownMenuItem<String>(
                          value: mode,
                          child: Text(toneLabelFor(mode)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    _config.saveCelionToneMode(val);
                    if (Get.isRegistered<CelionChatController>()) {
                      Get.find<CelionChatController>().setMode(
                        _modeFromToneValue(val),
                      );
                    }
                  },
                  dropdownColor: AppTheme.surfaceColor,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Obx(
                () => Text(
                  _config.celionToneMode.value == 'direct'
                      ? 'Direct Mode uses blunt, real-talk phrasing. Crisis responses stay clinical.'
                      : 'Clinical Mode uses calm, professional language.',
                  style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _showPassiveMonitoringConsent(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: const Text('Passive Voice Monitoring Consent'),
          content: const SingleChildScrollView(
            child: Text(
              'Passive Voice Monitoring listens for distress phrases to help support you. '
              'It does not store raw audio and can be turned off anytime in settings.\n\n'
              'Do you consent to enable this feature?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Decline'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('I Consent'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return const SizedBox.shrink();

    final q = questions[_index];
    final canPrev = _index > 0;
    final canNext = _index < questions.length - 1;
    final isLastQuestion = _index == questions.length - 1;

    return CustomBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: Colors.white,
            onPressed: () async {
              try {
                await _speechToText.stop();
              } catch (_) {}
              try {
                await _ttsService.stop();
              } catch (_) {}

              if (!mounted) return;

              // ✅ Close overlays/dialogs first (root navigator)
              final rootNav = Navigator.of(context, rootNavigator: true);
              if (rootNav.canPop()) {
                rootNav.pop();
                return;
              }

              // ✅ Then pop the page route if possible
              final nav = Navigator.of(context);
              if (nav.canPop()) {
                nav.pop();
                return;
              }

              // fallback
              Get.back();
            },
          ),

          title: Text(
            'Step ${widget.stepNumber}',
            style: AppTheme.headingMedium.copyWith(color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(8),
              UiScale.s(20),
              UiScale.s(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      q.label,
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: UiScale.s(12),
                      ),
                    ),
                    Text(
                      '${_index + 1} / ${questions.length}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: UiScale.s(12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  q.prompt,
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: UiScale.s(18),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                if (q.sublabel != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    q.sublabel!,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: UiScale.s(13),
                      height: 1.45,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                GestureDetector(
                  onTap: _showVoiceSelector,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.record_voice_over,
                          color: Color(0xFF7B5BFF),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Voice settings',
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 11,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _VoiceButton(
                        icon: _isSpeaking
                            ? Icons.stop_rounded
                            : Icons.volume_up_rounded,
                        label: _isSpeaking ? 'Stop' : 'Listen',
                        isActive: _isSpeaking,
                        onTap: _handleListen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _VoiceButton(
                        icon: _isListening
                            ? Icons.mic_off_rounded
                            : Icons.mic_rounded,
                        label: _isListening ? 'Listening...' : 'Speak',
                        isActive: _isListening,
                        onTap: _handleSpeak,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _VoiceButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Talk',
                        isActive: false,
                        onTap: _handleTalk,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isListening
                            ? const Color(0xFF7B5BFF)
                            : Colors.white.withOpacity(0.15),
                        width: _isListening ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _textController,
                          onChanged: _onChanged,
                          maxLines: null,
                          minLines: 10,
                          keyboardType: TextInputType.multiline,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: _isListening
                                ? 'Listening... speak now'
                                : 'Write your answer here…',
                            hintStyle: TextStyle(
                              color: _isListening
                                  ? const Color(0xFF7B5BFF)
                                  : Colors.white.withOpacity(0.4),
                            ),
                          ),
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white,
                            fontSize: 12.0,
                            height: 1.45,
                          ),
                        ),
                        if (_isListening)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              children: [
                                const _PulsingDot(),
                                const SizedBox(width: 8),
                                Text(
                                  'Listening for your voice...',
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontSize: 12,
                                    color: const Color(0xFF7B5BFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 8),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: _showSaved ? 1.0 : 0.0,
                  child: Text(
                    '✓ Saved automatically',
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 12,
                      color: const Color(0xFF4ADE80),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: canPrev ? () => _goTo(_index - 1) : null,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withOpacity(
                          canPrev ? 0.95 : 0.35,
                        ),
                      ),
                      child: const Text('← Previous'),
                    ),
                    Text(
                      'Step ${widget.stepNumber} • ${_index + 1}/${questions.length}',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    if (isLastQuestion)
                      ElevatedButton(
                        onPressed: (_hasAnswer && !_isCompletingStep)
                            ? _completeStep
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4ADE80),
                          disabledBackgroundColor: const Color(
                            0xFF4ADE80,
                          ).withOpacity(0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        child: _isCompletingStep
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Text(
                                'Complete Step ✓',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                      )
                    else
                      ElevatedButton(
                        onPressed: (canNext && _hasAnswer)
                            ? () => _goTo(_index + 1)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7B5BFF),
                          disabledBackgroundColor: const Color(
                            0xFF7B5BFF,
                          ).withOpacity(0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Next →',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =======================
// UI Widgets
// =======================

class _VoiceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _VoiceButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF7B5BFF).withOpacity(0.2)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? const Color(0xFF7B5BFF)
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isActive ? const Color(0xFF7B5BFF) : Colors.white,
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12,
                color: isActive
                    ? const Color(0xFF7B5BFF)
                    : Colors.white.withOpacity(0.85),
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_controller),
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFF7B5BFF),
        ),
      ),
    );
  }
}

// =======================
// Celion Conversation Dialog (FULL)
// =======================

class _CelionConversationDialog extends StatefulWidget {
  final String questionPrompt;
  final int stepNumber;
  final String currentAnswer;
  final Function(String) onInsertText;

  const _CelionConversationDialog({
    required this.questionPrompt,
    required this.stepNumber,
    required this.currentAnswer,
    required this.onInsertText,
  });

  @override
  State<_CelionConversationDialog> createState() =>
      _CelionConversationDialogState();
}

class _CelionConversationDialogState extends State<_CelionConversationDialog> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _messagesScrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;
  late final GrokService _grokService;

  static const String _offTopicReply =
      "I'm Celion — I'm here specifically to support your recovery journey. That question falls outside what I'm built for, but if something's going on with you today, I'm here for that.";

  @override
  void initState() {
    super.initState();
    _grokService = Get.find<GrokService>();
    _messages.add(
      _ChatMessage(
        isUser: false,
        text:
            "Hello, dear one. I'm Celion — here to walk with you through recovery, one moment at a time.\n\n"
            "We're on Step ${widget.stepNumber}. Take your time with this question — share what's true for you, and we'll explore it together.",
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _messageController.dispose();
    _messagesScrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_messagesScrollController.hasClients) return;
    final maxExtent = _messagesScrollController.position.maxScrollExtent;
    _messagesScrollController.animateTo(
      maxExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  CelionMode _celionToneMode() {
    if (Get.isRegistered<CelionChatController>()) {
      return Get.find<CelionChatController>().activeMode.value;
    }
    if (Get.isRegistered<ConfigService>()) {
      final tone = Get.find<ConfigService>().celionToneMode.value;
      return tone.trim().toLowerCase() == 'direct'
          ? CelionMode.direct
          : CelionMode.clinical;
    }
    return CelionMode.clinical;
  }

  List<Map<String, dynamic>> _buildStepQuestionConversationHistory() {
    if (_messages.length <= 1) return [];
    final withoutLast = _messages.sublist(0, _messages.length - 1);
    const max = 20;
    final window = withoutLast.length > max
        ? withoutLast.sublist(withoutLast.length - max)
        : withoutLast;
    return window
        .map(
          (m) => {
            'role': m.isUser ? 'user' : 'assistant',
            'content': m.text,
          },
        )
        .toList();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isTyping) return;

    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: text));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    _messageController.clear();

    if (CelionGuardrails.isOffTopic(text)) {
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: _offTopicReply));
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      return;
    }

    setState(() => _isTyping = true);

    if (!_grokService.isInitialized) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          _ChatMessage(
            isUser: false,
            text:
                'Celion is not configured yet. Please check your API key in settings.',
          ),
        );
      });
      return;
    }

    final mode = _celionToneMode();
    final promptPreview = widget.questionPrompt.length > 400
        ? '${widget.questionPrompt.substring(0, 400)}…'
        : widget.questionPrompt;

    try {
      final history = _buildStepQuestionConversationHistory();
      final response = await _grokService.getOracleResponse(
        userMessage: text,
        userContext:
            '12 Step Alchemy — Step ${widget.stepNumber} guided reflection. '
            'Same recovery companion as main Celion chat. '
            'Question for context: $promptPreview',
        conversationHistory: history,
        isVoiceMode: false,
        toneMode: mode.toneMode,
        maxTokens: 400,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: response));
        _isTyping = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            isUser: false,
            text:
                "I'm having trouble connecting right now. Please try again in a moment.",
          ),
        );
        _isTyping = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  void _insertLastResponse() {
    if (_messages.isEmpty) return;

    final lastUserMsg = _messages.lastWhere(
      (m) => m.isUser,
      orElse: () => _ChatMessage(isUser: true, text: ''),
    );

    if (lastUserMsg.text.isEmpty) return;

    widget.onInsertText(lastUserMsg.text);

    // You can keep Get.back here since this dialog is not the voice picker crash case
    Get.back();

    Get.snackbar(
      'Added to Answer',
      'Your thoughts have been added to your answer.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF7B5BFF),
      colorText: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    const lightComposerFill = Color(0xFFF5F5F7);
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: lightComposerFill,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
      child: Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F8),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.black.withOpacity(0.08)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF1a0b2e),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x5538BDF8),
                          blurRadius: 10,
                          spreadRadius: 0,
                        ),
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(2),
                    child: const _CelionMiniAvatar(size: 34),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chat with Celion',
                          style: AppTheme.headingMedium.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF111111),
                          ),
                        ),
                        Text(
                          'Your Recovery companion',
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: 11,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                    onPressed: () {
                      final nav = Navigator.of(context, rootNavigator: true);
                      if (nav.canPop()) {
                        nav.pop();
                      }
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: Scrollbar(
                controller: _messagesScrollController,
                thumbVisibility: true,
                child: ListView.builder(
                  controller: _messagesScrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isTyping && index == _messages.length) {
                      return _TypingIndicator();
                    }
                    return _ChatBubble(message: _messages[index]);
                  },
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.black.withOpacity(0.08)),
                ),
              ),
              child: Row(
                children: [
                  _ComposerCircleButton(
                    icon: Icons.add,
                    onTap: _insertLastResponse,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: lightComposerFill,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.black.withOpacity(0.06)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              style: const TextStyle(
                                color: Color(0xFF111111),
                                fontSize: 16,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Message Celion',
                                hintStyle: TextStyle(
                                  color: Color(0xFF8A8A8A),
                                  fontSize: 15,
                                ),
                                filled: true,
                                fillColor: lightComposerFill,
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                          GestureDetector(
                            onTap: _sendMessage,
                            child: const Icon(
                              Icons.arrow_upward_rounded,
                              color: Color(0xFF111111),
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ComposerCircleButton(icon: Icons.mic_none_rounded),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _ChatMessage {
  final bool isUser;
  final String text;

  _ChatMessage({required this.isUser, required this.text});
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;

  const _ChatBubble({required this.message});

  List<InlineSpan> _parseBoldSpans({
    required String text,
    required TextStyle baseStyle,
  }) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    int cursor = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final boldContent = match.group(1) ?? '';
      if (boldContent.isNotEmpty) {
        spans.add(
          TextSpan(
            text: boldContent,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    if (spans.isEmpty) {
      spans.add(TextSpan(text: text));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final baseTextStyle = AppTheme.bodyMedium.copyWith(
      fontSize: 13,
      color: const Color(0xFF111111),
      height: 1.4,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            const _CelionMiniAvatar(size: 14),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: message.isUser
                    ? const Color(0xFFE9ECF5)
                    : const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black.withOpacity(0.08)),
              ),
              child: SelectableText.rich(
                TextSpan(
                  children: _parseBoldSpans(
                    text: message.text,
                    baseStyle: baseTextStyle,
                  ),
                ),
                style: baseTextStyle,
              ),
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 8),
            const Text('👤', style: TextStyle(fontSize: 14)),
          ],
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const _CelionMiniAvatar(size: 14),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                _BouncingDot(delay: 0),
                SizedBox(width: 4),
                _BouncingDot(delay: 150),
                SizedBox(width: 4),
                _BouncingDot(delay: 300),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposerCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _ComposerCircleButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFEDEEF2),
        ),
        child: Icon(icon, color: const Color(0xFF4B5563), size: 20),
      ),
    );
  }
}

class _CelionMiniAvatar extends StatelessWidget {
  final double size;

  const _CelionMiniAvatar({required this.size});

  static const String _primaryAsset =
      'assets/icons/oracle_crops/voice_celion_logo_tight.png';
  static const String _fallbackAsset = 'assets/icons/CelionClean.png';

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        _primaryAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Image.asset(
          _fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => Icon(
            Icons.smart_toy_outlined,
            size: size * 0.65,
            color: const Color(0xFF7B5BFF),
          ),
        ),
      ),
    );
  }
}

class _BouncingDot extends StatefulWidget {
  final int delay;

  const _BouncingDot({required this.delay});

  @override
  State<_BouncingDot> createState() => _BouncingDotState();
}

class _BouncingDotState extends State<_BouncingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0,
      end: -6,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.6),
        ),
      ),
    );
  }
}
