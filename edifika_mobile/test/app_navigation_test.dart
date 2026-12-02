import 'dart:convert';

import 'package:edifika_mobile/app/app.dart';
import 'package:edifika_mobile/app/app_dependencies.dart';
import 'package:edifika_mobile/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers/fake_http_adapter.dart';
import 'helpers/memory_session_storage.dart';

/// Recorre la app completa (router real, repositorios reales, HTTP simulado
/// con respuestas de db.json) para verificar la navegación entre pestañas.
void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final inThreeDays = Formatters.apiDate(DateTime.now().add(const Duration(days: 3)));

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
        'GET /api/v1/payments/summary/me': const FakeRoute(200, {'totalPending': 850, 'totalOverdue': 850, 'totalPaid': 0, 'openFees': 1}),
        'GET /api/v1/payments/fees': const FakeRoute(200, [
          {'id': 1, 'unitId': 2, 'description': 'Cuota octubre', 'amount': 850, 'paidAmount': 0, 'balance': 850, 'dueDate': '2026-06-30', 'status': 'PENDING', 'overdue': true},
        ]),
        'GET /api/v1/payments/notices': const FakeRoute(200, []),
        'GET /api/v1/payments': const FakeRoute(200, []),
        'GET /api/v1/payments/expenses': FakeRoute(200, [
          {'id': 1, 'buildingId': 1, 'category': 'CLEANING', 'description': 'Útiles de limpieza', 'amount': 300, 'expenseDate': Formatters.apiDate(DateTime.now())},
        ]),
        'GET /api/v1/common-areas': const FakeRoute(200, [
          {'id': 1, 'buildingId': 1, 'name': 'Piscina principal Mayor', 'capacity': 11, 'openTime': '08:00', 'closeTime': '22:00', 'maxHours': 2, 'price': 0, 'penaltyAmount': 0, 'active': true},
        ]),
        'GET /api/v1/reservations': FakeRoute(200, [
          {'id': 4, 'userId': 2, 'commonAreaId': 1, 'commonAreaName': 'Piscina principal Mayor', 'unitId': 2, 'reservationDate': inThreeDays, 'startTime': '10:00', 'endTime': '11:00', 'status': 'ACTIVE'},
        ]),
        'GET /api/v1/notifications/user/2': const FakeRoute(200, {'content': []}),
        'GET /api/v1/announcements': const FakeRoute(200, []),
        'GET /api/v1/posts': const FakeRoute(200, {
          'content': [
            {'id': 1, 'title': 'Mantenimiento del ascensor', 'content': '¿Terminará hoy?', 'residentId': 2, 'authorName': 'Residente Demo', 'createdAt': '2026-06-22T14:15:00'},
          ],
        }),
      });

  Future<void> launchSignedIn(WidgetTester tester, {List<String> roles = const ['OWNER']}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    final session = MemorySessionStorage()
      ..token = 'fake-jwt-token-resident'
      ..userJson = jsonEncode({
        'id': 2,
        'email': 'resident@edifika.com',
        'token': 'fake-jwt-token-resident',
        'fullName': 'Residente Demo',
        'roles': roles,
      });
    await tester.pumpWidget(EdifikaApp(dependencies: AppDependencies.create(session: session, httpAdapter: fakeApi())));
    await tester.pumpAndSettle();
  }

  // Con 6 pestañas solo se rotula la seleccionada: se toca el destino completo, no el texto.
  Finder tab(String label) => find.ancestor(
        of: find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
        matching: find.byType(NavigationDestination),
      );

  testWidgets('una sesión guardada abre Inicio con la próxima reserva', (tester) async {
    await launchSignedIn(tester);

    expect(find.text('Hola, Residente Demo'), findsOneWidget);
    expect(find.text('Piscina principal Mayor'), findsOneWidget);
  });

  testWidgets('cada pestaña abre su pantalla', (tester) async {
    await launchSignedIn(tester);

    await tester.tap(tab('Comunidad'));
    await tester.pumpAndSettle();
    expect(find.text('Comunidades'), findsOneWidget);

    await tester.tap(tab('Cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Mis deudas'), findsOneWidget);

    await tester.tap(tab('Anuncios'));
    await tester.pumpAndSettle();
    expect(find.text('No hay anuncios de tu edificio.'), findsOneWidget);

    await tester.tap(tab('Gastos'));
    await tester.pumpAndSettle();
    expect(find.text('¿En qué se gasta?'), findsOneWidget);
    expect(find.text('Limpieza'), findsOneWidget);
    expect(find.text('Tu cuota'), findsOneWidget);

    await tester.tap(tab('Reservas'));
    await tester.pumpAndSettle();
    expect(find.text('Áreas disponibles'), findsOneWidget);

    await tester.tap(tab('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Residente Demo'), findsOneWidget);
  });

  testWidgets('reserva desde Inicio → detalle (pestaña Reservas) → volver a la lista', (tester) async {
    await launchSignedIn(tester);

    await tester.tap(find.text('Piscina principal Mayor'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle de la reserva'), findsOneWidget);
    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.selectedIndex, 3, reason: 'el detalle vive en la pestaña Reservas');

    await tester.ensureVisible(find.text('Volver a mis reservas'));
    await tester.tap(find.text('Volver a mis reservas'));
    await tester.pumpAndSettle();
    expect(find.text('Áreas disponibles'), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);
  });

  testWidgets('desde Inicio, "Ver mis pagos" abre Mis pagos con flecha atrás a Mis deudas', (tester) async {
    await launchSignedIn(tester);

    await tester.tap(find.text('Ver mis pagos →'));
    await tester.pumpAndSettle();
    expect(find.text('Mis pagos'), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Mis deudas'), findsOneWidget);
  });

  testWidgets('el inquilino no tiene Cuenta ni Gastos', (tester) async {
    await launchSignedIn(tester, roles: ['TENANT']);

    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Mi deuda total'), findsNothing);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Gastos')), findsNothing);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cuenta')), findsNothing);
  });
}
