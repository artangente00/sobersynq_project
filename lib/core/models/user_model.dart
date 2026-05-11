import 'package:json_annotation/json_annotation.dart';

part 'user_model.g.dart';

@JsonSerializable()
class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final DateTime sobrietyStartDate;
  final DateTime? originalSobrietyDate;
  final bool showWholeJourney;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final List<Map<String, dynamic>>? emergencyContacts;
  final Map<String, dynamic>? preferences;

  UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.sobrietyStartDate,
    this.originalSobrietyDate,
    this.showWholeJourney = true,
    required this.createdAt,
    required this.updatedAt,
    required this.isActive,
    this.emergencyContacts,
    this.preferences,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
  Map<String, dynamic> toJson() => _$UserModelToJson(this);

  UserModel copyWith({
    String? uid,
    String? email,
    String? fullName,
    DateTime? sobrietyStartDate,
    DateTime? originalSobrietyDate,
    bool? showWholeJourney,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    List<Map<String, dynamic>>? emergencyContacts,
    Map<String, dynamic>? preferences,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      sobrietyStartDate: sobrietyStartDate ?? this.sobrietyStartDate,
      originalSobrietyDate: originalSobrietyDate ?? this.originalSobrietyDate,
      showWholeJourney: showWholeJourney ?? this.showWholeJourney,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
      preferences: preferences ?? this.preferences,
    );
  }

  int get sobrietyDays {
    final now = DateTime.now();
    return now.difference(sobrietyStartDate).inDays;
  }

  int get sobrietyHours {
    final now = DateTime.now();
    return now.difference(sobrietyStartDate).inHours % 24;
  }

  int get sobrietyMinutes {
    final now = DateTime.now();
    return now.difference(sobrietyStartDate).inMinutes % 60;
  }
}
