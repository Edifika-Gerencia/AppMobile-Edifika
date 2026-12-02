import 'package:dio/dio.dart';
import 'package:edifika_mobile/core/network/api_client.dart';
import 'package:edifika_mobile/core/network/api_exception.dart';
import 'package:edifika_mobile/features/announcements/data/announcements_repository_impl.dart';
import 'package:edifika_mobile/features/expenses/data/expenses_repository_impl.dart';
import 'package:edifika_mobile/features/expenses/domain/expense.dart';
import 'package:edifika_mobile/features/forum/data/forum_repository_impl.dart';
import 'package:edifika_mobile/features/notifications/data/notifications_repository_impl.dart';
import 'package:edifika_mobile/features/payments/data/payments_repository_impl.dart';
import 'package:edifika_mobile/features/payments/domain/payment_models.dart';
import 'package:edifika_mobile/features/reservations/data/reservations_repository_impl.dart';
import 'package:edifika_mobile/features/reservations/domain/reservation_models.dart';
import 'package:edifika_mobile/features/residential/data/residential_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/memory_session_storage.dart';

// Payloads con la forma de los DTOs de los microservicios (vía API Gateway).
const _fee = {
  'id': 1,
  'buildingId': 1,
  'unitId': 2,
  'period': '2026-06',
  'type': 'MAINTENANCE',
  'description': 'Cuota de mantenimiento junio 2026',
  'amount': 850.00,
  'paidAmount': 350.00,
  'balance': 500.00,
  'dueDate': '2026-06-30',
  'status': 'PARTIAL',
  'overdue': false,
};
const _payment = {
  'id': 1,
  'feeId': 1,
  'buildingId': 1,
  'unitId': 2,
  'registeredBy': 9,
  'amount': 350.00,
  'method': 'YAPE_PLIN',
  'reference': 'OP-1',
  'paymentDate': '2026-06-10',
  'status': 'REGISTERED',
  'receiptId': 4,
  'receiptNumber': 'R-000004',
};
const _commonArea = {
  'id': 1,
  'buildingId': 1,
  'name': 'Piscina principal',
  'description': 'Uso con gorro',
  'capacity': 11,
  'openTime': '08:00:00',
  'closeTime': '21:30:00',
  'maxHours': 2,
  'price': 15.00,
  'penaltyAmount': 20.00,
  'active': true,
};
Map<String, Object> _reservation({int id = 1, String start = '09:00:00', String end = '11:00:00', String status = 'ACTIVE'}) => {
      'id': id,
      'commonAreaId': 1,
      'commonAreaName': 'Piscina principal',
      'buildingId': 1,
      'unitId': 2,
      'userId': 2,
      'reservationDate': '2026-06-25',
      'startTime': start,
      'endTime': end,
      'status': status,
      'price': 30.00,
      'penaltyApplied': false,
      'penaltyAmount': 0,
      'notes': 'Asistentes: 4',
    };

