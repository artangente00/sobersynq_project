import 'dart:convert';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/grok_service.dart';

class AlignmentPractice {
  final String id;
  final String title;
  final String description;
  final int duration;
  final String durationText;
  final String difficulty;
  final String image;
  final String icon;
  final bool isCompleted;

  AlignmentPractice({
    required this.id,
    required this.title,
    required this.description,
    required this.duration,
    required this.durationText,
    required this.difficulty,
    required this.image,
    required this.icon,
    this.isCompleted = false,
  });
}

class FrequencyController extends GetxController {
  final RxInt currentStreak = 7.obs;
  final RxInt completedPractices = 0.obs;
  final RxInt totalPractices = 4.obs;
  final RxBool isGeneratingFrequency = false.obs;

  // Services
  late final GrokService _grokService;

  // Today's date
  final RxString todayDate = ''.obs;

  // AI-generated frequency content
  final RxString fieldDirective = ''.obs;
  final RxString fieldDirectiveAuthor = ''.obs;
  final RxString todayFrequencyCode = ''.obs;
  final RxString frequencyDescription = ''.obs;

  // Alignment practices
  final RxList<AlignmentPractice> practices = <AlignmentPractice>[].obs;
  
  // Caching variables
  DateTime? _lastGeneratedDate;
  static const String _cacheKey = 'frequency_cache';
  static const String _lastGeneratedKey = 'last_generated_date';

  @override
  void onInit() {
    super.onInit();
    _initializeServices();
    _initializeDate();
    // Delay initialization to avoid build-time issues
    Future.delayed(Duration.zero, () {
      _loadCachedData();
    });
  }

  void _initializeServices() {
    try {
      _grokService = Get.find<GrokService>();
      
      print('Frequency Controller - Service initialization:');
      print('Grok service initialized: ${_grokService.isInitialized}');
    } catch (e) {
      print('Error initializing services: $e');
    }
  }

