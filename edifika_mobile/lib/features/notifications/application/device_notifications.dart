import 'dart:async';

/// Notificaciones del sistema (fuera de la app). En Android las implementa
/// `AndroidDeviceNotifications` (flutter_local_notifications + workmanager); en pruebas e iOS
/// se usa [NoDeviceNotifications] (no hace nada).
abstract class DeviceNotifications {
  /// Ids de avisos cuya notificación del sistema tocó el usuario (app abierta o en segundo plano).
  Stream<int> get opened;

  /// Aviso que abrió la app desde cerrada, si lo hubo (se consume una sola vez).
  Future<int?> takeLaunchNotificationId();

  /// Tras iniciar sesión: pide permiso (Android 13+) y programa la revisión periódica.
  Future<void> onSignedIn(int userId);

  /// Al cerrar sesión: cancela la revisión periódica.
  Future<void> onSignedOut();
}

class NoDeviceNotifications implements DeviceNotifications {
  const NoDeviceNotifications();

  @override
  Stream<int> get opened => const Stream.empty();

  @override
  Future<int?> takeLaunchNotificationId() async => null;

  @override
  Future<void> onSignedIn(int userId) async {}

  @override
  Future<void> onSignedOut() async {}
}
