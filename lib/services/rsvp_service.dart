import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/rsvp_model.dart';

class RsvpService {
  CollectionReference<Map<String, dynamic>> _rsvps(String eventId) =>
      FirebaseFirestore.instance.collection('events/$eventId/rsvps');

  Stream<List<RsvpModel>> getRsvps(String eventId) {
    return _rsvps(eventId).snapshots().map(
      (s) => s.docs.map(RsvpModel.fromDoc).toList(),
    );
  }

  Future<void> setRsvp(
    String eventId,
    String userId,
    String displayName,
    RsvpStatus status,
  ) async {
    final rsvp = RsvpModel(
      userId: userId,
      displayName: displayName,
      status: status,
      updatedAt: DateTime.now(),
    );
    await _rsvps(eventId).doc(userId).set(rsvp.toMap());

    final all = await _rsvps(eventId).get();
    var going = 0;
    var maybe = 0;

    for (final d in all.docs) {
      final s = d.data()['status'] as String?;
      if (s == 'going') {
        going++;
      }
      if (s == 'maybe') {
        maybe++;
      }
    }

    await FirebaseFirestore.instance.collection('events').doc(eventId).update({
      'goingCount': going,
      'maybeCount': maybe,
    });
  }
}

