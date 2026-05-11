// lib/core/models/meetings.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Meeting {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters; // 50–100 typical
  final DateTime startTime;
  final DateTime endTime;
  final bool isOnline; // online vs in-person
  final List<String> invitedUserIds; // <-- added

  const Meeting({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.startTime,
    required this.endTime,
    this.isOnline = false,
    this.invitedUserIds = const [],
  }) : assert(radiusMeters >= 0, 'radiusMeters must be >= 0');

  // computed
  Duration get duration => endTime.difference(startTime);
  bool get isOngoingNow {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }

  // copy
  Meeting copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    DateTime? startTime,
    DateTime? endTime,
    bool? isOnline,
    List<String>? invitedUserIds,
  }) {
    return new Meeting(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isOnline: isOnline ?? this.isOnline,
      invitedUserIds: invitedUserIds ?? this.invitedUserIds,
    );
  }

  // app json
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'radiusMeters': radiusMeters,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime.toIso8601String(),
    'isOnline': isOnline,
    'invitedUserIds': invitedUserIds,
  };

  factory Meeting.fromJson(Map<String, dynamic> json) => Meeting(
    id: (json['id'] ?? '') as String,
    name: (json['name'] ?? '') as String,
    latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
    radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 0,
    startTime: _asDate(json['startTime']),
    endTime: _asDate(json['endTime']),
    isOnline: (json['isOnline'] ?? false) as bool,
    invitedUserIds: (json['invitedUserIds'] is List
        ? List<String>.from(json['invitedUserIds'])
        : const []),
  );

  // firestore
  Map<String, dynamic> toFirestore() => {
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'radiusMeters': radiusMeters,
    'startTime': Timestamp.fromDate(startTime),
    'endTime': Timestamp.fromDate(endTime),
    'isOnline': isOnline,
    'ownerUid': null, // set by caller
    'invitedUserIds': invitedUserIds,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory Meeting.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Meeting(
      id: doc.id,
      name: (data['name'] ?? '') as String,
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0,
      radiusMeters: (data['radiusMeters'] as num?)?.toDouble() ?? 0,
      startTime: _asDate(data['startTime']),
      endTime: _asDate(data['endTime']),
      isOnline: (data['isOnline'] ?? false) as bool,
      invitedUserIds: data['invitedUserIds'] == null
          ? <String>[]
          : List<String>.from(data['invitedUserIds'] as List),
    );
  }

  static DateTime _asDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.parse(v);
    return DateTime.now();
  }

  @override
  String toString() =>
      'Meeting(id:$id name:$name lat:$latitude lng:$longitude radius:$radiusMeters start:$startTime end:$endTime online:$isOnline invited:${invitedUserIds.length})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Meeting &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          radiusMeters == other.radiusMeters &&
          startTime == other.startTime &&
          endTime == other.endTime &&
          isOnline == other.isOnline &&
          _listEquals(invitedUserIds, other.invitedUserIds);

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      latitude.hashCode ^
      longitude.hashCode ^
      radiusMeters.hashCode ^
      startTime.hashCode ^
      endTime.hashCode ^
      invitedUserIds.hashCode;

  static bool _listEquals(List a, List b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
