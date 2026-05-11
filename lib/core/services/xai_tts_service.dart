// lib/core/services/xai_tts_service.dart
//
// XaiTTSService — stub. xAI Realtime WebSocket returns HTTP 400 and is
// no longer available. All TTS is handled by GoogleTTSService (Firebase proxy).

import 'dart:typed_data';
import 'package:get/get.dart';

class XaiTTSService extends GetxService {
  /// Always returns null — xAI Realtime is unavailable.
  /// Callers fall back to GoogleTTSService.
  Future<Uint8List?> synthesize(String text) async => null;
}
