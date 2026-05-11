import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../../core/services/grok_service.dart';
import '../../../../core/services/config_service.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/services/speech_service.dart';

class MemoryTimeline {
  final String id;
  final String icon;
  final String title;
  final String subtitle;
  final String ageRange;

  MemoryTimeline({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ageRange,
  });
}

class MemoryController extends GetxController {
  final RxString journalContent = ''.obs;
  final RxString selectedTimeline = 'childhood'.obs;
  final RxBool isRecording = false.obs;
  final RxInt wordCount = 0.obs;

  // Voice input state
  String? _baseTextBeforeSpeech;

  // Daily inspirational quote
  final RxString dailyQuote =
      'Your memories are sacred threads in the tapestry of your soul. Each one holds wisdom, even those that seem lost in shadow.'
          .obs;
  final RxString dailyQuoteAuthor = 'Ancient Wisdom'.obs;
  final RxBool isLoadingQuote = false.obs;

  // Daily memory recovery guidance
  final RxString dailyMemoryGuidance =
      'Close your eyes, breathe deeply, and let your consciousness drift to a memory that wants to be remembered. What surfaces for you? Write without judgment.'
          .obs;
  final RxBool isLoadingGuidance = false.obs;

  // Memory timelines
  final RxList<MemoryTimeline> timelines = <MemoryTimeline>[].obs;

  // Journal text controller
  final TextEditingController journalController = TextEditingController();

  // Services
  final GrokService _grokService = Get.find<GrokService>();
  final ConfigService _configService = Get.find<ConfigService>();
  final FirebaseAuthService _authService = Get.find<FirebaseAuthService>();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final SpeechService _speechService = Get.find<SpeechService>();

  @override
  void onInit() {
    super.onInit();
    _setupJournalListener();
    _loadDailyQuote();
    _loadDailyMemoryGuidance();
    // Delay initialization to avoid build-time issues
    Future.delayed(Duration.zero, () {
      _loadTimelines();
    });
  }

  @override
  void onClose() {
    journalController.dispose();
    super.onClose();
  }

  void _loadTimelines() {
    timelines.addAll([
      MemoryTimeline(
        icon: "assets/icons/childIcon.svg",
        id: 'childhood',
        title: 'Childhood',
        subtitle: 'Ages 0-12',
        ageRange: 'Ages 0-12',
      ),
      MemoryTimeline(
        icon: "assets/icons/bechularCapIcon.svg",

        id: 'teen',
        title: 'Teen Years',
        subtitle: 'Ages 13-19',
        ageRange: 'Ages 13-19',
      ),
      MemoryTimeline(
        icon: "assets/icons/bechularIcon.svg",

        id: 'young_adult',
        title: 'Young Adult',
        subtitle: 'Ages 20-29',
        ageRange: 'Ages 20-29',
      ),
      MemoryTimeline(
        icon: "assets/icons/calender.svg",

        id: 'recent',
        title: 'Recent',
        subtitle: 'Past Year',
        ageRange: 'Past Year',
      ),
    ]);
  }

  // Load daily inspirational quote
  Future<void> _loadDailyQuote() async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final today = DateTime.now().toIso8601String().split(
        'T',
      )[0]; // YYYY-MM-DD format

      // Check if we have a quote for today
      final lastQuoteDate = _configService.getUserPreference<String>(
        '${userId}_last_quote_date',
      );
      final savedQuote = _configService.getUserPreference<String>(
        '${userId}_daily_quote',
      );
      final savedAuthor = _configService.getUserPreference<String>(
        '${userId}_daily_quote_author',
      );

      if (lastQuoteDate == today && savedQuote != null) {
        // Use saved quote for today
        dailyQuote.value = savedQuote;
        dailyQuoteAuthor.value = savedAuthor ?? 'Ancient Wisdom';
        return;
      }

