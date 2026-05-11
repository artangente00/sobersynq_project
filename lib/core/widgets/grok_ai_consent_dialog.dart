import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/config_service.dart';
import '../../routes/app_routes.dart';

class GrokAiConsentDialog extends StatefulWidget {
  const GrokAiConsentDialog({super.key});

  @override
  State<GrokAiConsentDialog> createState() => _GrokAiConsentDialogState();
}

class _GrokAiConsentDialogState extends State<GrokAiConsentDialog> {
  bool _doNotShow = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1E1B2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AI-Powered Support',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            RichText(
              text: TextSpan(
                style: const TextStyle(
                    color: Colors.white70, fontSize: 14, height: 1.5),
                children: [
                  const TextSpan(
                    text:
                        'SOBERSYNQ uses Grok AI (xAI) to power the Celion AI companion. '
                        "By tapping 'Agree & Continue,' you allow us to share your chat "
                        'messages, sobriety context, and Wellness Scores with xAI to '
                        'generate personalized responses. Your email, phone number, and '
                        'last name are never shared. AI responses are for informational '
                        'support only and do not constitute medical or psychological '
                        'advice. See our ',
                  ),
                  TextSpan(
                    text: 'Privacy Policy',
                    style: const TextStyle(
                      color: Color(0xFF8B5CF6),
                      fontSize: 14,
                      decoration: TextDecoration.underline,
                      decorationColor: Color(0xFF8B5CF6),
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => Get.toNamed(AppRoutes.privacyPolicy),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => setState(() => _doNotShow = !_doNotShow),
              child: Row(
                children: [
                  Checkbox(
                    value: _doNotShow,
                    onChanged: (v) => setState(() => _doNotShow = v ?? false),
                    activeColor: const Color(0xFF8B5CF6),
                    side: const BorderSide(color: Colors.white54),
                  ),
                  const Text(
                    'Do not show this again',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Get.offAllNamed(AppRoutes.home);
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () {
                    if (_doNotShow) {
                      Get.find<ConfigService>().saveGrokConsentDoNotShow();
                    }
                    Navigator.of(context).pop();
                  },
                  child: const Text('Agree & Continue', overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
