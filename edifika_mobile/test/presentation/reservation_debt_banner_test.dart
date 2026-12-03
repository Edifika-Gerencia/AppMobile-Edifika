import 'dart:convert';

import 'package:edifika_mobile/app/app.dart';
import 'package:edifika_mobile/app/app_dependencies.dart';
import 'package:edifika_mobile/core/network/api_exception.dart';
import 'package:edifika_mobile/core/widgets/app_top_banner.dart';
import 'package:edifika_mobile/features/reservations/presentation/new_reservation_cubit.dart';
import 'package:edifika_mobile/features/reservations/presentation/new_reservation_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fakes.dart';
import '../helpers/memory_session_storage.dart';

/// Regla "moroso no reserva" en la app: banner in-app (no diálogo ni bottom sheet).
void main() {
  setUpAll(() => initializeDateFormatting('es'));
  tearDown(AppTopBanner.hide);

  FakeHttpAdapter fakeApi({required bool hasDebt}) => FakeHttpAdapter({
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
        'GET /api/v1/payments/debt-status/units/2': FakeRoute(200, {
          'hasDebt': hasDebt, 'overdueAmount': hasDebt ? 425.0 : 0, 'overdueFeesCount': hasDebt ? 1 : 0,
        }),
        'GET /api/v1/common-areas': const FakeRoute(200, [
          {'id': 1, 'buildingId': 1, 'name': 'Parrilla', 'capacity': 10, 'openTime': '08:00', 'closeTime': '22:00', 'maxHours': 4, 'price': 0, 'penaltyAmount': 0, 'active': true},
        ]),
        'GET /api/v1/reservations': const FakeRoute(200, []),
        'GET /api/v1/notifications/user/2': const FakeRoute(200, {'content': []}),
        'GET /api/v1/announcements': const FakeRoute(200, []),
      });

  Future<void> launch(WidgetTester tester, {required bool hasDebt}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final session = MemorySessionStorage()
      ..token = 'fake-jwt'
      ..userJson = jsonEncode({'id': 2, 'email': 'r@edifika.com', 'token': 'fake-jwt', 'fullName': 'Residente Demo', 'roles': ['OWNER']});
    await tester.pumpWidget(EdifikaApp(dependencies: AppDependencies.create(session: session, httpAdapter: fakeApi(hasDebt: hasDebt))));
    await tester.pumpAndSettle();
    final reservas = find.ancestor(
      of: find.descendant(of: find.byType(NavigationBar), matching: find.text('Reservas')),
      matching: find.byType(NavigationDestination),
    );
    await tester.tap(reservas);
    await tester.pumpAndSettle();
  }

  /// Espera la respuesta (simulada) de debt-status y a que el banner termine de entrar.
  Future<void> waitBannerVisible(WidgetTester tester) async {
    final title = find.text('No se pudo reservar por deuda vigente');
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (title.evaluate().isNotEmpty && tester.getRect(title).top >= 0) {
        await tester.pump(const Duration(milliseconds: 300));
        return;
      }
    }
    fail('el banner no apareció');
  }

  testWidgets('moroso: al tocar "Nueva reserva" sale el banner y no abre el formulario', (tester) async {
    await launch(tester, hasDebt: true);

    await tester.tap(find.text('Nueva reserva'));
    await waitBannerVisible(tester);

    expect(find.text('No se pudo reservar por deuda vigente'), findsOneWidget);
    expect(find.text('Tienes cuotas vencidas por S/ 425.00. Regulariza tu pago para reservar.'), findsOneWidget);
    expect(find.byType(NewReservationScreen), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);

    // se cierra solo a los 4,5 s
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo reservar por deuda vigente'), findsNothing);
  });

  testWidgets('moroso: tocar el banner lleva a Mis deudas', (tester) async {
    await launch(tester, hasDebt: true);
    await tester.tap(find.text('Nueva reserva'));
    await waitBannerVisible(tester);

    await tester.tap(find.text('No se pudo reservar por deuda vigente'));
    await tester.pumpAndSettle();
    expect(find.text('Mis deudas'), findsOneWidget);
  });

  testWidgets('al día: "Nueva reserva" abre el formulario sin banner', (tester) async {
    await launch(tester, hasDebt: false);

    await tester.tap(find.text('Nueva reserva'));
    await tester.pumpAndSettle();

    expect(find.byType(NewReservationScreen), findsOneWidget);
    expect(find.text('No se pudo reservar por deuda vigente'), findsNothing);
  });

  testWidgets('el banner se cierra al deslizarlo hacia arriba', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => AppTopBanner.show(context, title: 'Título', message: 'Detalle'),
            child: const Text('mostrar'),
          ),
        ),
      ),
    )));
    await tester.tap(find.text('mostrar'));
    await tester.pumpAndSettle();
    expect(find.text('Título'), findsOneWidget);

    await tester.drag(find.text('Título'), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(find.text('Título'), findsNothing);
  });

  test('409 DEBT_PENDING al confirmar: no crea la reserva y pide el banner', () async {
    final repository = MockReservationsRepository();
    when(() => repository.getOccupiedSlots(commonAreaId: any(named: 'commonAreaId'), date: any(named: 'date')))
        .thenAnswer((_) async => const []);
    when(() => repository.createReservation(
          commonAreaId: any(named: 'commonAreaId'),
          unitId: any(named: 'unitId'),
          reservationDate: any(named: 'reservationDate'),
          fromHour: any(named: 'fromHour'),
          toHour: any(named: 'toHour'),
          notes: any(named: 'notes'),
        )).thenThrow(const ApiException(ApiErrorKind.conflict, 'Tienes cuotas vencidas por S/ 425.00. Regulariza tu pago para reservar.',
        statusCode: 409, data: {'code': 'DEBT_PENDING', 'overdueAmount': 425.0, 'overdueFeesCount': 1}));
    final cubit = NewReservationCubit(repository, areas: const [pool], unitId: 2, now: () => DateTime(2026, 10, 15, 9));
    await Future<void>.delayed(Duration.zero);
    cubit
      ..selectFrom(10)
      ..selectTo(11)
      ..acceptRules(true);

    await cubit.submit();

    expect(cubit.state.debtBlocks, 1);
    expect(cubit.state.debtAmount, 425.0);
    expect(cubit.state.created, isNull);
    expect(cubit.state.error, isNull, reason: 'se informa con el banner, no con el error del formulario');
  });
}
