import 'package:edifika_mobile/core/network/api_exception.dart';
import 'package:edifika_mobile/features/reservations/domain/reservation_block.dart';
import 'package:edifika_mobile/features/reservations/presentation/new_reservation_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

void main() {
  group('groupReservations', () {
    test('un bloque por reserva, ordenados por inicio', () {
      final blocks = groupReservations([
        reservation(id: 3, slot: 18, end: 20),
        reservation(id: 2, slot: 16, end: 18, status: 'CANCELLED'),
      ]);

      expect(blocks.map((b) => (b.fromHour, b.toHour, b.status)).toList(), [
        (16, 18, 'CANCELLED'),
        (18, 20, 'ACTIVE'),
      ]);
      expect(blocks.last.ids, [3]);
    });
  });

  group('NewReservationCubit', () {
    late MockReservationsRepository repository;
    final now = DateTime(2026, 10, 15, 9);

    NewReservationCubit build() => NewReservationCubit(repository, areas: const [pool], unitId: 2, now: () => now);

    void stubAvailability([List<({int from, int to})> slots = const []]) {
      when(() => repository.getOccupiedSlots(commonAreaId: any(named: 'commonAreaId'), date: any(named: 'date')))
          .thenAnswer((_) async => slots);
    }

    void stubCreate() {
      when(() => repository.createReservation(
            commonAreaId: any(named: 'commonAreaId'),
            unitId: any(named: 'unitId'),
            reservationDate: any(named: 'reservationDate'),
            fromHour: any(named: 'fromHour'),
            toHour: any(named: 'toHour'),
            notes: any(named: 'notes'),
          )).thenAnswer((inv) async => reservation(
            id: 100,
            slot: inv.namedArguments[#fromHour] as int,
            end: inv.namedArguments[#toHour] as int,
            date: inv.namedArguments[#reservationDate] as String,
          ));
    }

    setUp(() => repository = MockReservationsRepository());

    test('arranca mañana con la primera área disponible, dentro de su horario', () async {
      stubAvailability();
      final cubit = build();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.areaId, pool.id);
      expect(cubit.state.apiDate, '2026-10-16');
      expect(cubit.state.fromHour, greaterThanOrEqualTo(pool.openHour));
    });

    test('marca conflicto con las franjas ocupadas de /availability antes de enviar', () async {
      stubAvailability([(from: 11, to: 12)]);
      final cubit = build();
      await Future<void>.delayed(Duration.zero);
      cubit
        ..selectFrom(10)
        ..selectTo(12)
        ..acceptRules(true);

      expect(cubit.state.conflictingHours, [11]);
      await cubit.submit();

      expect(cubit.state.error, contains('Horario ocupado'));
      verifyNever(() => repository.createReservation(
            commonAreaId: any(named: 'commonAreaId'),
            unitId: any(named: 'unitId'),
            reservationDate: any(named: 'reservationDate'),
            fromHour: any(named: 'fromHour'),
            toHour: any(named: 'toHour'),
            notes: any(named: 'notes'),
          ));
    });

    test('valida horario de atención, máximo de horas y de asistentes', () {
      stubAvailability();
      final cubit = build()
        ..selectFrom(8)
        ..selectTo(12);
      expect(cubit.state.validationError(now), contains('hasta 3 horas'));

      cubit
        ..selectTo(9)
        ..setGuests(11);
      expect(cubit.state.validationError(now), contains('Máximo 10'));

      cubit
        ..setGuests(2)
        ..selectFrom(6)
        ..selectTo(7);
      expect(cubit.state.validationError(now), contains('atiende de 08:00 a 22:00'));
    });

    test('exige aceptar las reglas', () async {
      stubAvailability();
      final cubit = build();
      await cubit.submit();
      expect(cubit.state.error, contains('aceptar las reglas'));
    });

    test('un rango de 2 horas crea UNA reserva con inicio y fin', () async {
      stubAvailability();
      stubCreate();
      final cubit = build()
        ..selectFrom(16)
        ..selectTo(18)
        ..setGuests(4)
        ..acceptRules(true);

      await cubit.submit();

      expect(cubit.state.created?.fromHour, 16);
      expect(cubit.state.created?.toHour, 18);
      verify(() => repository.createReservation(
            commonAreaId: 1,
            unitId: 2,
            reservationDate: '2026-10-16',
            fromHour: 16,
            toHour: 18,
            notes: 'Asistentes: 4',
          )).called(1);
    });

    test('un 409 del backend se muestra y recarga la disponibilidad', () async {
      stubAvailability();
      when(() => repository.createReservation(
            commonAreaId: any(named: 'commonAreaId'),
            unitId: any(named: 'unitId'),
            reservationDate: any(named: 'reservationDate'),
            fromHour: any(named: 'fromHour'),
            toHour: any(named: 'toHour'),
            notes: any(named: 'notes'),
          )).thenThrow(const ApiException(ApiErrorKind.conflict, 'El horario se superpone con otra reserva del area', statusCode: 409));

      final cubit = build()
        ..selectFrom(16)
        ..selectTo(18)
        ..acceptRules(true);
      await cubit.submit();

      expect(cubit.state.created, isNull);
      expect(cubit.state.error, 'El horario se superpone con otra reserva del area');
      verify(() => repository.getOccupiedSlots(commonAreaId: 1, date: '2026-10-16')).called(greaterThan(1));
    });
  });
}
