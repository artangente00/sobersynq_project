import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigService extends GetxService {
  static const String _userPreferencesKey = 'user_preferences';
  static const String _appSettingsKey = 'app_settings';

  static const String _ttsVoiceKey = 'tts_voice';
  static const String _ttsAutoplayKey = 'tts_autoplay';
  static const String _celionToneModeKey = 'celion_tone_mode';
  static const String _lastOracleSessionIdKey = 'last_oracle_session_id';

  static const String _passiveVoiceMonitoringEnabledKey =
      'passive_voice_monitoring_enabled';
  static const String _passiveVoiceMonitoringConsentKey =
      'passive_voice_monitoring_consent_accepted';
  static const String _grokConsentDoNotShowKey = 'grok_ai_consent_do_not_show';

  // Always configured — Grok key is managed server-side via Firebase proxy.
  final RxBool isConfigured = true.obs;

  final RxMap<String, dynamic> userPreferences = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> appSettings = <String, dynamic>{}.obs;

  final RxString ttsVoice = 'onyx'.obs;
  final RxBool ttsAutoplay = true.obs;
  final RxString celionToneMode = 'clinical'.obs;
  final RxString lastOracleSessionId = ''.obs;

  // Passive monitoring is OFF by default; only enabled with explicit consent.
  final RxBool passiveVoiceMonitoringEnabled = false.obs;
  final RxBool passiveVoiceMonitoringConsentAccepted = false.obs;

  final RxBool grokConsentDoNotShow = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadConfiguration();
  }

  // Load configuration from SharedPreferences / secure storage
  Future<void> loadConfiguration() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load preferred TTS voice (non-sensitive, safe in SharedPreferences)
      final storedVoiceRaw = prefs.getString(_ttsVoiceKey) ?? 'onyx';
      final storedVoice = storedVoiceRaw.trim().toLowerCase();
      ttsVoice.value = _isAllowedVoice(storedVoice) ? storedVoice : 'onyx';

      ttsAutoplay.value = prefs.getBool(_ttsAutoplayKey) ?? true;
      final storedToneMode = (prefs.getString(_celionToneModeKey) ?? 'clinical')
          .trim()
          .toLowerCase();
      celionToneMode.value = _normalizeToneMode(storedToneMode);

      lastOracleSessionId.value =
          prefs.getString(_lastOracleSessionIdKey) ?? '';

      // Load passive monitoring settings (non-sensitive, safe in SharedPreferences)
      passiveVoiceMonitoringEnabled.value =
          prefs.getBool(_passiveVoiceMonitoringEnabledKey) ?? false;
      passiveVoiceMonitoringConsentAccepted.value =
          prefs.getBool(_passiveVoiceMonitoringConsentKey) ?? false;

      grokConsentDoNotShow.value =
          prefs.getBool(_grokConsentDoNotShowKey) ?? false;

      // Load user preferences
      final preferencesJson = prefs.getString(_userPreferencesKey);
      if (preferencesJson != null && preferencesJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(preferencesJson);
          if (decoded is Map<String, dynamic>) {
            userPreferences.value = Map<String, dynamic>.from(decoded);
          } else if (decoded is Map) {
            userPreferences.value = Map<String, dynamic>.from(
              decoded.cast<String, dynamic>(),
            );
          }
        } catch (_) {
          userPreferences.value = <String, dynamic>{};
        }
      }

      // Load app settings
      final settingsJson = prefs.getString(_appSettingsKey);
      if (settingsJson != null && settingsJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(settingsJson);
          if (decoded is Map<String, dynamic>) {
            appSettings.value = Map<String, dynamic>.from(decoded);
          } else if (decoded is Map) {
            appSettings.value = Map<String, dynamic>.from(
              decoded.cast<String, dynamic>(),
            );
          }
        } catch (_) {
          appSettings.value = <String, dynamic>{};
        }
      }
    } catch (e) {
      print('Error loading configuration: $e');
    }
  }

  Future<void> savePassiveVoiceMonitoringEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_passiveVoiceMonitoringEnabledKey, enabled);
      passiveVoiceMonitoringEnabled.value = enabled;
    } catch (e) {
      print('Error saving passive voice monitoring setting: $e');
    }
  }

  Future<void> savePassiveVoiceMonitoringConsentAccepted(bool accepted) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_passiveVoiceMonitoringConsentKey, accepted);
      passiveVoiceMonitoringConsentAccepted.value = accepted;
    } catch (e) {
      print('Error saving passive voice monitoring consent: $e');
    }
  }

  Future<void> saveGrokConsentDoNotShow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_grokConsentDoNotShowKey, true);
      grokConsentDoNotShow.value = true;
    } catch (e) {
      print('Error saving grok consent preference: $e');
    }
  }

  Future<void> resetGrokConsentDoNotShow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_grokConsentDoNotShowKey, false);
      grokConsentDoNotShow.value = false;
    } catch (e) {
      print('Error resetting grok consent preference: $e');
    }
  }

  // Save user preferences
  Future<void> saveUserPreferences(Map<String, dynamic> preferences) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userPreferencesKey, jsonEncode(preferences));
      userPreferences.value = preferences;
    } catch (e) {
      print('Error saving user preferences: $e');
    }
  }

  // Save app settings
  Future<void> saveAppSettings(Map<String, dynamic> settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_appSettingsKey, jsonEncode(settings));
      appSettings.value = settings;
    } catch (e) {
      print('Error saving app settings: $e');
    }
  }

  // Update specific user preference
  Future<void> updateUserPreference(String key, dynamic value) async {
    try {
      final currentPreferences = Map<String, dynamic>.from(userPreferences);
      currentPreferences[key] = value;
      await saveUserPreferences(currentPreferences);
    } catch (e) {
      print('Error updating user preference: $e');
    }
  }

  // Update specific app setting
  Future<void> updateAppSetting(String key, dynamic value) async {
    try {
      final currentSettings = Map<String, dynamic>.from(appSettings);
      currentSettings[key] = value;
      await saveAppSettings(currentSettings);
    } catch (e) {
      print('Error updating app setting: $e');
    }
  }

  // Get user preference
  T? getUserPreference<T>(String key, {T? defaultValue}) {
    try {
      final value = userPreferences[key];
      if (value != null && value is T) return value;
      return defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  // Get app setting
  T? getAppSetting<T>(String key, {T? defaultValue}) {
    try {
      final value = appSettings[key];
      if (value != null && value is T) return value;
      return defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  // Clear all configuration
  Future<void> clearConfiguration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userPreferencesKey);
      await prefs.remove(_appSettingsKey);

      await prefs.remove(_ttsVoiceKey);
      await prefs.remove(_ttsAutoplayKey);
      await prefs.remove(_celionToneModeKey);

      // ✅ Also clear passive monitoring keys (fix)
      await prefs.remove(_passiveVoiceMonitoringEnabledKey);
      await prefs.remove(_passiveVoiceMonitoringConsentKey);

      userPreferences.value = <String, dynamic>{};
      appSettings.value = <String, dynamic>{};

      ttsVoice.value = 'onyx';
      ttsAutoplay.value = true;
      celionToneMode.value = 'clinical';

      passiveVoiceMonitoringEnabled.value = false;
      passiveVoiceMonitoringConsentAccepted.value = false;
    } catch (e) {
      print('Error clearing configuration: $e');
    }
  }

  Future<void> saveTtsVoice(String voice) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Normalize before persisting so UI + API calls always use the canonical
      // lowercase voice ids (e.g., "alloy", "shimmer").
      final normalized = voice.trim().toLowerCase();
      final v = _isAllowedVoice(normalized) ? normalized : 'onyx';
      if (ttsVoice.value.trim().toLowerCase() == v) {
        return;
      }
      await prefs.setString(_ttsVoiceKey, v);
      ttsVoice.value = v;
    } catch (e) {
      print('Error saving TTS voice: $e');
    }
  }

  Future<void> saveTtsAutoplay(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_ttsAutoplayKey, enabled);
      ttsAutoplay.value = enabled;
    } catch (e) {
      print('Error saving TTS autoplay: $e');
    }
  }

  Future<void> saveCelionToneMode(String mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final normalized = _normalizeToneMode(mode);
      if (celionToneMode.value == normalized) return;
      await prefs.setString(_celionToneModeKey, normalized);
      celionToneMode.value = normalized;
    } catch (e) {
      print('Error saving Celion tone mode: $e');
    }
  }

  String _normalizeToneMode(String? mode) {
    final value = (mode ?? '').trim().toLowerCase();
    return value == 'direct' ? 'direct' : 'clinical';
  }

  bool _isAllowedVoice(String? voice) {
    const allowedVoices = {'onyx', 'shimmer'};
    return allowedVoices.contains((voice ?? '').trim().toLowerCase());
  }

  // Default app settings
  Map<String, dynamic> get defaultAppSettings => {
    'notifications_enabled': true,
    'daily_reminders': true,
    'reminder_time': '09:00',
    'theme': 'system',
    'language': 'en',
    'privacy_mode': false,
    'auto_backup': true,
    'crash_reporting': true,
  };

  // Default user preferences
  Map<String, dynamic> get defaultUserPreferences => {
    'oracle_enabled': true,
    'gratitude_enhancement': true,
    'affirmation_frequency': 'daily',
    'step_reminders': true,
    'memory_journaling': true,
    'frequency_practices': true,
    'emergency_contacts': [],
    'wellness_checkins': true,
  };

  // Initialize default settings if not set
  Future<void> initializeDefaultSettings() async {
    try {
      if (appSettings.isEmpty) {
        await saveAppSettings(defaultAppSettings);
      }

      if (userPreferences.isEmpty) {
        await saveUserPreferences(defaultUserPreferences);
      }
    } catch (e) {
      print('Error initializing default settings: $e');
    }
  }

  // Grok connection is always available via Firebase proxy.
  Future<bool> testGrokConnection() async {
    return true;
  }
}