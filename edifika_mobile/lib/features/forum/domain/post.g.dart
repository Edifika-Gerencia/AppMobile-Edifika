// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'post.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Post _$PostFromJson(Map<String, dynamic> json) => _Post(
  id: (json['id'] as num).toInt(),
  title: json['title'] as String,
  content: json['content'] as String,
  residentId: (json['residentId'] as num).toInt(),
  imageUrl: json['imageUrl'] as String?,
  createdAt: json['createdAt'] as String?,
  authorRole: json['authorRole'] as String?,
  authorName: json['authorName'] as String?,
  unitNumber: (json['unitNumber'] as num?)?.toInt(),
  likes: (json['likes'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$PostToJson(_Post instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'content': instance.content,
  'residentId': instance.residentId,
  'imageUrl': instance.imageUrl,
  'createdAt': instance.createdAt,
  'authorRole': instance.authorRole,
  'authorName': instance.authorName,
  'unitNumber': instance.unitNumber,
  'likes': instance.likes,
};
