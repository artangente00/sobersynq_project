import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:sober_synq/models/event_model.dart';
import '../pages/sober_signal_responder_page.dart';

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
  final _functions = FirebaseFunctions.instanceFor(region: 'us-central1');
  final _db = FirebaseFirestore.instance;

  // --------- state ---------
  final RxBool locationPermissionGranted = false.obs;
  final RxBool isCheckingIn = false.obs;
  final RxBool isCheckedIn = false.obs; // geofenced "sober_events" check-in
  final RxBool isSendingSOS = false.obs;
  final RxBool isBeaconActive = false.obs;

  // ?? NEW: screen dim/bright overlay opacity (0.0 = normal, 1.0 = fully dark)
  final RxDouble sosScreenDimOpacity = 0.0.obs;

  final RxString statusMessage =
      'Find a nearby sober-friendly event to check in.'.obs;

  final Rx<SoberEvent?> currentEvent = Rx<SoberEvent?>(null);
  final RxList<SoberEvent> nearbyEvents = <SoberEvent>[].obs;
  final RxList<SosSignal> activeSignals = <SosSignal>[].obs;
  final RxnString activeSignalId = RxnString(null);
  final RxString activeSignalStatus = 'idle'.obs;
  final RxInt responderCount = 0.obs;
  final RxInt notifiedCount = 0.obs;
  final RxInt signalElapsedSeconds = 0.obs;
  final RxInt requesterStep = 1.obs;

  // generic "portal events" check-in tracking
  final RxnString lastCheckedInEventId = RxnString(null);
  final RxnString lastCheckedInEventName = RxnString(null);
  final RxnString pendingCheckInEventId = RxnString(null);

  // used when navigating from an SOS notification
  final RxnString selectedSosEventId = RxnString(null);
  final Rxn<double> selectedSosLat = Rxn<double>();
  final Rxn<double> selectedSosLng = Rxn<double>();

  StreamSubscription<QuerySnapshot>? _sosSub;
  StreamSubscription<DocumentSnapshot>? _signalSub;
  StreamSubscription<QuerySnapshot>? _responderSignalSub;
  Timer? _signalElapsedTimer;

  // ?? NEW: timer + phase for screen dimming loop
  Timer? _sosDimTimer;
  bool _isDimPhase = false;

  // Demo-style fallback timers (for UI flow parity)
  Timer? _demoResponderTimer;

  @override
  void onInit() {
    super.onInit();
    _ensureLocationPermission();
  }

  @override
  void onClose() {
    _sosSub?.cancel();
    _signalSub?.cancel();
    _responderSignalSub?.cancel();
    _sosDimTimer?.cancel(); // ?? NEW: stop dim loop
    _demoResponderTimer?.cancel();
    super.onClose();
  }

  // ----------------- LOCATION / GEOFENCE (AC 8.1) -----------------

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
          event.radiusMeters,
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

  double _distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
    double radius,
  ) {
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

  // ----------------- CHECK-IN: GEOFENCED SOBER EVENTS -----------------

  Future<void> checkInToEvent(SoberEvent event) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to use Sober Signal.';
      Get.snackbar(
        'Login required',
        'Please sign in to check in.',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    print(
      'DEBUG[SS]: checkInToEvent called for eventId=${event.id}, uid=${user.uid}',
    );

    try {
      if (isCheckingIn.value) {
        return;
      }
      pendingCheckInEventId.value = event.id;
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
        await _updateUserLocation(
          uid: user.uid,
          eventId: event.id,
          eventName: event.name,
          lat: position.latitude,
          lng: position.longitude,
        );
      }

      // 1) Local state for geofenced flow
      currentEvent.value = event;
      isCheckedIn.value = true;

      // Also sync generic tracking used by the UI & SOS
      lastCheckedInEventId.value = event.id;
      lastCheckedInEventName.value = event.name;

      statusMessage.value =
          'You are checked into ${event.name}. SOS is ready if you need it.';
      requesterStep.value = 1;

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

      // 4) Global "user_locations" ? latest known location per user
      final userLocationRef = _db.collection('user_locations').doc(user.uid);

      await userLocationRef.set({
        'uid': user.uid,
        'activeEventId': event.id,
        'activeEventName': event.name,
        'lastEventId': event.id,
        'lastEventName': event.name,
        'isCheckedIn': true,
        'lastCheckinAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      // 5) Mirror into global event_checkins collection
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
      _startResponderListener(event.id);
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
      activeSignalId.value = null;
      activeSignalStatus.value = 'idle';
      responderCount.value = 0;
      _sosSub?.cancel();
      _signalSub?.cancel();
      _responderSignalSub?.cancel();
      activeSignals.clear();
      stopBeacon(); // ?? also stops screen dim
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
    activeSignalId.value = null;
    activeSignalStatus.value = 'idle';
    responderCount.value = 0;
    notifiedCount.value = 0;
    signalElapsedSeconds.value = 0;
    _sosSub?.cancel();
    _signalSub?.cancel();
    _responderSignalSub?.cancel();
    activeSignals.clear();
    stopBeacon(); // ?? also stops screen dim
    statusMessage.value = 'You have checked out of the event.';
  }

  // ----------------- CHECK-IN: PORTAL-SUPPORTED EVENTS (SoberEventsPage) -----------------

  Future<void> checkInToPortalEvent(dynamic event) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to check in.';
      Get.snackbar(
        'Login required',
        'Please sign in to check in.',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      if (isCheckingIn.value) {
        return;
      }
      pendingCheckInEventId.value = event.id as String?;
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
        await _updateUserLocation(
          uid: user.uid,
          eventId: eventId,
          eventName: eventName,
          lat: position.latitude,
          lng: position.longitude,
        );
      }

      // 1) Ensure a sober_events/{eventId} doc exists
      await _db.collection('sober_events').doc(eventId).set({
        'name': eventName,
        'description': eventLocation ?? '',
        'type': eventType ?? 'Sober Event',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      print('DEBUG[SS]: ensured sober_events/$eventId base doc');

      // 2) Per-event check-in doc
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

      // 3) Per-event attendee record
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

      // 4) Global "user_locations"
      final userLocationRef = _db.collection('user_locations').doc(user.uid);

      await userLocationRef.set({
        'uid': user.uid,
        'activeEventId': eventId,
        'activeEventName': eventName,
        'lastEventId': eventId,
        'lastEventName': eventName,
        'isCheckedIn': true,
        'lastCheckinAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      // 5) Global event_checkins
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

      _subscribeToSosSignals(eventId);
      _startResponderListener(eventId);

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
      pendingCheckInEventId.value = null;
      isCheckingIn.value = false;
    }
  }

  String _geohashFor(double lat, double lng, {int precision = 9}) {
    const base32 = '0123456789bcdefghjkmnpqrstuvwxyz';
    final clampedLat = lat.clamp(-90.0, 90.0) as double;
    final clampedLng = lng.clamp(-180.0, 180.0) as double;

    var latRange = [-90.0, 90.0];
    var lngRange = [-180.0, 180.0];
    var isEven = true;
    var bit = 0;
    var ch = 0;
    final geohash = StringBuffer();

    while (geohash.length < precision) {
      if (isEven) {
        final mid = (lngRange[0] + lngRange[1]) / 2;
        if (clampedLng > mid) {
          ch |= 1 << (4 - bit);
          lngRange[0] = mid;
        } else {
          lngRange[1] = mid;
        }
      } else {
        final mid = (latRange[0] + latRange[1]) / 2;
        if (clampedLat > mid) {
          ch |= 1 << (4 - bit);
          latRange[0] = mid;
        } else {
          latRange[1] = mid;
        }
      }

      isEven = !isEven;
      if (bit < 4) {
        bit++;
      } else {
        geohash.write(base32[ch]);
        bit = 0;
        ch = 0;
      }
    }

    return geohash.toString();
  }

  Future<void> _updateUserLocation({
    required String uid,
    required String eventId,
    required String eventName,
    required double lat,
    required double lng,
  }) async {
    final geohash = _geohashFor(lat, lng);
    await _db.collection('user_locations').doc(uid).set({
      'uid': uid,
      'activeEventId': eventId,
      'activeEventName': eventName,
      'isCheckedIn': true,
      'geohash': geohash,
      'location': {
        'lat': lat,
        'lng': lng,
        'accuracy': null,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> checkInToPlannerEvent(EventModel event) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to check in.';
      Get.snackbar(
        'Login required',
        'Please sign in to check in.',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      if (isCheckingIn.value) {
        return;
      }
      pendingCheckInEventId.value = event.id;
      isCheckingIn.value = true;

      final String eventId = event.id;
      final String eventName = event.title;
      final String? eventLocation =
          event.location.isNotEmpty ? event.location : null;
      final String eventType =
          event.eventStyle.isNotEmpty ? event.eventStyle : 'Event';

      final position = await _getCurrentPosition();

      Map<String, dynamic>? geoData;
      if (position != null) {
        geoData = {
          'lat': position.latitude,
          'lng': position.longitude,
          'accuracy': position.accuracy,
        };
        await _updateUserLocation(
          uid: user.uid,
          eventId: event.id,
          eventName: event.title,
          lat: position.latitude,
          lng: position.longitude,
        );
      }

      await _db.collection('sober_events').doc(eventId).set({
        'name': eventName,
        'description': eventLocation ?? '',
        'type': eventType,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final checkinDoc = <String, dynamic>{
        'uid': user.uid,
        'checkedInAt': FieldValue.serverTimestamp(),
        'lastActiveAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      };

      await _db
          .collection('sober_events')
          .doc(eventId)
          .collection('checkins')
          .doc(user.uid)
          .set(checkinDoc, SetOptions(merge: true));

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
        'eventType': eventType,
        'isSober': true,
        'isCheckedIn': true,
        'checkedInAt': FieldValue.serverTimestamp(),
        'lastUpdatedAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      final userLocationRef = _db.collection('user_locations').doc(user.uid);

      await userLocationRef.set({
        'uid': user.uid,
        'activeEventId': eventId,
        'activeEventName': eventName,
        'lastEventId': eventId,
        'lastEventName': eventName,
        'isCheckedIn': true,
        'lastCheckinAt': FieldValue.serverTimestamp(),
        if (geoData != null) 'location': geoData,
      }, SetOptions(merge: true));

      final globalCheckinRef =
          _db.collection('event_checkins').doc('${eventId}_${user.uid}');

      final globalCheckin = <String, dynamic>{
        'uid': user.uid,
        'eventId': eventId,
        'eventName': eventName,
        'eventLocation': eventLocation,
        'eventType': eventType,
        'isSober': true,
        'createdAt': FieldValue.serverTimestamp(),
        'eventDate': Timestamp.fromDate(event.date),
        if (geoData != null) 'location': geoData,
      };

      await globalCheckinRef.set(globalCheckin, SetOptions(merge: true));

      lastCheckedInEventId.value = eventId;
      lastCheckedInEventName.value = eventName;

      _subscribeToSosSignals(eventId);
      _startResponderListener(eventId);

      statusMessage.value = 'You checked in to $eventName.';
      requesterStep.value = 1;
    } catch (e, st) {
      print('ERROR[SS]: checkInToPlannerEvent failed: $e\n$st');
      statusMessage.value = 'Unable to check in: $e';
      Get.snackbar(
        'Check-in failed',
        e.toString(),
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      pendingCheckInEventId.value = null;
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
    activeSignalId.value = null;
    activeSignalStatus.value = 'idle';
    responderCount.value = 0;
    _sosSub?.cancel();
    _signalSub?.cancel();
    _responderSignalSub?.cancel();
    activeSignals.clear();
    stopBeacon(); // ?? also stops screen dim
    statusMessage.value = 'Find a nearby sober-friendly event to check in.';

    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('user_locations').doc(user.uid).set({
        'activeEventId': null,
        'activeEventName': null,
        'isCheckedIn': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  // ----------------- SOS ACTION (AC 8.2 & 8.3) -----------------

  Future<void> triggerSOS({String? customMessage}) async {
    final user = _auth.currentUser;
    if (user == null) {
      statusMessage.value = 'You must be logged in to send SOS.';
      Get.snackbar(
        'Login required',
        'Please sign in to use Sober Signal.',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    String? eventId = currentEvent.value?.id ?? lastCheckedInEventId.value;
    String? eventName =
        currentEvent.value?.name ?? lastCheckedInEventName.value;

    if (eventId == null || eventName == null) {
      statusMessage.value =
          'Check into an event first to use Sober Signal SOS.';
      Get.snackbar(
        'Check in required',
        'Please check into an event first.',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    isSendingSOS.value = true;

    try {
      final position = await _getCurrentPosition();
      if (position == null) {
        isSendingSOS.value = false;
        return;
      }

      responderCount.value = 0;
      notifiedCount.value = 0;

      final requestRef = await _db.collection('sober_signal_requests').add({
        'requesterUid': user.uid,
        'eventId': eventId,
        'eventName': eventName,
        'eventLocation': currentEvent.value?.description ?? '',
        'radiusMeters': 150,
        'lat': position.latitude,
        'lng': position.longitude,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
      // Listen for signalId created by the proxy function (non-blocking)
      StreamSubscription<DocumentSnapshot>? requestSub;
      Timer? timeout;

      void stopWait() {
        requestSub?.cancel();
        timeout?.cancel();
      }

      requestSub = requestRef.snapshots().listen((snap) async {
        final data = snap.data() as Map<String, dynamic>?;
        final status = (data?['status'] ?? '').toString();
        final signalId = (data?['signalId'] ?? '').toString();
        final error = (data?['error'] ?? '').toString();

        if (status == 'error' && error.isNotEmpty) {
          stopWait();
          Get.snackbar(
            'SOS failed',
            error,
            snackPosition: SnackPosition.TOP,
          );
          return;
        }

        if (signalId.isNotEmpty) {
          activeSignalId.value = signalId;
          activeSignalStatus.value = 'active';
          _subscribeToSignal(signalId);
          stopWait();
        }
      });

      timeout = Timer(const Duration(seconds: 20), () async {
        stopWait();

        // Fallback: find an active signal created for this user + event.
        try {
          final fallback = await _db
              .collection('sober_signals')
              .where('requesterUid', isEqualTo: user.uid)
              .where('eventId', isEqualTo: eventId)
              .where('status', isEqualTo: 'active')
              .orderBy('createdAt', descending: true)
              .limit(1)
              .get();

          if (fallback.docs.isNotEmpty) {
            final signalId = fallback.docs.first.id;
            activeSignalId.value = signalId;
            activeSignalStatus.value = 'active';
            _subscribeToSignal(signalId);
            return;
          }
        } catch (_) {
          // ignore fallback errors
        }

        Get.snackbar(
          'Still connecting?',
          'We are waiting for the signal to be created. Please try again.',
          snackPosition: SnackPosition.TOP,
        );
      });

      // No flashing/dimming in demo parity

      statusMessage.value =
          'Sober Signal activated at $eventName. Help is on the way.';
    } catch (e, st) {
      print('ERROR[SS]: triggerSOS failed: $e\n$st');
      if (e is FirebaseFunctionsException && e.code == 'not-found') {
        statusMessage.value =
            'Sober Signal backend is not deployed yet.';
        Get.snackbar(
          'SOS failed',
          'Backend function not found. Deploy Cloud Functions first.',
          snackPosition: SnackPosition.TOP,
        );
      } else {
        statusMessage.value = 'Error sending SOS: $e';
        Get.snackbar(
          'SOS failed',
          e.toString(),
          snackPosition: SnackPosition.TOP,
        );
      }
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

  // ?? UPDATED: also stop screen dim when beacon is stopped
  void stopBeacon() {
    isBeaconActive.value = false;
    stopSosScreenDim();
  }

  // --------- Screen dim / bright logic ---------

  /// Start dim/bright loop: 5s dim, 5s bright, repeating
  void startSosScreenDim() {
    _sosDimTimer?.cancel(); // reset if already running

    _isDimPhase = true;
    sosScreenDimOpacity.value = 0.7; // dim

    _sosDimTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _isDimPhase = !_isDimPhase;
      sosScreenDimOpacity.value = _isDimPhase ? 0.7 : 0.0;
    });
  }

  /// Stop dim/bright loop and restore screen to normal
  void stopSosScreenDim() {
    _sosDimTimer?.cancel();
    sosScreenDimOpacity.value = 0.0;
  }

  void _startSignalElapsedTimer() {
    _signalElapsedTimer?.cancel();
    signalElapsedSeconds.value = 0;
    _signalElapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      signalElapsedSeconds.value += 1;
    });
  }

  void _stopSignalElapsedTimer() {
    _signalElapsedTimer?.cancel();
    _signalElapsedTimer = null;
  }

  void _startDemoResponderFallback() {
    _demoResponderTimer?.cancel();
    _demoResponderTimer = Timer(const Duration(seconds: 5), () {
      if (responderCount.value == 0) {
        responderCount.value = 1;
        if (requesterStep.value < 4) {
          requesterStep.value = 4;
        }
      }
    });
  }

  void _stopDemoResponderFallback() {
    _demoResponderTimer?.cancel();
    _demoResponderTimer = null;
  }

  void openConfirm() {
    requesterStep.value = 2;
  }

  Future<void> activateSignal({String? message}) async {
    await triggerSOS(customMessage: message);
    _startSignalElapsedTimer();
    requesterStep.value = 3;
  }

  void markResponderArrived() {
    if (requesterStep.value < 4) {
      requesterStep.value = 4;
    }
  }

  void goBackToBeacon() {
    requesterStep.value = 3;
  }

  Future<void> resolveSignalFlow() async {
    await resolveActiveSignal();
    _stopSignalElapsedTimer();
    requesterStep.value = 5;
  }

  void resetSignalFlow() {
    _stopSignalElapsedTimer();
    notifiedCount.value = 0;
    responderCount.value = 0;
    signalElapsedSeconds.value = 0;
    requesterStep.value = 1;
  }

  Future<void> cancelSignalFlow() async {
    await resolveActiveSignal();
    _stopSignalElapsedTimer();
    notifiedCount.value = 0;
    responderCount.value = 0;
    signalElapsedSeconds.value = 0;
    requesterStep.value = 1;
  }

  // ----------------- RECEIVING SOS (AC 8.4) -----------------

  void handleIncomingSosNavigation({
    required String eventId,
    double? lat,
    double? lng,
  }) {
    selectedSosEventId.value = eventId;
    selectedSosLat.value = lat;
    selectedSosLng.value = lng;

    _subscribeToSosSignals(eventId);
    _startResponderListener(eventId);

    statusMessage.value = 'A sober ally at this event needs support.';
  }

  void _subscribeToSosSignals(String eventId) {
    _sosSub?.cancel();
    _signalSub?.cancel();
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

  void _subscribeToSignal(String signalId) {
    _signalSub?.cancel();
    _signalSub = _db
        .collection('sober_signals')
        .doc(signalId)
        .snapshots()
        .listen((snap) {
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final responders = (data['responders'] as List?) ?? const [];
      responderCount.value = responders.length;
      final notified = data['notifiedCount'];
      if (notified is int) {
        notifiedCount.value = notified;
      }
    });
  }

  void _startResponderListener(String eventId) {
    final user = _auth.currentUser;
    if (user == null) return;

    _responderSignalSub?.cancel();
    _responderSignalSub = _db
        .collection('sober_signals')
        .where('eventId', isEqualTo: eventId)
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .listen((snap) {
      if (snap.docs.isEmpty) return;
      final doc = snap.docs.first;
      final data = doc.data();
      final requesterUid = (data['requesterUid'] ?? '').toString();
      if (requesterUid.isEmpty || requesterUid == user.uid) return;

      if (activeSignalId.value == doc.id) return;

      activeSignalId.value = doc.id;
      activeSignalStatus.value = 'active';
      Get.to(() => SoberSignalResponderPage(signalId: doc.id));
    });
  }

  Future<void> respondToSignal(String signalId) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final pos = await _getCurrentPosition();
    if (pos == null) return;
    await _db.collection('sober_signal_responses').add({
      'uid': user.uid,
      'signalId': signalId,
      'lat': pos.latitude,
      'lng': pos.longitude,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> resolveActiveSignal() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final signalId = activeSignalId.value;
    if (signalId == null || signalId.isEmpty) return;
    await _db.collection('sober_signal_resolves').add({
      'uid': user.uid,
      'signalId': signalId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    activeSignalStatus.value = 'resolved';
    stopBeacon();
    _stopDemoResponderFallback();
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












