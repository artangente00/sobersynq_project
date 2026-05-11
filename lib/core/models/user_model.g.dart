// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserModel _$UserModelFromJson(Map<String, dynamic> json) => UserModel(
  uid: json['uid'] as String,
  email: json['email'] as String,
  fullName: json['fullName'] as String,
  sobrietyStartDate: DateTime.parse(json['sobrietyStartDate'] as String),
  originalSobrietyDate: json['originalSobrietyDate'] == null
      ? null
      : DateTime.parse(json['originalSobrietyDate'] as String),
  showWholeJourney: json['showWholeJourney'] as bool? ?? true,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  isActive: json['isActive'] as bool,
  emergencyContacts: (json['emergencyContacts'] as List<dynamic>?)
      ?.map((e) => e as Map<String, dynamic>)
      .toList(),
  preferences: json['preferences'] as Map<String, dynamic>?,
);

Map<String, dynamic> _$UserModelToJson(UserModel instance) => <String, dynamic>{
  'uid': instance.uid,
  'email': instance.email,
  'fullName': instance.fullName,
  'sobrietyStartDate': instance.sobrietyStartDate.toIso8601String(),
  'originalSobrietyDate': instance.originalSobrietyDate?.toIso8601String(),
  'showWholeJourney': instance.showWholeJourney,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'isActive': instance.isActive,
  'emergencyContacts': instance.emergencyContacts,
  'preferences': instance.preferences,
};
