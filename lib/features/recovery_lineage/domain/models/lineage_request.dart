import 'package:cloud_firestore/cloud_firestore.dart';

class LineageRequest {
  const LineageRequest({
    required this.id,
    required this.requesterId,
    required this.targetId,
    required this.type,
    required this.status,
    required this.createdAt,
    this.payload = const <String, dynamic>{},
    this.resolvedAt,
  });

  final String id;
  final String requesterId;
  final String targetId;
  final String type;
  final String status;
  final Map<String, dynamic> payload;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  bool get isPending => status == 'pending';
  bool get isSponsorRequest => type == 'sponsor_link';
  bool get isTagRequest => type == 'lineage_tag';

  factory LineageRequest.fromMap(Map<String, dynamic> data) {
    DateTime? parseTimestamp(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      } else if (value is DateTime) {
        return value;
      } else if (value != null) {
        return DateTime.tryParse(value.toString());
      }
      return null;
    }

    return LineageRequest(
      id: data['id']?.toString() ?? '',
      requesterId: data['requesterId']?.toString() ?? '',
      targetId: data['targetId']?.toString() ?? '',
      type: data['type']?.toString() ?? 'sponsor_link',
      status: data['status']?.toString() ?? 'pending',
      payload: (data['payload'] as Map<String, dynamic>?) ??
          const <String, dynamic>{},
      createdAt: parseTimestamp(data['createdAt']),
      resolvedAt: parseTimestamp(data['resolvedAt']),
    );
  }

  LineageRequest copyWith({
    String? id,
    String? requesterId,
    String? targetId,
    String? type,
    String? status,
    Map<String, dynamic>? payload,
    DateTime? createdAt,
    DateTime? resolvedAt,
  }) {
    return LineageRequest(
      id: id ?? this.id,
      requesterId: requesterId ?? this.requesterId,
      targetId: targetId ?? this.targetId,
      type: type ?? this.type,
      status: status ?? this.status,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}
