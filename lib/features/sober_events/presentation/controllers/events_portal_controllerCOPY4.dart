import 'package:get/get.dart';

/// Simple event model used by Events Portal & SoberEventsPage
class PortalEvent {
  final String name;
  final String location;
  final String type; // "Sober Event", "Festival", etc.
  final bool isSober; // classification: sober vs non-sober
  final DateTime date; // date of the event

  PortalEvent({
    required this.name,
    required this.location,
    required this.type,
    required this.isSober,
    required this.date,
  });
}

class EventsPortalController extends GetxController {
  // ───────────────── SINGLETON SETUP ─────────────────
  static final EventsPortalController _instance =
      EventsPortalController._internal();

  factory EventsPortalController() => _instance;

  EventsPortalController._internal();

  static EventsPortalController get to => _instance;

  // ───────────────── STATE ─────────────────

  final RxList<PortalEvent> _events = <PortalEvent>[].obs;

  List<PortalEvent> get events => _events;

  /// ✅ Updated: now accepts isSober and date
  void addEvent({
    required String name,
    required String location,
    required String type,
    required bool isSober,
    required DateTime date,
  }) {
    _events.add(
      PortalEvent(
        name: name,
        location: location,
        type: type,
        isSober: isSober,
        date: date,
      ),
    );
  }

  List<PortalEvent> get soberEvents => _events.where((e) => e.isSober).toList();

  List<PortalEvent> get nonSoberEvents =>
      _events.where((e) => !e.isSober).toList();
}
