// lib/core/services/firebase_messaging_service.dart

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';

import 'package:sober_synq/features/sober_signal/presentation/controllers/sober_signal_controller.dart';
import 'package:sober_synq/features/sober_signal/presentation/pages/sos_help_page.dart';
import '../../routes/app_routes.dart';

final SoberSignalController soberSignalController =
    Get.find<SoberSignalController>();

/// Handle taps on push notifications related to Sober Signal
void handleSoberSynqMessageClick(RemoteMessage message) {
  final data = message.data;
  final type = data['type'];

  // ───────── Original SOS notification ─────────
  if (type == 'sos') {
    final eventId = data['eventId'] ?? '';
    final signalId = data['signalId'] ?? '';
    final lat = double.tryParse(data['lat'] ?? data['sosLat'] ?? '') ?? 0;
    final lng = double.tryParse(data['lng'] ?? data['sosLng'] ?? '') ?? 0;

    soberSignalController.handleIncomingSosNavigation(
      eventId: eventId,
      lat: lat,
      lng: lng,
    );

    Get.to(
      () =>
          SosHelpPage(eventId: eventId, signalId: signalId, lat: lat, lng: lng),
    );
  }

  // ───────── Follow-up SOS chat message ─────────
  if (type == 'sos_chat') {
    final eventId = data['eventId'] ?? '';
    final signalId = data['signalId'] ?? '';
    final lat = double.tryParse(data['sosLat'] ?? data['lat'] ?? '') ?? 0;
    final lng = double.tryParse(data['sosLng'] ?? data['lng'] ?? '') ?? 0;

    soberSignalController.handleIncomingSosNavigation(
      eventId: eventId,
      lat: lat,
      lng: lng,
    );

    Get.to(
      () =>
          SosHelpPage(eventId: eventId, signalId: signalId, lat: lat, lng: lng),
    );
  }

  if (type == 'direct_message') {
    final fromUid = data['d_fromUid'] ?? data['fromUid'] ?? '';
    final fromName = data['d_fromName'] ?? data['fromName'] ?? 'New message';
    Get.toNamed(
      AppRoutes.directMessage,
      arguments: {'peerUid': fromUid, 'peerName': fromName},
    );
  }

  if (type == 'celion_checkin') {
    Get.toNamed(AppRoutes.celionChat);
  }
}

/// Call this once in `main.dart` after Get/Firebase are ready.
Future<void> setupSoberSynqMessaging() async {
  // When app is opened from background by tapping a notification
  FirebaseMessaging.onMessageOpenedApp.listen(handleSoberSynqMessageClick);

  // When app is opened from a terminated state by tapping a notification
  final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMsg != null) {
    handleSoberSynqMessageClick(initialMsg);
  }
}
