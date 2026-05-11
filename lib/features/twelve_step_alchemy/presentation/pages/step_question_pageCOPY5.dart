// Complete step_question_page.dart with voice selection integration
// Key additions:
// 1. Voice selection dropdown with save/load functionality
// 2. Beautiful voice picker dialog matching app theme
// 3. SharedPreferences for persisting voice preference
// 4. Integrated with existing TTS system

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import '../pages/step_reflection_page.dart';
import '../controllers/twelve_step_alchemy_controller.dart';
import 'all_steps_questions.dart';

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

  // Voice Features State
  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speechToText = stt.SpeechToText();

  bool _isSpeaking = false;
  bool _isListening = false;
  bool _speechAvailable = false;

  // Track if we're completing the step
  bool _isCompletingStep = false;

  // Voice selection state
  String _selectedVoice = 'Alloy';
  final List<String> _availableVoices = [
    'Alloy',
    'Echo',
    'Fable',
    'Onyx',
    'Nova',
    'Shimmer',
  ];

  @override
  void initState() {
    super.initState();

    if (Get.isRegistered<TwelveStepAlchemyController>()) {
      controller = Get.find<TwelveStepAlchemyController>();
    } else {
      controller = Get.put(TwelveStepAlchemyController());
    }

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
    _initTTS();
    _initSTT();
    _loadExisting();
  }

  Future<void> _loadVoicePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedVoice = prefs.getString('selected_voice') ?? 'Alloy';
      if (mounted) {
        setState(() {
          _selectedVoice = savedVoice;
        });
      }
    } catch (e) {
      debugPrint('Error loading voice preference: $e');
    }
  }

  Future<void> _saveVoicePreference(String voice) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_voice', voice);
    } catch (e) {
      debugPrint('Error saving voice preference: $e');
    }
  }

  Future<void> _initTTS() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.52);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    // Try to set voice using different methods
    bool voiceSet = false;

    debugPrint('🎤 Attempting to set voice: $_selectedVoice');

    try {
      // Method 1: Try setting voice directly by name (works on some platforms)
      final directVoiceMap = {'name': _selectedVoice, 'locale': 'en-US'};
      await _flutterTts.setVoice(directVoiceMap);
      voiceSet = true;
      debugPrint('✓ Set voice directly: $_selectedVoice');
    } catch (e) {
      debugPrint('⚠ Direct voice setting failed: $e');
    }

    // Method 2: Search available voices if direct setting failed
    if (!voiceSet) {
      try {
        final voices = await _flutterTts.getVoices;

        if (voices != null && voices is List) {
          debugPrint('\n📋 Available voices on device: ${voices.length}');

          // Show all available voices for debugging
          for (var i = 0; i < voices.length && i < 10; i++) {
            final v = voices[i];
            if (v != null) {
              final voiceMap = v as Map<dynamic, dynamic>;
              final name = voiceMap['name']?.toString() ?? 'unknown';
              final locale = voiceMap['locale']?.toString() ?? 'unknown';
              debugPrint('  ${i + 1}. $name ($locale)');
            }
          }
          debugPrint('');

          dynamic bestVoice;
          int bestPriority = 0;

          for (var voice in voices) {
            if (voice == null) continue;

            final voiceMap = voice as Map<dynamic, dynamic>;
            final name = voiceMap['name']?.toString() ?? '';
            final locale = voiceMap['locale']?.toString() ?? '';

            // Filter for English voices
            if (!locale.toLowerCase().contains('en')) {
              continue;
            }

            int priority = 0;
            final nameLower = name.toLowerCase();
            final selectedLower = _selectedVoice.toLowerCase();

            // Exact match gets highest priority
            if (nameLower == selectedLower) {
              priority = 20;
              debugPrint('✓ Found exact match: $name');
            }
            // Contains selected voice name
            else if (nameLower.contains(selectedLower)) {
              priority = 15;
              debugPrint(
                '✓ Found partial match: $name contains $_selectedVoice',
              );
            }
            // Selected voice name contains this voice
            else if (selectedLower.contains(nameLower)) {
              priority = 12;
            }
            // Map common names
            else if (_mapVoiceNames(selectedLower, nameLower)) {
              priority = 14;
              debugPrint('✓ Found mapped voice: $name for $_selectedVoice');
            }
            // Fallback priorities
            else if (nameLower.contains('premium') ||
                nameLower.contains('enhanced')) {
              priority = 10;
            } else if (nameLower.contains('neural')) {
              priority = 9;
            } else if (nameLower.contains('female')) {
              priority = 6;
            } else if (locale.toLowerCase().contains('en-us') ||
                locale.toLowerCase().contains('en_us')) {
              priority = 5;
            } else if (locale.toLowerCase().contains('en')) {
              priority = 3;
            }

            if (priority > bestPriority) {
              bestPriority = priority;
              bestVoice = voice;
            }
          }

          if (bestVoice != null) {
            final voiceName = bestVoice['name']?.toString() ?? '';
            final voiceLocale = bestVoice['locale']?.toString() ?? '';

            await _flutterTts.setVoice({
              'name': voiceName,
              'locale': voiceLocale,
            });

            debugPrint(
              '✅ Using voice: $voiceName ($voiceLocale) [Priority: $bestPriority]',
            );
          } else {
            debugPrint('⚠ No suitable voice found, using default');
          }
        }
      } catch (e) {
        debugPrint('⚠ Voice selection error: $e');
      }
    }

    if (Platform.isAndroid) {
      try {
        await _flutterTts.setEngine('com.google.android.tts');
      } catch (e) {
        debugPrint('Could not set Google TTS engine: $e');
      }
    }

    _flutterTts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });

    _flutterTts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });

    _flutterTts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });

    _flutterTts.setErrorHandler((msg) {
      if (mounted) {
        setState(() => _isSpeaking = false);
        debugPrint('TTS Error: $msg');
      }
    });
  }

  // Helper to map voice names to device-specific names
  bool _mapVoiceNames(String selected, String deviceVoice) {
    // Map OpenAI-style names to common device voices
    final mappings = {
      'alloy': ['samantha', 'karen', 'female', 'woman'],
      'echo': ['daniel', 'alex', 'male', 'man'],
      'fable': ['victoria', 'serena', 'female'],
      'onyx': ['aaron', 'fred', 'male'],
      'nova': ['tessa', 'zoe', 'female'],
      'shimmer': ['nicky', 'fiona', 'female'],
    };

    if (mappings.containsKey(selected)) {
      return mappings[selected]!.any((mapped) => deviceVoice.contains(mapped));
    }

    return false;
  }

  Future<void> _initSTT() async {
    _speechAvailable = await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          if (mounted) setState(() => _isListening = false);
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isListening = false);
          Get.snackbar(
            'Speech Error',
            error.errorMsg,
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red.withOpacity(0.8),
            colorText: Colors.white,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _savedTimer?.cancel();
    _textController.dispose();
    _flutterTts.stop();
    _speechToText.stop();
    super.dispose();
  }

  // Properly dispose and reinitialize TTS
  Future<void> _reinitializeTTS() async {
    try {
      // Stop current speech
      await _flutterTts.stop();

      // Reset TTS completely
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.52);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      // Now initialize with new voice
      await _initTTS();

      debugPrint('✓ TTS reinitialized successfully');
    } catch (e) {
      debugPrint('Error reinitializing TTS: $e');
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);

    final q = questions[_index];
    final existing = await controller.loadAnswer(
      stepNumber: widget.stepNumber,
      questionId: q.id,
      section: 'general',
    );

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

    await _flutterTts.stop();
    await _speechToText.stop();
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
      controller.queueAutoSave(
        stepNumber: widget.stepNumber,
        questionId: q.id,
        section: 'general',
        text: _textController.text,
      );

      await Future.delayed(const Duration(milliseconds: 900));
      await controller.markStepComplete(widget.stepNumber);

      if (!mounted) return;

      await Get.to(
        () => const StepReflectionPage(),
        arguments: {'stepNumber': widget.stepNumber},
      );

      if (mounted) {
        setState(() => _isCompletingStep = false);
      }
    } catch (e) {
      debugPrint('Error completing step: $e');
      if (mounted) {
        setState(() => _isCompletingStep = false);
        Get.snackbar(
          'Error',
          'Failed to complete step. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> _handleListen() async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
    } else {
      final q = questions[_index];
      await _flutterTts.speak(q.prompt);
    }
  }

  Future<void> _handleSpeak() async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
    } else {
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
        await _flutterTts.stop();
        setState(() => _isSpeaking = false);
      }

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
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0b2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎙️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                'Select Voice',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Choose your preferred voice for reading questions aloud.',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ..._availableVoices.map((voice) {
                final isSelected = voice == _selectedVoice;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        // Don't do anything if already selected
                        if (voice == _selectedVoice) {
                          Get.back();
                          return;
                        }

                        // Stop any currently playing speech
                        if (_isSpeaking) {
                          await _flutterTts.stop();
                          if (mounted) {
                            setState(() => _isSpeaking = false);
                          }
                        }

                        // Update selected voice
                        if (mounted) {
                          setState(() => _selectedVoice = voice);
                        }

                        // Save preference
                        await _saveVoicePreference(voice);

                        // CRITICAL: Fully reinitialize TTS
                        await _reinitializeTTS();

                        // Close dialog first
                        Get.back();

                        // Then show snackbar after a small delay
                        await Future.delayed(const Duration(milliseconds: 300));

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Voice changed to $voice - tap Listen to test',
                              ),
                              backgroundColor: const Color(0xFF7B5BFF),
                              duration: const Duration(seconds: 3),
                              behavior: SnackBarBehavior.floating,
                              action: SnackBarAction(
                                label: 'Test',
                                textColor: Colors.white,
                                onPressed: _handleListen,
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF7B5BFF).withOpacity(0.2)
                              : Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF7B5BFF)
                                : Colors.white.withOpacity(0.1),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isSelected)
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF7B5BFF),
                                size: 24,
                              )
                            else
                              Icon(
                                Icons.circle_outlined,
                                color: Colors.white.withOpacity(0.3),
                                size: 24,
                              ),
                            const SizedBox(width: 12),
                            Text(
                              voice,
                              style: AppTheme.bodyMedium.copyWith(
                                fontSize: 16,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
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
            onPressed: () => Get.back(),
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
                // Question label + progress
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

                // Main question prompt
                Text(
                  q.prompt,
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: UiScale.s(18),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),

                // Display sublabel if present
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

                // Voice selection dropdown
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
                                'Voice',
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 11,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedVoice,
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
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

                // Voice controls row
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

                // Answer box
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
                                _PulsingDot(),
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

                // Navigation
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

                    // Show "Complete Step ✓" on last question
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

// Voice Button Widget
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

// Pulsing Dot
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

// Celion Conversation Dialog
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
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      _ChatMessage(
        isUser: false,
        text:
            "Hi, I'm Celion. I'm here to help you work through this question. "
            "Feel free to share your thoughts, and I'll help you explore them deeper.",
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: text));
      _isTyping = true;
    });
    _messageController.clear();

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      final response = _generateCelionResponse(text);
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: response));
        _isTyping = false;
      });
    });
  }

  String _generateCelionResponse(String userMessage) {
    final lowerMsg = userMessage.toLowerCase();

    if (lowerMsg.contains('help') || lowerMsg.contains("don't know")) {
      return "It's okay to feel uncertain. Let's break this down together. "
          "What's the first thing that comes to mind when you think about this question?";
    } else if (lowerMsg.contains('hard') || lowerMsg.contains('difficult')) {
      return "I understand this is challenging. These questions are designed to go deep. "
          "Take your time - there's no rush. What part feels most difficult?";
    } else if (lowerMsg.contains('scared') || lowerMsg.contains('afraid')) {
      return "Fear is a natural response when we're doing deep inner work. "
          "You're safe here. Would you like to explore what's behind that fear?";
    } else if (lowerMsg.length < 20) {
      return "Could you tell me more about that? I'd like to understand better.";
    } else {
      return "Thank you for sharing that. It sounds like there's a lot there to explore. "
          "What feelings come up as you reflect on this?";
    }
  }

  void _insertLastResponse() {
    if (_messages.isNotEmpty) {
      final lastUserMsg = _messages.lastWhere(
        (m) => m.isUser,
        orElse: () => _ChatMessage(isUser: true, text: ''),
      );
      if (lastUserMsg.text.isNotEmpty) {
        widget.onInsertText(lastUserMsg.text);
        Get.back();
        Get.snackbar(
          'Added to Answer',
          'Your thoughts have been added to your answer.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF7B5BFF),
          colorText: Colors.white,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        decoration: BoxDecoration(
          color: const Color(0xFF1a0b2e),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.white.withOpacity(0.1)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF7B5BFF).withOpacity(0.2),
                    ),
                    child: const Center(
                      child: Text('🤖', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Talk with Celion',
                          style: AppTheme.headingMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Your AI Recovery Companion',
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Text('📝', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Step ${widget.stepNumber}: ${widget.questionPrompt.split('\n').first}',
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isTyping && index == _messages.length) {
                    return _TypingIndicator();
                  }
                  return _ChatBubble(message: _messages[index]);
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.white.withOpacity(0.1)),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.1),
                            ),
                          ),
                          child: TextField(
                            controller: _messageController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Share your thoughts...',
                              hintStyle: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                              ),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF7B5BFF),
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _insertLastResponse,
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add my thoughts to answer'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF7B5BFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            const Text('🤖', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: message.isUser
                    ? const Color(0xFF7B5BFF).withOpacity(0.3)
                    : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                message.text,
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.9),
                  height: 1.4,
                ),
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
          const Text('🤖', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BouncingDot(delay: 0),
                const SizedBox(width: 4),
                _BouncingDot(delay: 150),
                const SizedBox(width: 4),
                _BouncingDot(delay: 300),
              ],
            ),
          ),
        ],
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
