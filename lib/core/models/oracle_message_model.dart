import 'package:json_annotation/json_annotation.dart';

part 'oracle_message_model.g.dart';

@JsonSerializable()
class OracleMessageModel {
  final String id;
  final String uid;
  final String userMessage;
  final String oracleResponse;
  final String userContext;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  OracleMessageModel({
    required this.id,
    required this.uid,
    required this.userMessage,
    required this.oracleResponse,
    required this.userContext,
    required this.createdAt,
    this.metadata,
  });

  factory OracleMessageModel.fromJson(Map<String, dynamic> json) => _$OracleMessageModelFromJson(json);
  Map<String, dynamic> toJson() => _$OracleMessageModelToJson(this);

  OracleMessageModel copyWith({
    String? id,
    String? uid,
    String? userMessage,
    String? oracleResponse,
    String? userContext,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return OracleMessageModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      userMessage: userMessage ?? this.userMessage,
      oracleResponse: oracleResponse ?? this.oracleResponse,
      userContext: userContext ?? this.userContext,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }
}

