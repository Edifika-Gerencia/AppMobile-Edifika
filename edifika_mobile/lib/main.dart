import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';
import 'features/notifications/application/device_notifications.dart';
import 'features/notifications/application/notification_cursor_store.dart';
import 'features/notifications/background/android_device_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'es';
  await initializeDateFormatting('es');
  // Notificaciones del sistema solo en Android (sin Firebase). iOS: no activado.
  DeviceNotifications device = const NoDeviceNotifications();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await AndroidDeviceNotifications.instance.init();
      device = AndroidDeviceNotifications.instance;
    } catch (e) {
      debugPrint('Notificaciones del sistema no disponibles: $e');
    }
  }
  runApp(EdifikaApp(
    dependencies: AppDependencies.create(deviceNotifications: device, notificationCursor: PrefsNotificationCursorStore()),
  ));
}
