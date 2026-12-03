import 'package:shared_preferences/shared_preferences.dart';

/// Marca del aviso más reciente ya mostrado (su `createdAt` del servidor), por usuario.
///
/// La comparten el polling en primer plano y la tarea de fondo de Android: así un aviso
/// no se muestra dos veces (banner y notificación del sistema).
abstract class NotificationCursorStore {
  Future<String?> read(int userId);
  Future<void> write(int userId, String createdAt);
}

/// En memoria (pruebas y plataformas sin almacenamiento).
class MemoryNotificationCursorStore implements NotificationCursorStore {
  final _values = <int, String>{};

  @override
  Future<String?> read(int userId) async => _values[userId];

  @override
  Future<void> write(int userId, String createdAt) async => _values[userId] = createdAt;
}

/// `SharedPreferencesAsync` (sin caché): lee lo último que escribió el otro isolate.
class PrefsNotificationCursorStore implements NotificationCursorStore {
  PrefsNotificationCursorStore([SharedPreferencesAsync? prefs]) : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static String _key(int userId) => 'edifika_notif_cursor_$userId';

  @override
  Future<String?> read(int userId) => _prefs.getString(_key(userId));

  @override
  Future<void> write(int userId, String createdAt) => _prefs.setString(_key(userId), createdAt);
}

/// `true` si el instante ISO [a] es posterior a [b] (ilegibles: falso).
bool isAfterIso(String a, String b) {
  final x = DateTime.tryParse(a);
  final y = DateTime.tryParse(b);
  return x != null && y != null && x.isAfter(y);
}
