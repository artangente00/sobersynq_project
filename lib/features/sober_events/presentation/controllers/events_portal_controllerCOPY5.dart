import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Simple event model used by Events Portal & SoberEventsPage
class PortalEvent {
  final String id; // Firestore doc id
  final String name;
  final String location;
  final String type; // "Sober Event", "Festival", etc.
  final bool isSober; // classification: sober vs non-sober
  final DateTime date; // calendar date of event (no time component)

  PortalEvent({
    required this.id,
    required this.name,
    required this.location,
    required this.type,
    required this.isSober,
    required this.date,
  });

  factory PortalEvent.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['date'] as Timestamp?;
    return PortalEvent(
      id: doc.id,
      name: data['name'] ?? '',
      location: data['location'] ?? '',
      type: data['type'] ?? '',
      isSober: data['isSober'] ?? false,
      date: ts != null ? ts.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'location': location,
      'type': type,
      'isSober': isSober,
      'date': Timestamp.fromDate(
        DateTime(date.year, date.month, date.day),
      ), // store as date-only
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class EventsPortalController extends GetxController {
  // ───────────────── SINGLETON SETUP ─────────────────
  static final EventsPortalController _instance =
      EventsPortalController._internal();

  factory EventsPortalController() => _instance;

  EventsPortalController._internal();

  static EventsPortalController get to => _instance;

  // Firestore collection (change the name if you like)
  final CollectionReference<Map<String, dynamic>> _eventsCol = FirebaseFirestore
      .instance
      .collection('events');

  // ───────────────── STATE ─────────────────

  final RxList<PortalEvent> _events = <PortalEvent>[].obs;

  List<PortalEvent> get events => _events;

  List<PortalEvent> get soberEvents => _events.where((e) => e.isSober).toList();

  List<PortalEvent> get nonSoberEvents =>
      _events.where((e) => !e.isSober).toList();

  @override
  void onInit() {
    super.onInit();

    // Listen to Firestore collection and keep local list in sync
    _eventsCol.orderBy('date').snapshots().listen((snapshot) {
      final list = snapshot.docs
          .map((doc) => PortalEvent.fromDoc(doc))
          .toList();
      _events.assignAll(list);
    });
  }

  /// Write a new event to Firestore
  Future<void> addEvent({
    required String name,
    required String location,
    required String type,
    required bool isSober,
    required DateTime date,
  }) async {
    final event = PortalEvent(
      id: '',
      name: name,
      location: location,
      type: type,
      isSober: isSober,
      date: date,
    );

    await _eventsCol.add(event.toMap());
    // No need to manually push into _events; the snapshot listener will update it.
  }
}
