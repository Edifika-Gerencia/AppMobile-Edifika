import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_notification.freezed.dart';
part 'app_notification.g.dart';

/// `NotificationResource` de `GET /notifications/user/{userId}` (servicio Notification).
/// El backend envía `status` (UNREAD, READ, ARCHIVED) en lugar de `read`.
@freezed
abstract class AppNotification with _$AppNotification {
  const factory AppNotification({
    required int id,
    required int userId,
    required String title,
    required String content,
    @JsonKey(readValue: _readRead) @Default(false) bool read,
    @JsonKey(readValue: _readCreatedAt) String? createdAt,
    String? readAt,
  }) = _AppNotification;

  factory AppNotification.fromJson(Map<String, dynamic> json) => _$AppNotificationFromJson(json);
}

Object? _readRead(Map<dynamic, dynamic> json, String key) =>
    json['read'] ?? (json['status'] is String ? json['status'] != 'UNREAD' : null);

/// `java.util.Date` puede llegar como ISO o como milisegundos.
Object? _readCreatedAt(Map<dynamic, dynamic> json, String key) {
  final value = json['createdAt'];
  return value is num ? DateTime.fromMillisecondsSinceEpoch(value.toInt()).toIso8601String() : value;
}
