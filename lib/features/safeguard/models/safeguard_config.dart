import 'package:cloud_firestore/cloud_firestore.dart';

class SafeGuardConfig {
  final String userId;
  final bool enabled;
  final bool enabledLock;

  // Partner
  final String? partnerUid;
  final String? partnerEmail;
  final String? partnerName;
  final bool partnerVerified;

  // Restrictions
  final String restrictionLevel; // maximum | moderate | minimal
  final bool blockAdultContent;
  final bool blockDatingApps;
  final bool blockSocialMedia;
  final bool blockGambling;
  final bool restrictCalls;
  final bool restrictMessaging;
  final bool preventAppInstall;

  // Schedule
  final bool scheduleEnabled;
  final String scheduleStart; // "HH:mm"
  final String scheduleEnd; // "HH:mm"

  // Lists
  final List<Map<String, dynamic>> approvedContacts;
  final List<String> blockedCategories;
  final List<String> customBlockedSites;
  final List<String> customBlockedApps;

  final DateTime? updatedAt;

  const SafeGuardConfig({
    required this.userId,
    required this.enabled,
    required this.enabledLock,
    required this.partnerVerified,
    required this.restrictionLevel,
    required this.blockAdultContent,
    required this.blockDatingApps,
    required this.blockSocialMedia,
    required this.blockGambling,
    required this.restrictCalls,
    required this.restrictMessaging,
    required this.preventAppInstall,
    required this.scheduleEnabled,
    required this.scheduleStart,
    required this.scheduleEnd,
    required this.approvedContacts,
    required this.blockedCategories,
    required this.customBlockedSites,
    required this.customBlockedApps,
    this.partnerUid,
    this.partnerEmail,
    this.partnerName,
    this.updatedAt,
  });

  factory SafeGuardConfig.defaults(String userId) {
    return SafeGuardConfig(
      userId: userId,
      enabled: false,
      enabledLock: false,
      partnerUid: null,
      partnerEmail: null,
      partnerName: null,
      partnerVerified: false,
      restrictionLevel: 'maximum',
      blockAdultContent: true,
      blockDatingApps: true,
      blockSocialMedia: false,
      blockGambling: false,
      restrictCalls: false,
      restrictMessaging: false,
      preventAppInstall: true,
      scheduleEnabled: true,
      scheduleStart: '18:00',
      scheduleEnd: '06:00',
      approvedContacts: const [],
      blockedCategories: const [],
      customBlockedSites: const [],
      customBlockedApps: const [],
      updatedAt: null,
    );
  }

  static DateTime? _toDateTime(Object? v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  static List<Map<String, dynamic>> _parseApprovedContacts(Object? v) {
    if (v is! List) return const [];
    final out = <Map<String, dynamic>>[];
    for (final item in v) {
      if (item is Map) {
        out.add(Map<String, dynamic>.from(item));
      }
    }
    return out;
  }

  factory SafeGuardConfig.fromMap(String userId, Map<String, dynamic> map) {
    return SafeGuardConfig(
      userId: userId,
      enabled: map['enabled'] == true,
      enabledLock: map['enabledLock'] == true,
      partnerUid: map['partnerUid'] as String?,
      partnerEmail: map['partnerEmail'] as String?,
      partnerName: map['partnerName'] as String?,
      partnerVerified: map['partnerVerified'] == true,
      restrictionLevel: (map['restrictionLevel'] as String?) ?? 'maximum',
      blockAdultContent: map['blockAdultContent'] != false,
      blockDatingApps: map['blockDatingApps'] != false,
      blockSocialMedia: map['blockSocialMedia'] == true,
      blockGambling: map['blockGambling'] == true,
      restrictCalls: map['restrictCalls'] == true,
      restrictMessaging: map['restrictMessaging'] == true,
      preventAppInstall: map['preventAppInstall'] != false,
      scheduleEnabled: map['scheduleEnabled'] == true,
      scheduleStart: (map['scheduleStart'] as String?) ?? '18:00',
      scheduleEnd: (map['scheduleEnd'] as String?) ?? '06:00',
      approvedContacts: _parseApprovedContacts(map['approvedContacts']),
      blockedCategories:
          (map['blockedCategories'] as List?)?.cast<String>() ?? const [],
      customBlockedSites:
          (map['customBlockedSites'] as List?)?.cast<String>() ?? const [],
      customBlockedApps:
          (map['customBlockedApps'] as List?)?.cast<String>() ?? const [],
      updatedAt: _toDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enabled': enabled,
      'enabledLock': enabledLock,
      'partnerUid': partnerUid,
      'partnerEmail': partnerEmail,
      'partnerName': partnerName,
      'partnerVerified': partnerVerified,
      'restrictionLevel': restrictionLevel,
      'blockAdultContent': blockAdultContent,
      'blockDatingApps': blockDatingApps,
      'blockSocialMedia': blockSocialMedia,
      'blockGambling': blockGambling,
      'restrictCalls': restrictCalls,
      'restrictMessaging': restrictMessaging,
      'preventAppInstall': preventAppInstall,
      'scheduleEnabled': scheduleEnabled,
      'scheduleStart': scheduleStart,
      'scheduleEnd': scheduleEnd,
      'approvedContacts': approvedContacts,
      'blockedCategories': blockedCategories,
      'customBlockedSites': customBlockedSites,
      'customBlockedApps': customBlockedApps,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  SafeGuardConfig copyWith({
    bool? enabled,
    bool? enabledLock,
    String? partnerUid,
    String? partnerEmail,
    String? partnerName,
    bool? partnerVerified,
    String? restrictionLevel,
    bool? blockAdultContent,
    bool? blockDatingApps,
    bool? blockSocialMedia,
    bool? blockGambling,
    bool? restrictCalls,
    bool? restrictMessaging,
    bool? preventAppInstall,
    bool? scheduleEnabled,
    String? scheduleStart,
    String? scheduleEnd,
    List<Map<String, dynamic>>? approvedContacts,
    List<String>? blockedCategories,
    List<String>? customBlockedSites,
    List<String>? customBlockedApps,
  }) {
    return SafeGuardConfig(
      userId: userId,
      enabled: enabled ?? this.enabled,
      enabledLock: enabledLock ?? this.enabledLock,
      partnerUid: partnerUid ?? this.partnerUid,
      partnerEmail: partnerEmail ?? this.partnerEmail,
      partnerName: partnerName ?? this.partnerName,
      partnerVerified: partnerVerified ?? this.partnerVerified,
      restrictionLevel: restrictionLevel ?? this.restrictionLevel,
      blockAdultContent: blockAdultContent ?? this.blockAdultContent,
      blockDatingApps: blockDatingApps ?? this.blockDatingApps,
      blockSocialMedia: blockSocialMedia ?? this.blockSocialMedia,
      blockGambling: blockGambling ?? this.blockGambling,
      restrictCalls: restrictCalls ?? this.restrictCalls,
      restrictMessaging: restrictMessaging ?? this.restrictMessaging,
      preventAppInstall: preventAppInstall ?? this.preventAppInstall,
      scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
      scheduleStart: scheduleStart ?? this.scheduleStart,
      scheduleEnd: scheduleEnd ?? this.scheduleEnd,
      approvedContacts: approvedContacts ?? this.approvedContacts,
      blockedCategories: blockedCategories ?? this.blockedCategories,
      customBlockedSites: customBlockedSites ?? this.customBlockedSites,
      customBlockedApps: customBlockedApps ?? this.customBlockedApps,
      updatedAt: updatedAt,
    );
  }
}
