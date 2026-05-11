import 'package:cloud_firestore/cloud_firestore.dart';

enum RsvpStatus { going, maybe, notGoing }

class RsvpModel {
  final String userId;
  final String displayName;
  final RsvpStatus status;
  final DateTime updatedAt;

  RsvpModel({
    required this.userId,
    required this.displayName,
    required this.status,
    required this.updatedAt,
  });

  factory RsvpModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RsvpModel(
      userId: doc.id,
      displayName: d['displayName'] ?? 'Guest',
      status: RsvpStatus.values.firstWhere(
        (e) => e.name == d['status'],
        orElse: () => RsvpStatus.going,
      ),
      updatedAt: (d['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'displayName': displayName,
    'status': status.name,
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}

