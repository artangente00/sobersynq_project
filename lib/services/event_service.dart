import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

class EventService {
  final _col = FirebaseFirestore.instance.collection('events');

  Stream<List<EventModel>> getEvents() {
    return _col.orderBy('date').snapshots().map(
      (s) => s.docs.map(EventModel.fromDoc).toList(),
    );
  }

  Future<String> createEvent(EventModel event) async {
    final ref = await _col.add(event.toMap());
    return ref.id;
  }

  Future<void> updateCoverImage(String eventId, String url) async {
    await _col.doc(eventId).update({'coverImageUrl': url});
  }

  Future<void> deleteEvent(String eventId) async {
    await _col.doc(eventId).delete();
  }
}

