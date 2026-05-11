import 'dart:async';

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';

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

  // ============ Voice Features State ============
  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speechToText = stt.SpeechToText();

  bool _isSpeaking = false; // TTS is reading aloud
  bool _isListening = false; // STT is listening for voice input
  bool _speechAvailable = false; // STT is available on device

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

    _initTTS();
    _initSTT();
    _loadExisting();
  }

  // ============ TTS (Listen) Setup ============
  // Replace the _initTTS() method in step_question_page.dart with this:

  // Replace the _initTTS() method in step_question_page.dart with this improved version:

  Future<void> _initTTS() async {
    // Set language first
    await _flutterTts.setLanguage('en-US');

    // Configure for more natural speech
    await _flutterTts.setSpeechRate(0.52); // Natural conversational speed
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0); // Natural pitch

    // Try to set a high-quality, natural voice
    try {
      // Get all available voices on the device
      final voices = await _flutterTts.getVoices;

      if (voices != null && voices is List) {
        dynamic bestVoice;
        int bestPriority = 0;

        for (var voice in voices) {
          if (voice == null) continue;

          final voiceMap = voice as Map<dynamic, dynamic>;
          final name = voiceMap['name']?.toString().toLowerCase() ?? '';
          final locale = voiceMap['locale']?.toString().toLowerCase() ?? '';

          // Skip if not English
          if (!locale.contains('en-us') && !locale.contains('en_us')) {
            continue;
          }

          int priority = 0;

          // iOS Premium Voices (Priority 10 - Best quality)
          if (name.contains('premium') || name.contains('enhanced')) {
            priority = 10;
          }
          // iOS Neural/Siri Voices (Priority 9)
          else if (name.contains('siri') || name.contains('neural')) {
            priority = 9;
          }
          // iOS High-quality voices (Priority 8)
          else if (name.contains('samantha') ||
              name.contains('nicky') ||
              name.contains('allison') ||
              name.contains('ava') ||
              name.contains('susan') ||
              name.contains('zoe')) {
            priority = 8;
          }
          // Android Neural voices (Priority 9)
          else if (name.contains('neural') || name.contains('wavenet')) {
            priority = 9;
          }
          // Android Standard voices (Priority 6)
          else if (name.contains('standard')) {
            priority = 6;
          }
          // Any female voice (Priority 5)
          else if (name.contains('female')) {
            priority = 5;
          }
          // Basic en-US voice (Priority 3)
          else if (locale.contains('en-us') || locale.contains('en_us')) {
            priority = 3;
          }

          // Select voice with highest priority
          if (priority > bestPriority) {
            bestPriority = priority;
            bestVoice = voice;
          }
        }

        // Apply the best voice found
        if (bestVoice != null) {
          final voiceName = bestVoice['name']?.toString() ?? '';
          final voiceLocale = bestVoice['locale']?.toString() ?? '';

          await _flutterTts.setVoice({
            'name': voiceName,
            'locale': voiceLocale,
          });

          debugPrint('✓ Using voice: $voiceName ($voiceLocale)');
        } else {
          debugPrint('⚠ No enhanced voice found, using default');
        }
      }
    } catch (e) {
      debugPrint('⚠ Voice selection error: $e');
    }

    // For Android: Try to use high-quality TTS engine
    if (Platform.isAndroid) {
      try {
        await _flutterTts.setEngine('com.google.android.tts');
      } catch (e) {
        debugPrint('Could not set Google TTS engine: $e');
      }
    }

    // Set up handlers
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

  // Also add this import at the top of the file if not already present:
  // import 'dart:io' show Platform;

  // ============ STT (Speak) Setup ============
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

    // Stop any ongoing TTS/STT when navigating
    await _flutterTts.stop();
    await _speechToText.stop();
    setState(() {
      _isSpeaking = false;
      _isListening = false;
      _index = newIndex;
    });

    await _loadExisting();
  }

  // ============ Listen (TTS) - Read Question Aloud ============
  Future<void> _handleListen() async {
    if (_isSpeaking) {
      // Stop speaking
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
    } else {
      // Start speaking the question
      final q = questions[_index];
      await _flutterTts.speak(q.prompt);
    }
  }

  // ============ Speak (STT) - Voice to Text ============
  Future<void> _handleSpeak() async {
    if (_isListening) {
      // Stop listening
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

      // Stop TTS if playing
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
      // Append to existing text with a space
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

  // ============ Talk (Celion Conversation) ============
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

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return const SizedBox.shrink();

    final q = questions[_index];
    final canPrev = _index > 0;
    final canNext = _index < questions.length - 1;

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
                Text(
                  q.prompt.split('\n').first.trim(),
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  q.prompt,
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withOpacity(0.9),
                    height: 1.55,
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

// ============ Voice Button Widget ============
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

// ============ Pulsing Dot Animation ============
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

// ============ Celion Conversation Dialog ============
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
    // Initial greeting from Celion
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

    // Simulate Celion's response (in production, this would call an API)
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
    // Simple response logic - in production, this would use Claude API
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
      // Find the last user message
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
            // Header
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

            // Question context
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

            // Messages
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

            // Input area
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
