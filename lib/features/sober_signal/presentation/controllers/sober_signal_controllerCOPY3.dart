import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

/// Simple event model (large-scale events / venues)
class SoberEvent {
  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final double radiusMeters; // geofence radius

  SoberEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  factory SoberEvent.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SoberEvent(
      id: doc.id,
      name: data['name'] ?? 'Event',
      description: data['description'] ?? '',
      latitude: (data['lat'] ?? 0).toDouble(),
      longitude: (data['lng'] ?? 0).toDouble(),
      radiusMeters: (data['radiusMeters'] ?? 300).toDouble(),
    );
  }
}

/// Incoming SOS signal
class SosSignal {
  final String id;
  final String eventId;
  final String senderUid;
  final String? senderName;
  final String? message;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final bool resolved;

  SosSignal({
    required this.id,
    required this.eventId,
    required this.senderUid,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.resolved,
    this.senderName,
    this.message,
  });

  factory SosSignal.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SosSignal(
      id: doc.id,
      eventId: data['eventId'] ?? '',
      senderUid: data['senderUid'] ?? '',
      senderName: data['senderName'] as String?,
      message: data['message'] as String?,
      latitude: (data['lat'] ?? 0).toDouble(),
      longitude: (data['lng'] ?? 0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      resolved: data['resolved'] ?? false,
    );
  }
}

class SoberSignalController extends GetxController {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // ───────── state ─────────
  final RxBool locationPermissionGranted = false.obs;
  final RxBool isCheckingIn = false.obs;
  final RxBool isCheckedIn = false.obs; // geofenced "sober_events" check-in
  final RxBool isSendingSOS = false.obs;
  final RxBool isBeaconActive = false.obs;

  final RxString statusMessage =
      'Find a nearby sober-friendly event to check in.'.obs;

  final Rx<SoberEvent?> currentEvent = Rx<SoberEvent?>(null);
  final RxList<SoberEvent> nearbyEvents = <SoberEvent>[].obs;
  final RxList<SosSignal> activeSignals = <SosSignal>[].obs;

  // generic "portal events" check-in tracking
  final RxnString lastCheckedInEventId = RxnString(null);
  final RxnString lastCheckedInEventName = RxnString(null);

  // used when navigating from an SOS notification
  final RxnString selectedSosEventId = RxnString(null);
  final Rxn<double> selectedSosLat = Rxn<double>();
  final Rxn<double> selectedSosLng = Rxn<double>();

  StreamSubscription<QuerySnapshot>? _sosSub;

  @override
  void onInit() {
    super.onInit();
    _ensureLocationPermission();
  }

  @override
  void onClose() {
    _sosSub?.cancel();
    super.onClose();
  }

  // ───────────────── LOCATION / GEOFENCE (AC 8.1) ─────────────────