  void _initializeDate() {
    final now = DateTime.now();
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    
    todayDate.value = '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  Future<void> _loadCachedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastGenerated = prefs.getString(_lastGeneratedKey);
      
      if (lastGenerated != null) {
        _lastGeneratedDate = DateTime.parse(lastGenerated);
        final now = DateTime.now();
        final difference = now.difference(_lastGeneratedDate!);
        
        // Check if data is less than 24 hours old
        if (difference.inHours < 24) {
          print('Loading cached frequency data (${difference.inHours} hours old)');
          await _loadCachedFrequencyData();
          return;
        }
      }
      
      // Generate new data if no cache or cache is expired
      print('Generating new frequency data');
      _loadPractices();
      await _generateDailyFrequency();
    } catch (e) {
      print('Error loading cached data: $e');
      // Fallback to generating new data
      _loadPractices();
      await _generateDailyFrequency();
    }
  }

  Future<void> _loadCachedFrequencyData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(_cacheKey);
      
      if (cachedData != null) {
        final data = Map<String, dynamic>.from(
          jsonDecode(cachedData) as Map<String, dynamic>
        );
        
        todayFrequencyCode.value = data['frequencyCode'] ?? '';
        fieldDirective.value = data['fieldDirective'] ?? '';
        fieldDirectiveAuthor.value = data['fieldDirectiveAuthor'] ?? '';
        frequencyDescription.value = data['frequencyDescription'] ?? '';
        
        // Load cached practices
        final practicesData = data['practices'] as List<dynamic>?;
        if (practicesData != null) {
          practices.clear();
          for (final practiceData in practicesData) {
            final practice = AlignmentPractice(
              id: practiceData['id'] ?? '',
              title: practiceData['title'] ?? '',
              description: practiceData['description'] ?? '',
              duration: practiceData['duration'] ?? 5,
              durationText: practiceData['durationText'] ?? '5 minutes',
              difficulty: practiceData['difficulty'] ?? '',
              image: practiceData['image'] ?? '',
              icon: practiceData['icon'] ?? '',
            );
            practices.add(practice);
          }
          // Update total practices count to match cached practices
          totalPractices.value = practices.length;
        }
        
        print('Cached frequency data loaded successfully');
      }
    } catch (e) {
      print('Error loading cached frequency data: $e');
    }
  }

  Future<void> _saveFrequencyData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final data = {
        'frequencyCode': todayFrequencyCode.value,
        'fieldDirective': fieldDirective.value,
        'fieldDirectiveAuthor': fieldDirectiveAuthor.value,
        'frequencyDescription': frequencyDescription.value,
        'practices': practices.map((practice) => {
          'id': practice.id,
          'title': practice.title,
          'description': practice.description,
          'duration': practice.duration,
          'durationText': practice.durationText,
          'difficulty': practice.difficulty,
          'image': practice.image,
          'icon': practice.icon,
        }).toList(),
      };
      
      await prefs.setString(_cacheKey, jsonEncode(data));
      await prefs.setString(_lastGeneratedKey, DateTime.now().toIso8601String());
      
      print('Frequency data saved to cache');
    } catch (e) {
      print('Error saving frequency data: $e');
    }
  }

  void _loadPractices() {
    // Clear any existing practices
    practices.clear();
    
    // Generate AI-powered practices only
    _generateAIPractices();
  }

  Future<void> _generateAIPractices() async {
    if (!_grokService.isInitialized) {
      return;
    }

    try {
      final aiPractices = await _grokService.getFrequencyPracticeSuggestions(
        currentFrequency: todayFrequencyCode.value,
        userGoal: 'Recovery and spiritual growth',
        availableTime: '15-30 minutes',
      );

      // Add AI-generated practices to the list (limit to 4)
      final maxPractices = aiPractices.length > 4 ? 4 : aiPractices.length;
      for (int i = 0; i < maxPractices; i++) {
        final practice = aiPractices[i];
        final practiceId = 'ai_practice_${i + 1}';
        
        // Parse the practice suggestion to extract duration
        int duration = 5; // Default duration
        if (practice.toLowerCase().contains('minute')) {
          final match = RegExp(r'(\d+)\s*minute').firstMatch(practice.toLowerCase());
          if (match != null) {
            duration = int.tryParse(match.group(1)!) ?? 5;
          }
        }

        // Extract title from practice description (first line or first sentence)
        String title = 'Alignment Practice';
        if (practice.contains('\n')) {
          title = practice.split('\n')[0].trim();
        } else if (practice.contains('.')) {
          title = practice.split('.')[0].trim();
        }
        
        // Clean up title - remove any numbers or generic prefixes
        title = title.replaceAll(RegExp(r'^\d+\.?\s*'), ''); // Remove leading numbers
        title = title.replaceAll(RegExp(r'^Practice\s+\d+', caseSensitive: false), ''); // Remove "Practice X"
        title = title.trim();
        
        // If title is empty or too generic, create a meaningful one
        if (title.isEmpty || title.toLowerCase().contains('practice') || title.length < 3) {
          // Extract meaningful words from the description
          final words = practice.split(' ').where((word) => 
            word.length > 3 && 
            !word.toLowerCase().contains('practice') &&
            !word.toLowerCase().contains('minute') &&
            !word.toLowerCase().contains('time')
          ).take(3).toList();
          
          if (words.isNotEmpty) {
            title = words.join(' ');
          } else {
            title = 'Spiritual Alignment';
          }
        }
        
        // Ensure title is short (max 5 words)
        final titleWords = title.split(' ');
        if (titleWords.length > 5) {
          title = titleWords.take(5).join(' ');
        }

        final aiPractice = AlignmentPractice(
          id: practiceId,
          title: title,
          description: practice,
          duration: duration,
          durationText: '$duration minutes',
          difficulty: 'AI Personalized',
          image: "assets/icons/om.svg",
          icon: "assets/icons/om.svg",
        );

        practices.add(aiPractice);
      }
      
      practices.refresh();
      
      // Update total practices count to match actual practices
      totalPractices.value = practices.length;
      
      // Save practices to cache
      await _saveFrequencyData();
    } catch (e) {
      print('Error generating AI practices: $e');
    }
  }

  void togglePractice(String practiceId) {
    final practiceIndex = practices.indexWhere((practice) => practice.id == practiceId);
    if (practiceIndex != -1) {
      final practice = practices[practiceIndex];
      final updatedPractice = AlignmentPractice(
        id: practice.id,
        title: practice.title,
        description: practice.description,
        duration: practice.duration,
        durationText: practice.durationText,
        difficulty: practice.difficulty,
        image: practice.image,
        isCompleted: !practice.isCompleted,
        icon: !practice.icon.contains('svg') ? practice.icon : practice.icon,
      );
      
      practices[practiceIndex] = updatedPractice;
      practices.refresh(); // Force refresh of the observable list
      _updateProgress();
    }
  }

  void _updateProgress() {
    completedPractices.value = practices.where((practice) => practice.isCompleted).length;
  }

  double get progressPercentage {
    if (totalPractices.value == 0) return 0.0;
    return (completedPractices.value / totalPractices.value) * 100;
  }

  int get remainingMinutes {
    final completedDuration = practices
        .where((practice) => practice.isCompleted)
        .fold(0, (sum, practice) => sum + practice.duration);
    
    final totalDuration = practices.fold(0, (sum, practice) => sum + practice.duration);
    return totalDuration - completedDuration;
  }

  void startPractice(String practiceId) {
    final practice = practices.firstWhere((p) => p.id == practiceId);
    
    Get.snackbar(
      'Starting Practice',
      'Beginning ${practice.title}...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );

    // Simulate practice completion
    Future.delayed(Duration(seconds: practice.duration), () {
      togglePractice(practiceId);
      Get.snackbar(
        'Practice Completed',
        'You\'ve completed ${practice.title}!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
      );
    });
  }

  Future<void> _generateDailyFrequency() async {
    if (!_grokService.isInitialized) {
      print('Grok not configured, frequency content will be empty');
      return;
    }

    try {
      isGeneratingFrequency.value = true;
      
      // Generate today's frequency code
      final frequencyCode = await _generateFrequencyCode();
      todayFrequencyCode.value = frequencyCode;
      
      // Generate field directive
      final fieldDirectiveData = await _generateFieldDirective();
      fieldDirective.value = fieldDirectiveData['directive'] ?? '';
      fieldDirectiveAuthor.value = fieldDirectiveData['author'] ?? '';
      
      // Generate frequency description
      final description = await _generateFrequencyDescription();
      frequencyDescription.value = description;
      
      // Save the generated data to cache
      await _saveFrequencyData();
      
    } catch (e) {
      print('Error generating frequency: $e');
      // Show error message to user
      Get.snackbar(
        'Generation Error',
        'Failed to generate frequency content. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isGeneratingFrequency.value = false;
    }
  }

  Future<String> _generateFrequencyCode() async {
    try {
      final prompt = '''
Generate a unique daily frequency code for someone in recovery. 

Requirements:
- Include a specific Hz frequency (like 432Hz, 528Hz, 741Hz, etc.)
- Add a spiritual/healing name for the frequency
- Make it specific to today's energy
- Keep it concise (e.g., "432Hz - Universal Harmony" or "528Hz - Love Frequency")
- Focus on healing, growth, and spiritual alignment

Format: [Frequency]Hz - [Spiritual Name]
''';

      final response = await _grokService.getOracleResponse(
        userMessage: prompt,
        userContext: 'Daily frequency code generation for recovery support',
      );

      // Clean up the response to ensure proper format
      String cleanedResponse = response.trim();
      if (!cleanedResponse.contains('Hz')) {
        // Fallback if AI doesn't include Hz
        cleanedResponse = '432Hz - Universal Harmony';
      }
      
      return cleanedResponse;
    } catch (e) {
      print('Error generating frequency code: $e');
      return '';
    }
  }

  Future<Map<String, String>> _generateFieldDirective() async {
    try {
      final prompt = '''
Generate a daily field directive (universal guidance message) for someone in recovery.

Requirements:
- Create an inspiring, spiritual message
- Focus on healing, growth, and inner strength
- Keep it 1-2 sentences
- Make it specific to today's energy
- Use language that resonates with recovery and spiritual growth
- Provide an appropriate author name (like "Quantum Field Intelligence", "Universal Wisdom", etc.)

Format the response as:
Directive: [Your message here]
Author: [Author name here]
''';

      final response = await _grokService.getOracleResponse(
        userMessage: prompt,
        userContext: 'Daily field directive generation for recovery support',
      );

      // Parse the response
      final lines = response.split('\n');
      String directive = '';
      String author = '';

      for (final line in lines) {
        if (line.toLowerCase().startsWith('directive:')) {
          directive = line.substring(10).trim();
        } else if (line.toLowerCase().startsWith('author:')) {
          author = line.substring(7).trim();
        }
      }

      return {
        'directive': directive,
        'author': author,
      };
    } catch (e) {
      print('Error generating field directive: $e');
      return {
        'directive': 'Today breathe as if each inhale draws in pure light, and each exhale releases what no longer serves your highest good. You are a vessel of infinite healing.',
        'author': 'Quantum Field Intelligence',
      };
    }
  }

  Future<String> _generateFrequencyDescription() async {
    try {
      final prompt = '''
Generate a brief description for today's frequency code that explains its healing properties.

Requirements:
- 1-2 sentences explaining the frequency's benefits
- Focus on healing, alignment, and spiritual growth
- Use accessible language
- Make it inspiring and motivating
- Keep it concise

Example: "Align with the universal flow of healing energy and restore your natural vibrational harmony."
''';

      final response = await _grokService.getOracleResponse(
        userMessage: prompt,
        userContext: 'Frequency description generation for recovery support',
      );

      return response.trim();
    } catch (e) {
      print('Error generating frequency description: $e');
      return '';
    }
  }



  void goBack() {
    Get.back();
  }

  void openSettings() {
    Get.snackbar(
      'Settings',
      'Frequency settings coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  // Debug method to test AI generation
  void testAIGeneration() {
    print('=== Testing AI Generation ===');
    print('Grok service initialized: ${_grokService.isInitialized}');
    
    // Force reinitialize
    _initializeServices();
    
    // Try to generate content
    _generateDailyFrequency();
  }

  void viewStreakDetails() {
    Get.snackbar(
      'Streak Details',
      'You\'re on fire! Keep up the amazing work.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  void viewFieldDirective() {
    Get.snackbar(
      'Field Directive',
      'Today\'s universal guidance is ready for you.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }
}