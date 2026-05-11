import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

/// Simple event model used by Events Portal & SoberEventsPage
class PortalEvent {
  final String id; // Firestore doc id
  final String name;
  final String location;
  final String type; // "Sober Event", "Festival", etc.
  final bool isSober; // classification: sober vs non-sober
  final DateTime date; // calendar date of event (no time component)
  final String? imageUrl; // URL of uploaded event image

  PortalEvent({
    required this.id,
    required this.name,
    required this.location,
    required this.type,
    required this.isSober,
    required this.date,
    this.imageUrl,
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
      imageUrl: data['imageUrl'] as String?,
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
      'imageUrl': imageUrl,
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

  // Firebase Storage reference
  final FirebaseStorage _storage = FirebaseStorage.instance;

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

  /// Upload image to Firebase Storage and return the download URL
  Future<String?> _uploadEventImage(File imageFile, String eventId) async {
    try {
      // Create a unique file path in storage
      final String fileName =
          'event_${eventId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference storageRef = _storage.ref().child(
        'event_images/$fileName',
      );

      // Upload the file
      final UploadTask uploadTask = storageRef.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;

      // Get the download URL
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  /// Write a new event to Firestore
  Future<void> addEvent({
    required String name,
    required String location,
    required String type,
    required bool isSober,
    required DateTime date,
    File? imageFile,
  }) async {
    try {
      // First, create the event document to get an ID
      final docRef = await _eventsCol.add({
        'name': name,
        'location': location,
        'type': type,
        'isSober': isSober,
        'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // If there's an image, upload it and update the document
      if (imageFile != null) {
        final imageUrl = await _uploadEventImage(imageFile, docRef.id);
        if (imageUrl != null) {
          await docRef.update({'imageUrl': imageUrl});
        }
      }

      // No need to manually push into _events; the snapshot listener will update it.
    } catch (e) {
      print('Error adding event: $e');
      rethrow;
    }
  }

  /// Delete an event (including its image from storage)
  Future<void> deleteEvent(String eventId, String? imageUrl) async {
    try {
      // Delete the Firestore document
      await _eventsCol.doc(eventId).delete();

      // If there's an image, delete it from storage
      if (imageUrl != null && imageUrl.isNotEmpty) {
        try {
          final Reference imageRef = _storage.refFromURL(imageUrl);
          await imageRef.delete();
        } catch (e) {
          print('Error deleting image: $e');
        }
      }
    } catch (e) {
      print('Error deleting event: $e');
      rethrow;
    }
  }
}
