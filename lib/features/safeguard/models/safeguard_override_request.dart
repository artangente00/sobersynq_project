import 'package:cloud_firestore/cloud_firestore.dart';

class SafeGuardOverrideRequest {
  final String id;
  final String userId;
  final String? partnerUid;
  final String reason;
  final int waitMinutes;
  final DateTime createdAt;
  final DateTime waitUntil;
  final String status; // pending | approved | denied | expired | canceled
  final String? approvedBy;
  final DateTime? decisionAt;

  const SafeGuardOverrideRequest({
    required this.id,
    required this.userId,
    required this.reason,
    required this.waitMinutes,
    required this.createdAt,
    required this.waitUntil,
    required this.status,
    this.partnerUid,
    this.approvedBy,
    this.decisionAt,
  });

  static DateTime _toDateTime(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  factory SafeGuardOverrideRequest.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    return SafeGuardOverrideRequest(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      partnerUid: data['partnerUid'] as String?,
      reason: (data['reason'] as String?) ?? '',
      waitMinutes: (data['waitMinutes'] as int?) ?? 30,
      createdAt: _toDateTime(data['createdAt']),
      waitUntil: _toDateTime(data['waitUntil']),
      status: (data['status'] as String?) ?? 'pending',
      approvedBy: data['approvedBy'] as String?,
      decisionAt: data['decisionAt'] == null
          ? null
          : _toDateTime(data['decisionAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'userId': userId,
      'partnerUid': partnerUid,
      'reason': reason,
      'waitMinutes': waitMinutes,
      'createdAt': FieldValue.serverTimestamp(),
      'waitUntil': Timestamp.fromDate(waitUntil),
      'status': status,
      'approvedBy': approvedBy,
      'decisionAt': decisionAt == null ? null : Timestamp.fromDate(decisionAt!),
    };
  }
}
