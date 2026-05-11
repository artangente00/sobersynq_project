import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/config_service.dart';
import '../widgets/grok_ai_consent_dialog.dart';

/// Shows the Grok AI consent dialog if the user has not opted to hide it.
void maybeShowGrokConsent() {
  try {
    final config = Get.find<ConfigService>();
    debugPrint('[GrokConsentHelper] grokConsentDoNotShow=${config.grokConsentDoNotShow.value}');
    if (config.grokConsentDoNotShow.value) return;
    showDialog(
      context: Get.context!,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      useRootNavigator: true,
      builder: (_) => const GrokAiConsentDialog(),
    );
  } catch (e) {
    debugPrint('[GrokConsentHelper] failed to show consent dialog: $e');
  }
}
