import 'package:get/get.dart';

/// Simple event model used by Events Portal & SoberEventsPage
class PortalEvent {
  final String name;
  final String location;
  final String type; // "Sober Event", "Festival", etc.
  final bool isSober;

  PortalEvent({
    required this.name,
    required this.location,
    required this.type,
    required this.isSober,
  });
}

class EventsPortalController extends GetxController {
  // ───────────────── SINGLETON SETUP ─────────────────
  // This ensures that wherever you use EventsPortalController(),
  // you always get the SAME instance (so events are shared).
  static final EventsPortalController _instance =
      EventsPortalController._internal();

  factory EventsPortalController() => _instance;

  EventsPortalController._internal();

  /// Optional convenience getter: EventsPortalController.to
  static EventsPortalController get to => _instance;

  // ───────────────── STATE ─────────────────

  /// Internal reactive list of all events (sober + non-sober)
  final RxList<PortalEvent> _events = <PortalEvent>[].obs;

  /// Expose as read-only list if you want
  List<PortalEvent> get events => _events;

  /// Add a new event (called from EventsPortalPage)
  void addEvent({
    required String name,
    required String location,
    required String type,
  }) {
    final isSober = type == 'Sober Event';

    _events.add(
      PortalEvent(name: name, location: location, type: type, isSober: isSober),
    );
  }

  /// Filtered view: only sober events
  List<PortalEvent> get soberEvents => _events.where((e) => e.isSober).toList();

  /// Filtered view: only non-sober events
  List<PortalEvent> get nonSoberEvents =>
      _events.where((e) => !e.isSober).toList();
}
