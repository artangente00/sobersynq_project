import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Logs a user out after [timeoutDuration] of inactivity.
///
/// Usage:
///   - Call [resetTimer] from a root Listener on every pointer-down event.
///   - Call [start] after a successful login.
///   - Call [stop] when the user logs out (prevents double-signout).
class SessionTimeoutService extends GetxService {
  /// Idle time before auto sign-out. 30 min is appropriate for a recovery app —
  /// 15 min is too aggressive if someone is journaling or in a voice session.
  static const Duration timeoutDuration = Duration(minutes: 30);

  Timer? _timer;
  bool _active = false;

  /// Start the idle timer. Call this right after a successful sign-in.
  void start() {
    if (_active) return;
    _active = true;
    _scheduleTimeout();
  }

  /// Stop the timer (call on explicit sign-out so we don't double-sign-out).
  void stop() {
    _active = false;
    _timer?.cancel();
    _timer = null;
  }

  /// Reset the idle clock. Wire this to a root Listener.onPointerDown.
  void resetTimer() {
    if (!_active) return;
    _timer?.cancel();
    _scheduleTimeout();
  }

  void _scheduleTimeout() {
    _timer = Timer(timeoutDuration, _onTimeout);
  }

  void _onTimeout() {
    if (!_active) return;
    stop();
    if (kDebugMode) debugPrint('[SessionTimeout] Idle timeout — signing out');

    // Avoid doing any PHI in the snackbar message.
    Get.snackbar(
      'Session Expired',
      'You\'ve been signed out due to inactivity.',
      duration: const Duration(seconds: 4),
    );

    // Use dynamic lookup so this service has no hard dep on AuthController.
    try {
      // ignore: avoid_dynamic_calls
      Get.find(tag: 'AuthController').signOut();
    } catch (_) {
      // AuthController not registered (e.g. already logged out)
    }
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
