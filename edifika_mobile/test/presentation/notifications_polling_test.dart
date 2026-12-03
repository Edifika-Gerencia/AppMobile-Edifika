import 'dart:convert';

import 'package:edifika_mobile/app/app.dart';
import 'package:edifika_mobile/app/app_dependencies.dart';
import 'package:edifika_mobile/core/widgets/app_top_banner.dart';
import 'package:edifika_mobile/features/notifications/application/notification_cursor_store.dart';
import 'package:edifika_mobile/features/notifications/application/notifications_poller.dart';
import 'package:edifika_mobile/features/notifications/background/android_device_notifications.dart';
import 'package:edifika_mobile/features/notifications/domain/app_notification.dart';
import 'package:edifika_mobile/features/notifications/presentation/notification_detail_screen.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fakes.dart';
import '../helpers/memory_session_storage.dart';

/// Avisos sin Firebase: polling en primer plano, banner, contador, detalle y motivo de deuda.
void main() {
  setUpAll(() => initializeDateFormatting('es'));
  tearDown(AppTopBanner.hide);

  const t0 = '2026-12-02T20:00:00.000Z';
  Map<String, Object?> notice(int id, String title, {String? type, int? unitId, bool read = false, String createdAt = t0}) => {
        'id': id, 'userId': 2, 'title': title, 'content': 'Contenido del aviso $id',
        'status': read ? 'READ' : 'UNREAD', 'read': read, 'createdAt': createdAt, 'type': type, 'unitId': unitId,
      };

  final waterCut = notice(5, 'Corte de agua', read: true);
  final debt = notice(7, 'Aviso de pago vencido',
      type: 'DEBT_REMINDER', unitId: 2, createdAt: '2026-12-02T21:00:00.000Z');

  FakeHttpAdapter fakeApi() => FakeHttpAdapter({
        'GET /api/v1/residential/buildings': const FakeRoute(200, [
          {'idBuilding': 1, 'name': 'Edificio Los Olivos'},
        ]),
        'GET /api/v1/residential/my-units': const FakeRoute(200, [
          {'idUserUnit': 1, 'idUnit': 2, 'idBuilding': 1, 'unitNumber': 102, 'idUser': 2, 'status': 'ACTIVE', 'relationType': 'OWNER'},
        ]),
        'GET /api/v1/residential/units/2': const FakeRoute(200, {
          'idUnit': 2, 'idBuilding': 1, 'unitNumber': 102, 'floor': 1, 'participationPercentage': 5.0,
        }),
        'GET /api/v1/payments/summary/me': const FakeRoute(200, {'totalPending': 0, 'totalOverdue': 0, 'totalPaid': 0, 'openFees': 0}),
        'GET /api/v1/payments/fees': const FakeRoute(200, []),
        'GET /api/v1/payments/notices': const FakeRoute(200, []),
        'GET /api/v1/payments': const FakeRoute(200, []),
        'GET /api/v1/reservations': const FakeRoute(200, []),
        'GET /api/v1/announcements': const FakeRoute(200, []),
        'GET /api/v1/notifications/user/2': FakeRoute(200, {'content': [waterCut]}),
        'GET /api/v1/notifications/me': FakeRoute(200, [waterCut]),
        'GET /api/v1/notifications/7': FakeRoute(200, debt),
        'PUT /api/v1/notifications/7/read': FakeRoute(200, {...debt, 'status': 'READ', 'read': true}),
        'GET /api/v1/notifications/5': FakeRoute(200, waterCut),
        'GET /api/v1/payments/debt-reasons/units/2': const FakeRoute(204, null),
        'PUT /api/v1/payments/debt-reasons/units/2': const FakeRoute(200, {
          'category': 'OLVIDO', 'comment': null, 'source': 'RESIDENT', 'updatedAt': '2026-12-02T21:05:00',
        }),
      });

  int count(FakeHttpAdapter api, String method, String path) =>
      api.requests.where((r) => r.method == method && r.uri.path == path).length;

  Future<FakeHttpAdapter> launch(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final api = fakeApi();
    final cursor = MemoryNotificationCursorStore();
    await cursor.write(2, t0); // el usuario ya había visto los avisos hasta t0
    final session = MemorySessionStorage()
      ..token = 'fake-jwt'
      ..userJson = jsonEncode({'id': 2, 'email': 'r@edifika.com', 'token': 'fake-jwt', 'fullName': 'Residente Demo', 'roles': ['OWNER']});
    await tester.pumpWidget(EdifikaApp(
      dependencies: AppDependencies.create(session: session, httpAdapter: api, notificationCursor: cursor),
    ));
    await tester.pumpAndSettle();
    return api;
  }

  /// Llega un aviso nuevo y corre el siguiente ciclo de polling (45 s).
  Future<void> arrives(WidgetTester tester, FakeHttpAdapter api, Map<String, Object?> n) async {
    api.routes['GET /api/v1/notifications/me'] = FakeRoute(200, [n, waterCut]);
    await tester.pump(const Duration(seconds: 45));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('aviso nuevo → banner con su título y contador en la campana', (tester) async {
    final api = await launch(tester);
    expect(find.text('Aviso de pago vencido'), findsNothing);
    expect(find.text('0 notificaciones no leídas'), findsOneWidget);

    await arrives(tester, api, debt);

    expect(find.text('Aviso de pago vencido'), findsOneWidget, reason: 'banner con el título');
    expect(find.text('1 notificación no leída'), findsOneWidget, reason: 'contador');
    expect(find.descendant(of: find.byType(InkWell), matching: find.text('1')), findsOneWidget, reason: 'badge de la campana');
    expect(count(api, 'GET', '/api/v1/notifications/me'), greaterThanOrEqualTo(2));
    expect(
      api.requests.lastWhere((r) => r.uri.path == '/api/v1/notifications/me').uri.queryParameters['since'],
      t0,
      reason: 'el polling pide solo lo nuevo',
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('tocar el banner abre el detalle y lo marca leído', (tester) async {
    final api = await launch(tester);
    await arrives(tester, api, debt);

    await tester.tap(find.text('Aviso de pago vencido'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationDetailScreen), findsOneWidget);
    expect(count(api, 'PUT', '/api/v1/notifications/7/read'), 1);
    expect(find.text('Leída'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // timers de un solo disparo (debounce de recarga)
  });

  testWidgets('en segundo plano no hay polling; al volver se recarga', (tester) async {
    final api = await launch(tester);
    final before = count(api, 'GET', '/api/v1/notifications/me');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 3));
    expect(count(api, 'GET', '/api/v1/notifications/me'), before, reason: 'detenido en segundo plano');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 300));
    expect(count(api, 'GET', '/api/v1/notifications/me'), before + 1, reason: 'al volver recarga');
  });

  testWidgets('aviso de deuda → botón "Registrar motivo" que guarda con PUT', (tester) async {
    final api = await launch(tester);
    final router = tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!;
    (router as dynamic).go('/home/notifications/7');
    await tester.pumpAndSettle();

    expect(find.text('Registrar motivo'), findsOneWidget);
    await tester.tap(find.text('Registrar motivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reason-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olvido').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final put = api.requests.lastWhere((r) => r.method == 'PUT' && r.uri.path == '/api/v1/payments/debt-reasons/units/2');
    expect(put.data, {'category': 'OLVIDO', 'comment': null});
    expect(find.text('Actualizar motivo'), findsOneWidget);
    expect(find.text('Registrado por ti · 02/12/2026 · 21:05'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('aviso que no es de deuda → sin botón de motivo', (tester) async {
    await launch(tester);
    final router = tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!;
    (router as dynamic).go('/home/notifications/5');
    await tester.pumpAndSettle();

    expect(find.text('Corte de agua'), findsOneWidget);
    expect(find.text('Registrar motivo'), findsNothing);
    expect(find.text('Actualizar motivo'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  group('AppNotification.isDebtNotice', () {
    AppNotification n(String title, [String? type]) => AppNotification(id: 1, userId: 2, title: title, content: '', type: type);
    test('nuevos por type', () {
      expect(n('Lo que sea', 'DEBT_REMINDER').isDebtNotice, isTrue);
      expect(n('Aviso de pago vencido', 'GENERAL').isDebtNotice, isFalse);
    });
    test('antiguos por título', () {
      expect(n('Aviso de pago vencido').isDebtNotice, isTrue);
      expect(n('Recordatorio de pago').isDebtNotice, isTrue);
      expect(n('Corte de agua').isDebtNotice, isFalse);
    });
  });

  group('NotificationsPoller', () {
    late MockNotificationsRepository repo;
    setUp(() {
      repo = MockNotificationsRepository();
      registerFallbackValue('');
    });
    AppNotification n(int id, String createdAt, {bool read = false}) =>
        AppNotification(id: id, userId: 2, title: 'Aviso $id', content: '', createdAt: createdAt, read: read);

    test('primera vez solo fija la marca; luego anuncia lo nuevo y suma al contador', () {
      fakeAsync((async) {
        final cursor = MemoryNotificationCursorStore();
        when(() => repo.getMine(since: any(named: 'since'))).thenAnswer((i) async =>
            i.namedArguments[#since] == null ? [n(1, t0)] : [n(2, '2026-12-02T21:00:00.000Z')]);
        final poller = NotificationsPoller(repo, cursor: cursor);
        final fresh = <List<AppNotification>>[];
        poller.fresh.listen(fresh.add);

        poller.start(2);
        async.flushMicrotasks();
        expect(fresh, isEmpty, reason: 'no anuncia avisos viejos');
        expect(poller.unread.value, 1);

        async.elapse(const Duration(seconds: 45));
        expect(fresh.single.single.id, 2);
        expect(poller.unread.value, 2);
        verify(() => repo.getMine(since: t0)).called(1);
        poller.dispose();
      });
    });

    test('stop() cancela el polling', () {
      fakeAsync((async) {
        when(() => repo.getMine(since: any(named: 'since'))).thenAnswer((_) async => const []);
        final poller = NotificationsPoller(repo);
        poller.start(2);
        async.elapse(const Duration(seconds: 100));
        poller.stop();
        clearInteractions(repo);
        async.elapse(const Duration(minutes: 10));
        verifyNever(() => repo.getMine(since: any(named: 'since')));
        expect(poller.isRunning, isFalse);
        poller.dispose();
      });
    });
  });

  test('tarea de fondo (Android): notifica solo lo nuevo y avanza la marca', () async {
    final api = fakeApi();
    api.routes['GET /api/v1/notifications/me'] = FakeRoute(200, [debt]);
    final session = MemorySessionStorage()
      ..token = 'fake-jwt'
      ..userJson = jsonEncode({'id': 2});
    final cursor = MemoryNotificationCursorStore();
    await cursor.write(2, t0);
    final shown = <String>[];
    final n = await checkNewNotificationsInBackground(
      session: session,
      cursorStore: cursor,
      show: (id, title, body) async => shown.add('$id $title'),
      httpAdapter: api,
    );
    expect(n, 1);
    expect(shown, ['7 Aviso de pago vencido']);
    expect(await cursor.read(2), '2026-12-02T21:00:00.000Z');
    expect(api.requests.single.uri.queryParameters['since'], t0);
  });
}
