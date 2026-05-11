// lib/core/services/sober_signal_notification_router.dart

import 'package:get/get.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../features/sober_signal/presentation/controllers/sober_signal_controller.dart';
import '../../features/sober_signal/presentation/pages/sos_help_page.dart';

class SoberSignalNotificationRouter {
  static final SoberSignalController _signalController =
      Get.find<SoberSignalController>();

  /// Call this once in main.dart
  static void initialize() {
    // Tapped notifications
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Foreground notifications (in-app)
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
  }

  /// User taps a notification (SOS or SOS_CHAT)
  static void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;
    final type = data['type'];
    final eventId = data['eventId'] ?? '';
    final signalId = data['signalId'] ?? '';

    final lat = double.tryParse(data['sosLat'] ?? data['lat'] ?? '') ?? 0;
    final lng = double.tryParse(data['sosLng'] ?? data['lng'] ?? '') ?? 0;

    // Ensure navigation logic is applied
    _signalController.handleIncomingSosNavigation(
      eventId: eventId,
      lat: lat,
      lng: lng,
    );

    // Open the SOS help page
    Get.to(
      () =>
          SosHelpPage(eventId: eventId, signalId: signalId, lat: lat, lng: lng),
    );
  }

  /// When app is open in foreground
  static void _handleForegroundMessage(RemoteMessage message) {
    final data = message.data;
    final type = data['type'];

    if (type == 'sos' || type == 'sos_chat') {
      // Show a snackbar for foreground alerts
      Get.snackbar(
        message.notification?.title ?? 'SOS Alert',
        message.notification?.body ?? '',
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}
