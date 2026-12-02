/// Rutas de recursos relativas a [AppConfig.apiBaseUrl] (`.../api/v1`).
///
/// Todas pasan por el API Gateway (`RoutesConfig` de Edifika-ApiGateway), que
/// las reenvía al microservicio correspondiente. Mismo contrato que la web.
class ApiEndpoints {
  const ApiEndpoints._();

  // IAM
  static const String authentication = '/authentication';
  static const String signIn = '$authentication/sign-in';
  static const String users = '/users';

  // Residential Management
  static const String buildings = '/residential/buildings';
  static const String units = '/residential/units';

  /// Asignaciones activas del usuario del token (lista vacía si no tiene).
  static const String myUnits = '/residential/my-units';

  // Reservation
  static const String commonAreas = '/common-areas';
  static String areaAvailability(int areaId) => '$commonAreas/$areaId/availability';
  static const String reservations = '/reservations';
  static String cancelReservation(int id) => '$reservations/$id/cancel';

  // Payment
  static const String payments = '/payments';

  /// Cuotas del residente (solo las de sus departamentos).
  static const String fees = '$payments/fees';

  /// Avisos de pago que el residente envía para que la administración los confirme.
  static const String paymentNotices = '$payments/notices';

  /// Resumen de deuda del residente (pendiente, vencido, pagado, próximo vencimiento).
  static const String mySummary = '$payments/summary/me';

  /// Gastos del edificio (lectura para el propietario).
  static const String expenses = '$payments/expenses';

  // Forum
  static const String posts = '/posts';

  // Communication
  static const String announcements = '/announcements';
  static String announcementRead(int announcementId) => '$announcements/$announcementId/read';
  static const String myAnnouncementReads = '$announcements/reads/me';

  // Notification
  static const String notifications = '/notifications';
  static String userNotifications(int userId) => '$notifications/user/$userId';
  static String notificationRead(int id) => '$notifications/$id/read';
}
