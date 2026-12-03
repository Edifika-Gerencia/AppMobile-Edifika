import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_notification.freezed.dart';
part 'app_notification.g.dart';

/// `NotificationResource` del servicio Notification (`/notifications/me`, `/user/{id}`, `/{id}`).
/// El backend envía `status` (UNREAD, READ, ARCHIVED) y, desde la versión con avisos de deuda,
/// también `read`, `type` (p. ej. `DEBT_REMINDER`) y `unitId` (ambos opcionales).
@freezed
abstract class AppNotification with _$AppNotification {
  const AppNotification._();

  const factory AppNotification({
    required int id,
    required int userId,
    required String title,
    required String content,
    @JsonKey(readValue: _readRead) @Default(false) bool read,
    @JsonKey(readValue: _readCreatedAt) String? createdAt,
    String? readAt,
    String? type,
    int? unitId,
  }) = _AppNotification;

  static const debtReminderType = 'DEBT_REMINDER';

  /// Títulos que la web usaba para los avisos de deuda antes de enviar `type`.
  static const legacyDebtTitles = {'Aviso de pago vencido', 'Recordatorio de pago'};

  /// Aviso de deuda: por `type` (nuevos) o por título (avisos antiguos sin `type`).
  bool get isDebtNotice => type == null ? legacyDebtTitles.contains(title.trim()) : type == debtReminderType;

  factory AppNotification.fromJson(Map<String, dynamic> json) => _$AppNotificationFromJson(json);
}

Object? _readRead(Map<dynamic, dynamic> json, String key) =>
    json['read'] ?? (json['status'] is String ? json['status'] != 'UNREAD' : null);

/// `java.util.Date` puede llegar como ISO o como milisegundos.
Object? _readCreatedAt(Map<dynamic, dynamic> json, String key) {
  final value = json['createdAt'];
  return value is num ? DateTime.fromMillisecondsSinceEpoch(value.toInt()).toIso8601String() : value;
}