void main() {
  late FakeHttpAdapter adapter;
  late Dio dio;

  setUp(() {
    adapter = FakeHttpAdapter({});
    dio = createApiClient(session: MemorySessionStorage(), onUnauthorized: () {}, baseUrl: 'http://test/api/v1')
      ..httpClientAdapter = adapter;
  });

  group('ResidentialRepository', () {
    test('unidad activa del residente vía /residential/my-units (propietario primero)', () async {
      adapter.routes['GET /api/v1/residential/my-units'] = const FakeRoute(200, [
        {'idUserUnit': 7, 'idUnit': 5, 'idBuilding': 1, 'unitNumber': 301, 'idUser': 2, 'status': 'ACTIVE', 'relationType': 'TENANT'},
        {'idUserUnit': 8, 'idUnit': 2, 'idBuilding': 1, 'unitNumber': 102, 'idUser': 2, 'status': 'ACTIVE', 'relationType': 'OWNER'},
      ]);

      final me = await ResidentialRepositoryImpl(dio).getMyResidence();

      expect(me.buildingId, 1);
      expect(me.unitId, 2);
      expect(me.relationType, 'OWNER');
    });

    test('lista vacía → 404 (sin unidad asignada)', () async {
      adapter.routes['GET /api/v1/residential/my-units'] = const FakeRoute(200, []);

      await expectLater(
        ResidentialRepositoryImpl(dio).getMyResidence(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );
    });

    test('edificio desde GET /residential/buildings', () async {
      adapter.routes['GET /api/v1/residential/buildings'] = const FakeRoute(200, [
        {'idBuilding': 1, 'name': 'Residencial Los Alamos', 'address': 'Av. 1', 'district': 'San Miguel', 'city': 'Lima'},
      ]);

      final building = await ResidentialRepositoryImpl(dio).getBuilding(1);

      expect(building.name, 'Residencial Los Alamos');
    });
  });

  group('PaymentsRepository', () {
    test('cobros por unidad y pagos del residente', () async {
      adapter.routes['GET /api/v1/payments/fees'] = const FakeRoute(200, [_fee]);
      adapter.routes['GET /api/v1/payments'] = const FakeRoute(200, [_payment]);
      final repository = PaymentsRepositoryImpl(dio);

      final debts = await repository.getDebtsByUnit(2);
      final payments = await repository.getMyPayments();

      expect(adapter.requests.first.queryParameters, {'unitId': 2});
      expect(debts.single.amount, 500.0, reason: 'el monto a mostrar es el saldo');
      expect(debts.single.total, 850.0);
      expect(debts.single.isPartial, isTrue);
      expect(payments.single.paymentMethod, 'YAPE_PLIN');
      expect(payments.single.receiptNumber, 'R-000004');
      expect(payments.single.isRegistered, isTrue);
    });

    test('Debt.isOverdue: pendiente y con fecha vencida', () {
      final debt = Debt.fromJson(_fee);
      final paid = Debt.fromJson({..._fee, 'status': 'PAID'});

      expect(debt.isOverdue(DateTime(2026, 7, 1)), isTrue);
      expect(debt.isOverdue(DateTime(2026, 6, 1)), isFalse);
      expect(paid.isOverdue(DateTime(2026, 7, 1)), isFalse);
    });

    test('informar pago envía el cuerpo de NoticeRequest', () async {
      adapter.routes['POST /api/v1/payments/notices'] = const FakeRoute(201, {
        'id': 3, 'feeId': 1, 'amount': 500, 'method': 'TRANSFER', 'operationNumber': '00123', 'paidDate': '2026-06-20', 'status': 'PENDING',
      });

      final notice = await PaymentsRepositoryImpl(dio).submitNotice(
        feeId: 1,
        amount: 500,
        method: NoticeMethod.transfer,
        operationNumber: '00123',
        paidDate: '2026-06-20',
      );

      expect(notice.isPending, isTrue);
      expect(adapter.requests.single.data, {
        'feeId': 1,
        'amount': 500.0,
        'method': 'TRANSFER',
        'operationNumber': '00123',
        'paidDate': '2026-06-20',
      });
    });

    test('resumen de deuda del residente', () async {
      adapter.routes['GET /api/v1/payments/summary/me'] = const FakeRoute(200, {
        'unitIds': [2], 'totalPending': 500, 'totalOverdue': 120, 'totalPaid': 350, 'openFees': 2, 'nextDueDate': '2026-07-31',
      });

      final summary = await PaymentsRepositoryImpl(dio).getMySummary();

      expect(summary.totalPending, 500.0);
      expect(summary.totalOverdue, 120.0);
      expect(summary.nextDueDate, '2026-07-31');
    });
  });

  group('ReservationsRepository', () {
    test('áreas comunes: horario, capacidad y reglas', () async {
      adapter.routes['GET /api/v1/common-areas'] = const FakeRoute(200, [_commonArea]);

      final area = (await ReservationsRepositoryImpl(dio).getCommonAreas()).single;

      expect(area.isAvailable, isTrue);
      expect(area.maxCapacity, 11);
      expect(area.openHour, 8);
      expect(area.closeHour, 22, reason: '21:30 se redondea hacia arriba');
      expect(area.rules?.maxReservationHours, 2);
      expect(area.rules?.price, 15.0);
      expect(area.type, 'POOL');
    });

    test('crear reserva envía el cuerpo de ReservationRequest', () async {
      adapter.routes['POST /api/v1/reservations'] = FakeRoute(201, _reservation(id: 4));

      final created = await ReservationsRepositoryImpl(dio).createReservation(
        commonAreaId: 1,
        unitId: 2,
        reservationDate: '2026-06-25',
        fromHour: 9,
        toHour: 11,
        notes: 'Asistentes: 4',
      );

      expect(created.id, 4);
      expect(created.timeSlot, 9);
      expect(created.endSlot, 11);
      expect(created.numberOfGuests, 4);
      expect(adapter.requests.single.data, {
        'commonAreaId': 1,
        'unitId': 2,
        'reservationDate': '2026-06-25',
        'startTime': '09:00',
        'endTime': '11:00',
        'notes': 'Asistentes: 4',
      });
    });

    test('horario superpuesto → ApiException conflict', () async {
      adapter.routes['POST /api/v1/reservations'] =
          const FakeRoute(409, {'message': 'El horario se superpone con otra reserva del area'});

      await expectLater(
        ReservationsRepositoryImpl(dio)
            .createReservation(commonAreaId: 1, unitId: 2, reservationDate: '2026-06-25', fromHour: 9, toHour: 10),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.conflict)),
      );
    });

    test('cancelar usa PUT /reservations/{id}/cancel', () async {
      adapter.routes['PUT /api/v1/reservations/1/cancel'] = FakeRoute(200, _reservation(status: 'CANCELLED'));

      final cancelled = await ReservationsRepositoryImpl(dio).cancelReservation(1);

      expect(cancelled.isActive, isFalse);
    });

    test('disponibilidad: franjas ocupadas → horas', () async {
      adapter.routes['GET /api/v1/common-areas/1/availability'] = const FakeRoute(200, [
        {'startTime': '09:00:00', 'endTime': '11:00:00'},
        {'startTime': '15:00:00', 'endTime': '16:00:00'},
      ]);

      final slots = await ReservationsRepositoryImpl(dio).getOccupiedSlots(commonAreaId: 1, date: '2026-06-25');

      expect(adapter.requests.single.queryParameters, {'date': '2026-06-25'});
      expect(occupiedHours(slots), {9, 10, 15});
    });
  });

  group('Gastos del edificio', () {
    test('GET /payments/expenses con edificio y rango', () async {
      adapter.routes['GET /api/v1/payments/expenses'] = const FakeRoute(200, [
        {'id': 1, 'buildingId': 1, 'category': 'CLEANING', 'description': 'Útiles de limpieza', 'supplier': 'Makro', 'amount': 230.5, 'expenseDate': '2026-06-03'},
        {'id': 2, 'buildingId': 1, 'category': 'RARA', 'description': 'Otro', 'amount': 10, 'expenseDate': '2026-06-04'},
      ]);

      final list = await ExpensesRepositoryImpl(dio)
          .getBuildingExpenses(buildingId: 1, from: DateTime(2026, 1, 1), to: DateTime(2026, 6, 30));

      expect(adapter.requests.single.queryParameters, {'buildingId': 1, 'from': '2026-01-01', 'to': '2026-06-30'});
      expect(list.first.category, ExpenseCategory.cleaning);
      expect(list.first.amount, 230.5);
      expect(list.last.category, ExpenseCategory.other);
    });
  });

  group('Anuncios', () {
    test('ids leídos desde GET /announcements/reads/me', () async {
      adapter.routes['GET /api/v1/announcements/reads/me'] = const FakeRoute(200, [3, 7]);

      final ids = await AnnouncementsRepositoryImpl(dio).getMyReadIds();

      expect(ids, {3, 7});
    });
  });

  group('Foro y notificaciones (respuestas paginadas)', () {
    test('posts del edificio desde { content: [...] }', () async {
      adapter.routes['GET /api/v1/posts'] = const FakeRoute(200, {
        'content': [
          {
            'id': 1,
            'title': 'Mantenimiento del ascensor',
            'content': '¿Terminará hoy?',
            'residentId': 2,
            'buildingId': 1,
            'authorName': 'Ana Pérez',
            'unitNumber': 102,
            'authorRole': 'OWNER',
            'createdAt': '2026-06-22T14:15:00',
            'mine': false,
            'likes': 3,
            'likedByMe': false,
          },
        ],
        'totalElements': 1,
      });

      final posts = await ForumRepositoryImpl(dio).getPosts(1);

      expect(adapter.requests.single.queryParameters['buildingId'], 1);
      expect(posts.single.authorName, 'Ana Pérez');
      expect(posts.single.likes, 3);
    });

    test('notificaciones: status UNREAD/READ y marcar como leída', () async {
      const notification = {
        'id': 1, 'userId': 2, 'title': 'Pago pendiente', 'content': 'Tiene una deuda pendiente.',
        'status': 'UNREAD', 'createdAt': '2026-07-10T20:00:00.000+00:00',
      };
      adapter.routes['GET /api/v1/notifications/user/2'] = const FakeRoute(200, {
        'content': [notification],
      });
      adapter.routes['PATCH /api/v1/notifications/1/read'] = FakeRoute(200, {...notification, 'status': 'READ'});
      final repository = NotificationsRepositoryImpl(dio);

      final list = await repository.getByUser(2);
      final read = await repository.markAsRead(1);

      expect(list.single.read, isFalse);
      expect(read.read, isTrue);
    });
  });
}