      // Generate new quote for today
      await _generateAndSaveDailyQuote(userId, today);
    } catch (e) {
      print('Error loading daily quote: $e');
      // Keep default quote if loading fails
    }
  }

  // Load daily memory recovery guidance
  Future<void> _loadDailyMemoryGuidance() async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final today = DateTime.now().toIso8601String().split(
        'T',
      )[0]; // YYYY-MM-DD format

      // Check if we have guidance for today
      final lastGuidanceDate = _configService.getUserPreference<String>(
        '${userId}_last_guidance_date',
      );
      final savedGuidance = _configService.getUserPreference<String>(
        '${userId}_daily_memory_guidance',
      );

      if (lastGuidanceDate == today && savedGuidance != null) {
        // Use saved guidance for today
        dailyMemoryGuidance.value = savedGuidance;
        return;
      }

      // Generate new guidance for today
      await _generateAndSaveDailyMemoryGuidance(userId, today);
    } catch (e) {
      print('Error loading daily memory guidance: $e');
      // Keep default guidance if loading fails
    }
  }

  // Generate and save daily quote
  Future<void> _generateAndSaveDailyQuote(String userId, String today) async {
    try {
      isLoadingQuote.value = true;

      // Get user context for personalized quote
      final user = _authService.currentUser;
      if (user == null) return;

      final userProfile = await _firestoreService.getUserProfile(user.uid);
      final sobrietyDays = _calculateSobrietyDays(userProfile);
      final recoveryStage = _getRecoveryStage(sobrietyDays);

      // Generate quote using OpenAI
      final quoteData = await _grokService.generateDailyInspirationalQuote(
        userMood: 'reflective',
        recoveryStage: recoveryStage,
        sobrietyDays: sobrietyDays,
      );

      // Update reactive variables
      dailyQuote.value = quoteData['quote'] ?? dailyQuote.value;
      dailyQuoteAuthor.value = quoteData['author'] ?? 'Ancient Wisdom';

      // Save to SharedPreferences
      await _configService.updateUserPreference(
        '${userId}_last_quote_date',
        today,
      );
      await _configService.updateUserPreference(
        '${userId}_daily_quote',
        dailyQuote.value,
      );
      await _configService.updateUserPreference(
        '${userId}_daily_quote_author',
        dailyQuoteAuthor.value,
      );
    } catch (e) {
      print('Error generating daily quote: $e');
      // Keep default quote if generation fails
    } finally {
      isLoadingQuote.value = false;
    }
  }

  // Generate and save daily memory guidance
  Future<void> _generateAndSaveDailyMemoryGuidance(
    String userId,
    String today,
  ) async {
    try {
      isLoadingGuidance.value = true;

      // Get user context for personalized guidance
      final user = _authService.currentUser;
      if (user == null) return;

      final userProfile = await _firestoreService.getUserProfile(user.uid);
      final sobrietyDays = _calculateSobrietyDays(userProfile);
      final recoveryStage = _getRecoveryStage(sobrietyDays);

      // Generate guidance using OpenAI
      final guidance = await _grokService.generateDailyMemoryGuidance(
        userMood: 'reflective',
        recoveryStage: recoveryStage,
        sobrietyDays: sobrietyDays,
      );

      // Update reactive variable
      dailyMemoryGuidance.value = guidance;

      // Save to SharedPreferences
      await _configService.updateUserPreference(
        '${userId}_last_guidance_date',
        today,
      );
      await _configService.updateUserPreference(
        '${userId}_daily_memory_guidance',
        dailyMemoryGuidance.value,
      );
    } catch (e) {
      print('Error generating daily memory guidance: $e');
      // Keep default guidance if generation fails
    } finally {
      isLoadingGuidance.value = false;
    }
  }

  // Calculate sobriety days from user profile
  int _calculateSobrietyDays(Map<String, dynamic>? userProfile) {
    if (userProfile == null) return 0;

    try {
      final sobrietyStartDate = userProfile['sobrietyStartDate'];
      if (sobrietyStartDate == null) return 0;

      // Handle both Timestamp and DateTime
      DateTime startDate;
      if (sobrietyStartDate is DateTime) {
        startDate = sobrietyStartDate;
      } else {
        // Assume it's a Firestore Timestamp
        startDate = (sobrietyStartDate as dynamic).toDate();
      }

      final now = DateTime.now();
      return now.difference(startDate).inDays;
    } catch (e) {
      print('Error calculating sobriety days: $e');
      return 0;
    }
  }

  // Determine recovery stage based on sobriety days
  String _getRecoveryStage(int sobrietyDays) {
    if (sobrietyDays < 30) return 'early_recovery';
    if (sobrietyDays < 90) return 'early_stable';
    if (sobrietyDays < 365) return 'stable_recovery';
    if (sobrietyDays < 730) return 'established_recovery';
    return 'long_term_recovery';
  }

  void _setupJournalListener() {
    journalController.addListener(() {
      journalContent.value = journalController.text;
      _updateWordCount();
    });
  }

  void _updateWordCount() {
    final words = journalContent.value.trim().split(' ');
    wordCount.value = journalContent.value.trim().isEmpty ? 0 : words.length;
  }

  void setTimeline(String timelineId) {
    selectedTimeline.value = timelineId;

    Get.snackbar(
      'Timeline Selected',
      'Focusing on ${timelines.firstWhere((t) => t.id == timelineId).title} memories...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  Future<void> startVoiceRecording() async {
    if (!_speechService.isSpeechAvailable) {
      Get.snackbar(
        'Speech Recognition',
        'Speech recognition is not available on this device. Please check microphone permissions.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    if (isRecording.value) {
      await stopVoiceRecording();
      return;
    }

    try {
      // Reset base text before starting speech recognition
      _baseTextBeforeSpeech = null;

      await _speechService.startListening(
        onResult: (String text) {
          // Final result - append to existing text
          final baseText = _baseTextBeforeSpeech ?? '';
          final newText = baseText.isEmpty ? text : '$baseText $text';
          journalController.text = newText;
          journalController.selection = TextSelection.fromPosition(
            TextPosition(offset: newText.length),
          );

          // Reset base text after final result
          _baseTextBeforeSpeech = null;

          Get.snackbar(
            'Voice Input',
            'Text added successfully!',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF4CAF50),
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
        },
        onPartialResult: (String text) {
          // Live text writing - show partial results in real-time
          // Store the base text (existing text before speech started)
          _baseTextBeforeSpeech ??= journalController.text;

          // Combine base text with current partial result
          final baseText = _baseTextBeforeSpeech ?? '';
          final liveText = baseText.isEmpty ? text : '$baseText $text';

          // Update the text field with live transcription
          journalController.text = liveText;
          journalController.selection = TextSelection.fromPosition(
            TextPosition(offset: liveText.length),
          );
        },
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to start voice recording: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFF44336),
        colorText: Colors.white,
      );
    }
  }

  Future<void> stopVoiceRecording() async {
    await _speechService.stopListening();
    // Reset base text when stopping
    _baseTextBeforeSpeech = null;
  }

  bool get isListening => _speechService.isListeningNow;
  bool get isSpeechAvailable => _speechService.isSpeechAvailable;

  Future<void> saveToMemoryArchive() async {
    if (journalContent.value.trim().isEmpty) {
      Get.snackbar(
        'Empty Journal',
        'Please write something before saving.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    try {
      final user = _authService.currentUser;
      if (user == null) {
        Get.snackbar(
          'Error',
          'Please log in to save your memory.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
        return;
      }

      // Get selected timeline details
      final selectedTimelineData = timelines.firstWhere(
        (t) => t.id == selectedTimeline.value,
        orElse: () => timelines.first,
      );

      // Save to Firebase
      await _firestoreService.saveMemoryJournalEntry(user.uid, {
        'content': journalContent.value.trim(),
        'timelineId': selectedTimelineData.id,
        'timelineTitle': selectedTimelineData.title,
        'timelineAgeRange': selectedTimelineData.ageRange,
        'wordCount': wordCount.value,
        'isArchived': true,
      });

      // Clear the journal after saving
      journalController.clear();
      journalContent.value = '';

      Get.snackbar(
        'Memory Saved',
        'Your memory has been safely archived to Firebase.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save memory: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  void discussWithOracle() {
    if (journalContent.value.trim().isEmpty) {
      Get.snackbar(
        'Empty Journal',
        'Please write something before discussing with Oracle.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    // Get selected timeline details
    final selectedTimelineData = timelines.firstWhere(
      (t) => t.id == selectedTimeline.value,
      orElse: () => timelines.first,
    );

    // Prepare memory data for Oracle
    final memoryData = {
      'content': journalContent.value.trim(),
      'timelineId': selectedTimelineData.id,
      'timelineTitle': selectedTimelineData.title,
      'timelineAgeRange': selectedTimelineData.ageRange,
      'wordCount': wordCount.value,
    };

    Get.snackbar(
      'Oracle Discussion',
      'Opening conversation with Higher Self Oracle...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );

    // Navigate to oracle with memory context
    Future.delayed(const Duration(seconds: 1), () {
      Get.offAllNamed(
        '/home',
        arguments: {
          'initialIndex': 1, // Oracle tab
          'memoryData': memoryData,
        },
      );
    });
  }

  void scheduleFollowUp() {
    Get.snackbar(
      'Follow-up Session',
      'Scheduling your next memory recovery session...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  void clearJournal() {
    journalController.clear();
    Get.snackbar(
      'Journal Cleared',
      'Your journal has been cleared.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  void goBack() {
    Get.back();
  }

  void openSettings() {
    Get.snackbar(
      'Memory Settings',
      'Memory recovery settings coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  String get selectedTimelineTitle {
    final timeline = timelines.firstWhere(
      (t) => t.id == selectedTimeline.value,
    );
    return timeline.title;
  }

  String get selectedTimelineSubtitle {
    final timeline = timelines.firstWhere(
      (t) => t.id == selectedTimeline.value,
    );
    return timeline.subtitle;
  }

  // Manually refresh daily quote
  Future<void> refreshDailyQuote() async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final today = DateTime.now().toIso8601String().split('T')[0];

      // Force generate new quote
      await _generateAndSaveDailyQuote(userId, today);

      Get.snackbar(
        'Quote Refreshed',
        'New inspirational quote generated for today.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to refresh quote. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  // Manually refresh daily memory guidance
  Future<void> refreshDailyMemoryGuidance() async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final today = DateTime.now().toIso8601String().split('T')[0];

      // Force generate new guidance
      await _generateAndSaveDailyMemoryGuidance(userId, today);

      Get.snackbar(
        'Guidance Refreshed',
        'New memory recovery guidance generated for today.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to refresh guidance. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }
}




