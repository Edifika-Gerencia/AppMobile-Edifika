import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/session_storage.dart';
import '../application/device_notifications.dart';
import '../application/notification_cursor_store.dart';
import '../data/notifications_repository_impl.dart';

/// Android: notificaciones locales + revisión periódica con WorkManager (mínimo 15 min, lo
/// impone Android). SIN Firebase: cada 15 min (aprox., Android puede diferirlo por batería)
/// se consulta `GET /notifications/me?since=` con la sesión guardada y se muestra una
/// notificación del sistema por cada aviso nuevo.
///
/// iOS no está activado: requeriría BGTaskScheduler (sin garantía de frecuencia) o push (APNs).
class AndroidDeviceNotifications implements DeviceNotifications {
  AndroidDeviceNotifications._();

  static final AndroidDeviceNotifications instance = AndroidDeviceNotifications._();

  static const _taskName = 'edifika.notifications.check';
  static const _uniqueName = 'edifika-notifications-check';

  final _opened = StreamController<int>.broadcast();
  int? _launchId;

  @override
  Stream<int> get opened => _opened.stream;

  /// Se llama en `main()` antes de `runApp`.
  Future<void> init() async {
    await _plugin.initialize(
      settings: _settings,
      onDidReceiveNotificationResponse: (r) {
        final id = int.tryParse(r.payload ?? '');
        if (id != null) _opened.add(id);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _launchId = int.tryParse(launch!.notificationResponse?.payload ?? '');
    }
    await Workmanager().initialize(notificationsCallbackDispatcher);
  }

  @override
  Future<int?> takeLaunchNotificationId() async {
    final id = _launchId;
    _launchId = null;
    return id;
  }

  @override
  Future<void> onSignedIn(int userId) async {
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await Workmanager().registerPeriodicTask(
      _uniqueName,
      _taskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  @override
  Future<void> onSignedOut() => Workmanager().cancelByUniqueName(_uniqueName);
}

final _plugin = FlutterLocalNotificationsPlugin();

const _settings = InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'));

const _channel = AndroidNotificationDetails(
  'edifika_avisos',
  'Avisos del edificio',
  channelDescription: 'Avisos de la administración (pagos, deudas, comunicados).',
  importance: Importance.high,
  priority: Priority.high,
);

/// Punto de entrada de WorkManager (isolate de fondo, sin UI).
@pragma('vm:entry-point')
void notificationsCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await checkNewNotificationsInBackground();
    } catch (e) {
      debugPrint('Revisión de avisos en segundo plano falló: $e');
    }
    return true; // no se reintenta: la próxima ejecución periódica volverá a revisar
  });
}

/// Una revisión: avisos posteriores a la marca compartida → notificación del sistema.
@visibleForTesting
Future<int> checkNewNotificationsInBackground({
  SessionStorage? session,
  NotificationCursorStore? cursorStore,
  Future<void> Function(int id, String title, String body)? show,
  HttpClientAdapter? httpAdapter,
}) async {
  final storage = session ?? SecureSessionStorage();
  final token = await storage.readToken();
  final userJson = await storage.readUserJson();
  if (token == null || userJson == null) return 0;
  final userId = ((jsonDecode(userJson) as Map<String, dynamic>)['id'] as num).toInt();

  final dio = createApiClient(session: storage, onUnauthorized: () {});
  if (httpAdapter != null) dio.httpClientAdapter = httpAdapter;
  final repository = NotificationsRepositoryImpl(dio);
  final cursor = cursorStore ?? PrefsNotificationCursorStore();
  final since = await cursor.read(userId);
  final list = await repository.getMine(since: since);
  final newest = list.map((n) => n.createdAt).whereType<String>().fold<String?>(
        null,
        (best, c) => best == null || isAfterIso(c, best) ? c : best,
      );
  if (newest != null && (since == null || isAfterIso(newest, since))) await cursor.write(userId, newest);
  if (since == null) return 0; // primera vez: no se anuncian avisos viejos

  final fresh = list.where((n) => !n.read).take(5).toList();
  if (show == null) await _plugin.initialize(settings: _settings);
  for (final n in fresh) {
    if (show != null) {
      await show(n.id, n.title, n.content);
    } else {
      await _plugin.show(
        id: n.id,
        title: n.title,
        body: n.content,
        notificationDetails: const NotificationDetails(android: _channel),
        payload: '${n.id}',
      );
    }
  }
  return fresh.length;
}