  Future<void> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      statusMessage.value =
          'Location services are disabled. Please enable them to use Sober Signal.';
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied) {
      statusMessage.value =
          'Location permission is denied. Please enable it in Settings.';
      locationPermissionGranted.value = false;
      return;
    }

    locationPermissionGranted.value = true;
    await loadNearbyEvents();
  }

  Future<Position?> _getCurrentPosition() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      print(
        'DEBUG[SS]: current position lat=${pos.latitude}, lng=${pos.longitude}',
      );
      return pos;
    } catch (e) {
      print('ERROR[SS]: _getCurrentPosition failed: $e');
      statusMessage.value = 'Unable to get current location: $e';
      return null;
    }
  }

  /// Load events from Firestore and filter by distance to user
  Future<void> loadNearbyEvents() async {
    if (!locationPermissionGranted.value) return;

    isCheckingIn.value = true;
    final position = await _getCurrentPosition();
    if (position == null) {
      isCheckingIn.value = false;
      return;
    }

    try {
      print('DEBUG[SS]: loading sober_events for nearby check');
      final snap = await _db.collection('sober_events').get();
      final all = snap.docs.map((d) => SoberEvent.fromDoc(d)).toList();

      final double userLat = position.latitude;
      final double userLng = position.longitude;

      final List<SoberEvent> inRange = [];
      for (final event in all) {
        final distance = _distanceMeters(
          userLat,
          userLng,
          event.latitude,
          event.longitude,
        );
        if (distance <= event.radiusMeters) {
          inRange.add(event);
        }
      }

      print('DEBUG[SS]: found ${inRange.length} events in geofence');
      nearbyEvents.assignAll(inRange);

      if (inRange.isEmpty) {
        statusMessage.value =
            'No recognized events near you right now.\nYou can still stay close to your tools and community.';
      } else {
        statusMessage.value =
            'You are near ${inRange.length} sober-friendly event(s). Check in to activate Sober Signal.';
      }
    } catch (e) {
      print('ERROR[SS]: loadNearbyEvents failed: $e');
      statusMessage.value = 'Error loading events: $e';
    } finally {
      isCheckingIn.value = false;
    }
  }

  double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371000.0; // meters
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(1 - a), sqrt(a));
    return earthRadius * c;
  }

  double _degToRad(double deg) => deg * pi / 180.0;

  // ───────────────── CHECK-IN: GEOFENCED SOBER EVENTS ─────────────────

  Future<void> checkInToEvent(SoberEvent event) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to use Sober Signal.';
      return;
    }

    print(
      'DEBUG[SS]: checkInToEvent called for eventId=${event.id}, uid=${user.uid}',
    );

    try {
      isCheckingIn.value = true;

      // 0) Grab position (optional)
      final position = await _getCurrentPosition();

      Map<String, dynamic>? geoData;
      if (position != null) {
        geoData = {
          'lat': position.latitude,
          'lng': position.longitude,
          'accuracy': position.accuracy,
        };
      }

      // 1) Local state for geofenced flow
      currentEvent.value = event;
      isCheckedIn.value = true;

      // Also sync generic tracking used by the UI & SOS
      lastCheckedInEventId.value = event.id;
      lastCheckedInEventName.value = event.name;

      statusMessage.value =
          'You are checked into ${event.name}. SOS is ready if you need it.';

      // 2) Per-event check-in doc under sober_events/{eventId}/checkins/{uid}
      print('DEBUG[SS]: writing sober_events/${event.id}/checkins/${user.uid}');
      final checkinDoc = <String, dynamic>{
        'uid': user.uid,
        'checkedInAt': FieldValue.serverTimestamp(),
        'lastActiveAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      };
      await _db
          .collection('sober_events')
          .doc(event.id)
          .collection('checkins')
          .doc(user.uid)
          .set(checkinDoc, SetOptions(merge: true));
      print('DEBUG[SS]: wrote per-event checkin OK');

      // 3) Per-event attendee record (latest location, overwriting each time)
      final attendeeRef = _db
          .collection('sober_events')
          .doc(event.id)
          .collection('event_attendees')
          .doc(user.uid);

      await attendeeRef.set({
        'uid': user.uid,
        'eventId': event.id,
        'eventName': event.name,
        'eventDescription': event.description,
        'isSober': true,
        'isCheckedIn': true,
        'checkedInAt': FieldValue.serverTimestamp(),
        'lastUpdatedAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      // 4) Global "user_locations" – latest known location per user
      final userLocationRef = _db.collection('user_locations').doc(user.uid);

      await userLocationRef.set({
        'uid': user.uid,
        'lastEventId': event.id,
        'lastEventName': event.name,
        'lastCheckinAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      // 5) Mirror into global event_checkins collection
      //    Use deterministic docId so we overwrite instead of add()
      final eventCheckinRef = _db
          .collection('event_checkins')
          .doc('${event.id}_${user.uid}');

      final eventCheckinData = <String, dynamic>{
        'uid': user.uid,
        'eventId': event.id,
        'eventName': event.name,
        'eventLocation': event.description,
        'eventType': 'Sober Event',
        'isSober': true,
        'createdAt': FieldValue.serverTimestamp(),
        'eventDate': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      };

      print(
        'DEBUG[SS]: setting event_checkins/${event.id}_${user.uid} with data=$eventCheckinData',
      );
      await eventCheckinRef.set(eventCheckinData, SetOptions(merge: true));
      print('DEBUG[SS]: event_checkins set OK');

      // 6) Listen for SOS for this event
      _subscribeToSosSignals(event.id);
    } catch (e, st) {
      print('ERROR[SS]: checkInToEvent failed: $e\n$st');
      statusMessage.value = 'Unable to check in: $e';
      Get.snackbar(
        'Check-in failed',
        e.toString(),
        snackPosition: SnackPosition.TOP,
      );
      isCheckedIn.value = false;
    } finally {
      isCheckingIn.value = false;
    }
  }

  Future<void> checkOut() async {
    final user = _auth.currentUser;
    final event = currentEvent.value;
    if (user == null || event == null) {
      currentEvent.value = null;
      isCheckedIn.value = false;
      lastCheckedInEventId.value = null;
      lastCheckedInEventName.value = null;
      _sosSub?.cancel();
      activeSignals.clear();
      isBeaconActive.value = false;
      statusMessage.value = 'You are not checked into any event.';
      return;
    }

    try {
      print('DEBUG[SS]: checkOut from eventId=${event.id}, uid=${user.uid}');
      await _db
          .collection('sober_events')
          .doc(event.id)
          .collection('checkins')
          .doc(user.uid)
          .delete();
    } catch (e) {
      print('ERROR[SS]: checkOut delete failed: $e');
    }

    currentEvent.value = null;
    isCheckedIn.value = false;
    lastCheckedInEventId.value = null;
    lastCheckedInEventName.value = null;
    _sosSub?.cancel();
    activeSignals.clear();
    isBeaconActive.value = false;
    statusMessage.value = 'You have checked out of the event.';
  }

  // ───────────────── CHECK-IN: PORTAL-SUPPORTED EVENTS (SoberEventsPage) ─────────────────

  /// Check-in coming from the portal-supported-events page (SoberEventsPage)
  /// Here we:
  ///  - ensure a sober_events/{eventId} doc exists (one UUID per event)
  ///  - add user to sober_events/{eventId}/checkins/{uid}
  ///  - mirror to event_checkins + user_locations + event_attendees
  ///  - update local "lastCheckedInEvent*" so SOS can use the same event
  Future<void> checkInToPortalEvent(dynamic event) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to check in.';
      return;
    }

    try {
      isCheckingIn.value = true;

      // PortalEvent fields as used in SoberEventsPage
      final String eventId = event.id as String;
      final String eventName = event.name as String;
      final String? eventLocation = (event.location is String)
          ? event.location as String
          : null;
      final String? eventType = (event.type is String)
          ? event.type as String
          : 'Sober Event';

      print('DEBUG[SS]: checkInToPortalEvent for eventId=$eventId');

      // 0) Get position (optional, for analytics / nearby helpers)
      final position = await _getCurrentPosition();

      Map<String, dynamic>? geoData;
      if (position != null) {
        geoData = {
          'lat': position.latitude,
          'lng': position.longitude,
          'accuracy': position.accuracy,
        };
      }

      // 1) Ensure a sober_events/{eventId} doc exists
      await _db.collection('sober_events').doc(eventId).set({
        'name': eventName,
        'description': eventLocation ?? '',
        'type': eventType ?? 'Sober Event',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      print('DEBUG[SS]: ensured sober_events/$eventId base doc');

      // 2) Per-event check-in doc under sober_events/{eventId}/checkins/{uid}
      final checkinDoc = <String, dynamic>{
        'uid': user.uid,
        'checkedInAt': FieldValue.serverTimestamp(),
        'lastActiveAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      };

      print('DEBUG[SS]: writing checkin doc for uid=${user.uid}');
      await _db
          .collection('sober_events')
          .doc(eventId)
          .collection('checkins')
          .doc(user.uid)
          .set(checkinDoc, SetOptions(merge: true));
      print('DEBUG[SS]: checkin write OK');

      // 3) Per-event attendee record (latest location, overwriting)
      final attendeeRef = _db
          .collection('sober_events')
          .doc(eventId)
          .collection('event_attendees')
          .doc(user.uid);

      await attendeeRef.set({
        'uid': user.uid,
        'eventId': eventId,
        'eventName': eventName,
        'eventLocation': eventLocation,
        'eventType': eventType ?? 'Sober Event',
        'isSober': true,
        'isCheckedIn': true,
        'checkedInAt': FieldValue.serverTimestamp(),
        'lastUpdatedAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      // 4) Global "user_locations" – latest known location per user
      final userLocationRef = _db.collection('user_locations').doc(user.uid);

      await userLocationRef.set({
        'uid': user.uid,
        'lastEventId': eventId,
        'lastEventName': eventName,
        'lastCheckinAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      // 5) Mirror into global event_checkins collection (for history/analytics)
      final globalCheckinRef = _db
          .collection('event_checkins')
          .doc('${eventId}_${user.uid}');

      final globalCheckin = <String, dynamic>{
        'uid': user.uid,
        'eventId': eventId,
        'eventName': eventName,
        'eventLocation': eventLocation,
        'eventType': eventType ?? 'Sober Event',
        'isSober': true,
        'createdAt': FieldValue.serverTimestamp(),
        'eventDate': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      };

      print(
        'DEBUG[SS]: setting event_checkins/${eventId}_${user.uid} with data=$globalCheckin',
      );
      await globalCheckinRef.set(globalCheckin, SetOptions(merge: true));

      // 6) Local state for SOS + UI
      lastCheckedInEventId.value = eventId;
      lastCheckedInEventName.value = eventName;

      // For portal events we *don’t* set currentEvent (no geofence coords),
      // but SOS still works via lastCheckedInEventId/name.
      _subscribeToSosSignals(eventId);

      statusMessage.value = 'You checked in to $eventName.';
    } catch (e, st) {
      print('ERROR[SS]: checkInToPortalEvent failed: $e\n$st');
      statusMessage.value = 'Unable to check in: $e';
      Get.snackbar(
        'Check-in failed',
        e.toString(),
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isCheckingIn.value = false;
    }
  }

  /// global "check out" that works for both flows
  Future<void> globalCheckOut() async {
    if (currentEvent.value != null) {
      // geofenced sober_events flow
      await checkOut();
      return;
    }

    lastCheckedInEventId.value = null;
    lastCheckedInEventName.value = null;
    statusMessage.value = 'Find a nearby sober-friendly event to check in.';
  }

  // ───────────────── SOS ACTION (AC 8.2 & 8.3) ─────────────────
  /// Sends an SOS with GPS + optional distress message.
  ///
  /// Because both geofenced and portal events share the same eventId under
  /// sober_events/{eventId}, we can use lastCheckedInEventId to find
  /// all checked-in users for notifications (via Cloud Function).
  Future<void> triggerSOS({String? customMessage}) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to send SOS.';
      return;
    }

    String? eventId = currentEvent.value?.id ?? lastCheckedInEventId.value;
    String? eventName =
        currentEvent.value?.name ?? lastCheckedInEventName.value;

    if (eventId == null || eventName == null) {
      statusMessage.value =
          'Check into an event first to use Sober Signal SOS.';
      return;
    }

    isSendingSOS.value = true;

    try {
      final position = await _getCurrentPosition();
      if (position == null) {
        isSendingSOS.value = false;
        return;
      }

      String senderName = user.displayName ?? 'Sober ally';
      try {
        final userDoc = await _db.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          senderName = data['displayName'] ?? senderName;
        }
      } catch (_) {}

      print('DEBUG[SS]: writing SOS under sober_events/$eventId/sos_signals');
      await _db
          .collection('sober_events')
          .doc(eventId)
          .collection('sos_signals')
          .add({
            'eventId': eventId,
            'eventName': eventName,
            'senderUid': user.uid,
            'senderName': senderName,
            'message': customMessage,
            'lat': position.latitude,
            'lng': position.longitude,
            'createdAt': FieldValue.serverTimestamp(),
            'resolved': false,
          });

      _startBeaconFlash();

      statusMessage.value =
          'SOS sent to sober allies at $eventName. Help is on the way.';
    } catch (e, st) {
      print('ERROR[SS]: triggerSOS failed: $e\n$st');
      statusMessage.value = 'Error sending SOS: $e';
      Get.snackbar(
        'SOS failed',
        e.toString(),
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isSendingSOS.value = false;
    }
  }

  void _startBeaconFlash() {
    isBeaconActive.value = true;

    Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (!isBeaconActive.value) {
        timer.cancel();
      } else {
        isBeaconActive.value = !isBeaconActive.value;
      }
    });
  }

  void stopBeacon() {
    isBeaconActive.value = false;
  }

  // ───────────────── RECEIVING SOS (AC 8.4) ─────────────────

  void handleIncomingSosNavigation({
    required String eventId,
    double? lat,
    double? lng,
  }) {
    selectedSosEventId.value = eventId;
    selectedSosLat.value = lat;
    selectedSosLng.value = lng;

    _subscribeToSosSignals(eventId);

    statusMessage.value = 'A sober ally at this event needs support.';
  }

  void _subscribeToSosSignals(String eventId) {
    _sosSub?.cancel();
    _sosSub = _db
        .collection('sober_events')
        .doc(eventId)
        .collection('sos_signals')
        .where('resolved', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
          activeSignals.assignAll(
            snap.docs.map((d) => SosSignal.fromDoc(d)).toList(),
          );
        });
  }

  Future<void> markSignalResolved(SosSignal signal) async {
    await _db
        .collection('sober_events')
        .doc(signal.eventId)
        .collection('sos_signals')
        .doc(signal.id)
        .update({'resolved': true});
  }
}
