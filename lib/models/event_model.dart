import 'package:cloud_firestore/cloud_firestore.dart';

class EventRsvpSettings {
  final int? maxCapacity;
  final bool enableWaitlist;
  final int plusOnes;
  final bool requireGuestNames;
  final bool allowGuestsInviteMutuals;
  final String rsvpButtonStyle;
  final bool allowMaybeRsvp;

  const EventRsvpSettings({
    this.maxCapacity,
    this.enableWaitlist = false,
    this.plusOnes = 1,
    this.requireGuestNames = true,
    this.allowGuestsInviteMutuals = true,
    this.rsvpButtonStyle = 'icons',
    this.allowMaybeRsvp = true,
  });

  EventRsvpSettings copyWith({
    int? maxCapacity,
    bool clearMaxCapacity = false,
    bool? enableWaitlist,
    int? plusOnes,
    bool? requireGuestNames,
    bool? allowGuestsInviteMutuals,
    String? rsvpButtonStyle,
    bool? allowMaybeRsvp,
  }) {
    return EventRsvpSettings(
      maxCapacity: clearMaxCapacity ? null : (maxCapacity ?? this.maxCapacity),
      enableWaitlist: enableWaitlist ?? this.enableWaitlist,
      plusOnes: plusOnes ?? this.plusOnes,
      requireGuestNames: requireGuestNames ?? this.requireGuestNames,
      allowGuestsInviteMutuals:
          allowGuestsInviteMutuals ?? this.allowGuestsInviteMutuals,
      rsvpButtonStyle: rsvpButtonStyle ?? this.rsvpButtonStyle,
      allowMaybeRsvp: allowMaybeRsvp ?? this.allowMaybeRsvp,
    );
  }

  factory EventRsvpSettings.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) {
      return const EventRsvpSettings();
    }

    return EventRsvpSettings(
      maxCapacity: raw['maxCapacity'] is int ? raw['maxCapacity'] as int : null,
      enableWaitlist: raw['enableWaitlist'] == true,
      plusOnes: (raw['plusOnes'] is int ? raw['plusOnes'] as int : 1).clamp(0, 10),
      requireGuestNames: raw['requireGuestNames'] != false,
      allowGuestsInviteMutuals: raw['allowGuestsInviteMutuals'] != false,
      rsvpButtonStyle: (raw['rsvpButtonStyle'] as String?) == 'text' ? 'text' : 'icons',
      allowMaybeRsvp: raw['allowMaybeRsvp'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
    'maxCapacity': maxCapacity,
    'enableWaitlist': enableWaitlist,
    'plusOnes': plusOnes,
    'requireGuestNames': requireGuestNames,
    'allowGuestsInviteMutuals': allowGuestsInviteMutuals,
    'rsvpButtonStyle': rsvpButtonStyle,
    'allowMaybeRsvp': allowMaybeRsvp,
  };
}

class EventModel {
  final String id;
  final String title;
  final String description;
  final String hostId;
  final String hostName;
  final List<String> cohosts;
  final DateTime date;
  final DateTime? rsvpDeadline;
  final String location;
  final String? coverImageUrl;
  final int goingCount;
  final int maybeCount;
  final String eventStyle;
  final bool isPublic;
  final EventRsvpSettings rsvpSettings;

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.hostId,
    required this.hostName,
    this.cohosts = const [],
    required this.date,
    this.rsvpDeadline,
    required this.location,
    this.coverImageUrl,
    this.goingCount = 0,
    this.maybeCount = 0,
    this.eventStyle = 'Classic',
    this.isPublic = false,
    this.rsvpSettings = const EventRsvpSettings(),
  });

  factory EventModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    String readString(List<String> keys, {String fallback = ''}) {
      for (final key in keys) {
        final value = d[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
      return fallback;
    }

    DateTime readDate() {
      final raw = d['date'] ?? d['eventDate'] ?? d['startAt'] ?? d['createdAt'];
      if (raw is Timestamp) {
        return raw.toDate();
      }
      if (raw is DateTime) {
        return raw;
      }
      if (raw is int) {
        return DateTime.fromMillisecondsSinceEpoch(raw);
      }
      if (raw is String) {
        return DateTime.tryParse(raw) ?? DateTime.now();
      }
      return DateTime.now();
    }

    final nestedSettings = d['rsvpSettings'] as Map<String, dynamic>?;
    final legacySettings = {
      'maxCapacity': d['maxCapacity'],
      'enableWaitlist': d['enableWaitlist'],
      'plusOnes': d['plusOnes'],
      'requireGuestNames': d['requireGuestNames'],
      'allowGuestsInviteMutuals': d['allowGuestsInviteMutuals'],
      'rsvpButtonStyle': d['rsvpButtonStyle'],
      'allowMaybeRsvp': d['allowMaybeRsvp'],
    };

    return EventModel(
      id: doc.id,
      title: readString(const ['title', 'name', 'eventName'], fallback: 'Untitled event'),
      description: readString(const ['description', 'details', 'about']),
      hostId: readString(const ['hostId', 'userId', 'createdBy']),
      hostName: readString(
        const ['hostName', 'userName', 'createdByName', 'host'],
        fallback: 'Guest host',
      ),
      cohosts: (d['cohosts'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
      date: readDate(),
      rsvpDeadline: d['rsvpDeadline'] is Timestamp
          ? (d['rsvpDeadline'] as Timestamp).toDate()
          : null,
      location: readString(const ['location', 'venue', 'address'], fallback: 'Location TBD'),
      coverImageUrl: d['coverImageUrl'],
      goingCount: d['goingCount'] ?? 0,
      maybeCount: d['maybeCount'] ?? 0,
      eventStyle: readString(const ['eventStyle'], fallback: 'Classic'),
      isPublic: d['isPublic'] == true,
      rsvpSettings: EventRsvpSettings.fromMap(nestedSettings ?? legacySettings),
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'hostId': hostId,
    'hostName': hostName,
    'cohosts': cohosts,
    'date': Timestamp.fromDate(date),
    'rsvpDeadline': rsvpDeadline == null ? null : Timestamp.fromDate(rsvpDeadline!),
    'location': location,
    'coverImageUrl': coverImageUrl,
    'goingCount': goingCount,
    'maybeCount': maybeCount,
    'eventStyle': eventStyle,
    'isPublic': isPublic,
    'rsvpSettings': rsvpSettings.toMap(),
  };
}
