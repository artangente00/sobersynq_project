// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'oracle_message_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OracleMessageModel _$OracleMessageModelFromJson(Map<String, dynamic> json) =>
    OracleMessageModel(
      id: json['id'] as String,
      uid: json['uid'] as String,
      userMessage: json['userMessage'] as String,
      oracleResponse: json['oracleResponse'] as String,
      userContext: json['userContext'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$OracleMessageModelToJson(OracleMessageModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'uid': instance.uid,
      'userMessage': instance.userMessage,
      'oracleResponse': instance.oracleResponse,
      'userContext': instance.userContext,
      'createdAt': instance.createdAt.toIso8601String(),
      'metadata': instance.metadata,
    };
