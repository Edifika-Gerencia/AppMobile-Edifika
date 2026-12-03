import 'app_notification.dart';

abstract class NotificationsRepository {
  Future<List<AppNotification>> getByUser(int userId);

  Future<AppNotification> markAsRead(int notificationId);

  /// Al abrir el detalle: marca como leída una notificación propia (`PUT /notifications/{id}/read`,
  /// solo el destinatario).
  Future<AppNotification> markMineAsRead(int notificationId);

  /// Avisos del usuario del token (`GET /notifications/me`), más recientes primero.
  /// Con [since] (ISO-8601) solo los creados después.
  Future<List<AppNotification>> getMine({String? since});

  Future<AppNotification> getById(int notificationId);
}
