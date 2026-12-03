// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppNotification _$AppNotificationFromJson(Map<String, dynamic> json) =>
    _AppNotification(
      id: (json['id'] as num).toInt(),
      userId: (json['userId'] as num).toInt(),
      title: json['title'] as String,
      content: json['content'] as String,
      read: _readRead(json, 'read') as bool? ?? false,
      createdAt: _readCreatedAt(json, 'createdAt') as String?,
      readAt: json['readAt'] as String?,
      type: json['type'] as String?,
      unitId: (json['unitId'] as num?)?.toInt(),
    );

Map<String, dynamic> _$AppNotificationToJson(_AppNotification instance) =>
    <String, dynamic>{
      'id': instance.id,
      'userId': instance.userId,
      'title': instance.title,
      'content': instance.content,
      'read': instance.read,
      'createdAt': instance.createdAt,
      'readAt': instance.readAt,
      'type': instance.type,
      'unitId': instance.unitId,
    };
