import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';

class MessageService {
  CollectionReference<Map<String, dynamic>> _msgs(String eventId) =>
      FirebaseFirestore.instance.collection('events/$eventId/messages');

  Stream<List<MessageModel>> getMessages(String eventId) {
    return _msgs(eventId)
        .orderBy('sentAt')
        .snapshots()
        .map((s) => s.docs.map(MessageModel.fromDoc).toList());
  }

  Future<void> sendMessage(
    String eventId,
    String senderId,
    String senderName,
    String text,
  ) async {
    await _msgs(eventId).add(
      MessageModel(
        id: '',
        senderId: senderId,
        senderName: senderName,
        text: text,
        sentAt: DateTime.now(),
      ).toMap(),
    );
  }
}

