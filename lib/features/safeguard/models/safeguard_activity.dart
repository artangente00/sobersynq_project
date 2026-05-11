import 'package:cloud_firestore/cloud_firestore.dart';

class SafeGuardActivity {
  final String id;
  final String userId;
  final DateTime timestamp;
  final String type;
  final String action;
  final String severity; // low | medium | high | critical
  final Map<String, dynamic> metadata;

  const SafeGuardActivity({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.type,
    required this.action,
    required this.severity,
    required this.metadata,
  });

  static DateTime _toDateTime(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  factory SafeGuardActivity.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    return SafeGuardActivity(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      timestamp: _toDateTime(data['timestamp']),
      type: (data['type'] as String?) ?? 'event',
      action: (data['action'] as String?) ?? '',
      severity: (data['severity'] as String?) ?? 'low',
      metadata: Map<String, dynamic>.from(
        (data['metadata'] as Map?) ?? const {},
      ),
    );
  }
}
