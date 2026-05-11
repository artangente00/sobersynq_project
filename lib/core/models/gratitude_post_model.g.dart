// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gratitude_post_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GratitudePostModel _$GratitudePostModelFromJson(Map<String, dynamic> json) =>
    GratitudePostModel(
      id: json['id'] as String,
      uid: json['uid'] as String,
      content: json['content'] as String,
      enhancedContent: json['enhancedContent'] as String?,
      mood: json['mood'] as String,
      isPublic: json['isPublic'] as bool,
      likes: (json['likes'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$GratitudePostModelToJson(GratitudePostModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'uid': instance.uid,
      'content': instance.content,
      'enhancedContent': instance.enhancedContent,
      'mood': instance.mood,
      'isPublic': instance.isPublic,
      'likes': instance.likes,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
