import 'package:json_annotation/json_annotation.dart';

part 'gratitude_post_model.g.dart';

@JsonSerializable()
class GratitudePostModel {
  final String id;
  final String uid;
  final String content;
  final String? enhancedContent;
  final String mood;
  final bool isPublic;
  final int likes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  GratitudePostModel({
    required this.id,
    required this.uid,
    required this.content,
    this.enhancedContent,
    required this.mood,
    required this.isPublic,
    required this.likes,
    required this.createdAt,
    this.updatedAt,
  });

  factory GratitudePostModel.fromJson(Map<String, dynamic> json) => _$GratitudePostModelFromJson(json);
  Map<String, dynamic> toJson() => _$GratitudePostModelToJson(this);

  GratitudePostModel copyWith({
    String? id,
    String? uid,
    String? content,
    String? enhancedContent,
    String? mood,
    bool? isPublic,
    int? likes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GratitudePostModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      content: content ?? this.content,
      enhancedContent: enhancedContent ?? this.enhancedContent,
      mood: mood ?? this.mood,
      isPublic: isPublic ?? this.isPublic,
      likes: likes ?? this.likes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

