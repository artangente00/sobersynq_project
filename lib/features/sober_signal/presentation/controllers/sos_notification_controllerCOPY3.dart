import 'package:get/get.dart';

class SosAlert {
  final String eventId;
  final String signalId;
  final String eventName;
  final String senderUid;
  final double lat;
  final double lng;
  final DateTime receivedAt;
  bool read;

  SosAlert({
    required this.eventId,
    required this.signalId,
    required this.eventName,
    required this.senderUid,
    required this.lat,
    required this.lng,
    required this.receivedAt,
    this.read = false,
  });

  // Safely convert any dynamic value to double
  static double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0;
    }
    return 0;
  }

  factory SosAlert.fromMessage(Map<String, dynamic> data) {
    // Support ALL key variants
    final lat = _parseDouble(data['lat'] ?? data['latitude'] ?? data['sosLat']);

    final lng = _parseDouble(
      data['lng'] ?? data['longitude'] ?? data['sosLng'],
    );

    return SosAlert(
      eventId: (data['eventId'] ?? '') as String,
      signalId: (data['signalId'] ?? '') as String,
      eventName: (data['eventName'] ?? 'Sober event') as String,
      senderUid: (data['senderUid'] ?? '') as String,
      lat: lat,
      lng: lng,
      receivedAt: DateTime.now(),
    );
  }
}

class SosNotificationController extends GetxController {
  final alerts = <SosAlert>[].obs;

  bool get hasUnread => alerts.any((a) => !a.read);

  void addFromMessage(Map<String, dynamic> data) {
    final type = data['type'];

    // Accept both SOS and SOS_CHAT notifications
    if (type != 'sos' && type != 'sos_chat') {
      return;
    }

    final alert = SosAlert.fromMessage(data);

    // Debug log (remove later if you want)
    print(
      'NOTIF RECEIVED → type=$type | lat=${alert.lat}, lng=${alert.lng}, signalId=${alert.signalId}',
    );

    // Optional de-duplication by signal & type
    if (alert.signalId.isNotEmpty) {
      final idx = alerts.indexWhere(
        (a) => a.signalId == alert.signalId && a.eventId == alert.eventId,
      );

      if (idx >= 0) {
        alerts[idx] = alert;
        alerts.refresh();
        return;
      }
    }

    alerts.insert(0, alert);
  }

  void markAllRead() {
    for (final a in alerts) {
      a.read = true;
    }
    alerts.refresh();
  }
}
