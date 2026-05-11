import 'package:get/get.dart';

/// VAD service — Whisper-based transcription removed (no longer using OpenAI).
/// Native speech_to_text handles all voice input. This stub remains
/// so that any existing Get.put(VadService()) registrations still compile.
class VadService extends GetxService {
  /// Always returns null — Whisper VAD is no longer active.
  Future<String?> detectSpeechOnce({
    Duration maxDuration = const Duration(milliseconds: 1400),
    int sampleRate = 16000,
  }) async {
    return null;
  }
}
