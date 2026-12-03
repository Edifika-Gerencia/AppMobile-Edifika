import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../domain/reservation_block.dart';
import '../domain/reservation_models.dart';
import '../domain/reservations_repository.dart';

part 'new_reservation_cubit.freezed.dart';

/// Horario por defecto si el área no informa apertura/cierre.
const firstBookableHour = 6;
const lastBookableHour = 22;

@freezed
abstract class NewReservationState with _$NewReservationState {
  const factory NewReservationState({
    required List<CommonArea> areas,
    int? areaId,
    required DateTime date,
    @Default(10) int fromHour,
    @Default(11) int toHour,
    @Default(1) int guests,

    /// Horas ocupadas del área en la fecha elegida (`/availability`).
    @Default(<int>{}) Set<int> takenHours,
    @Default(false) bool loadingAvailability,
    @Default(false) bool acceptedRules,
    @Default(false) bool submitting,
    String? error,
    ReservationBlock? created,

    /// Se incrementa cada vez que el backend rechaza la reserva por deuda (409 DEBT_PENDING):
    /// la pantalla muestra el banner. [debtAmount] es el monto vencido informado.
    @Default(0) int debtBlocks,
    @Default(0) double debtAmount,
  }) = _NewReservationState;

  const NewReservationState._();

  CommonArea? get area => areas.where((a) => a.id == areaId).firstOrNull;

  String get apiDate => Formatters.apiDate(date);

  int get openHour => area?.openHour ?? firstBookableHour;
  int get closeHour => area?.closeHour ?? lastBookableHour;

  /// Horas del rango elegido: [fromHour, toHour).
  List<int> get hours => [for (var h = fromHour; h < toHour; h++) h];

  List<int> get conflictingHours => hours.where(takenHours.contains).toList();

  /// Total a pagar: precio por hora × horas (lo cobra el backend al departamento).
  double get price => (area?.rules?.price ?? 0) * hours.length;

  /// Motivo por el que no se puede reservar, o `null` si el horario es válido.
  /// El backend repite estas validaciones.
  String? validationError(DateTime now) {
    final selected = area;
    if (selected == null) return 'Elige un área común.';
    if (!selected.isAvailable) return '${selected.name} no está disponible.';
    if (toHour <= fromHour) return 'La hora de fin debe ser posterior a la de inicio.';
    if (fromHour < openHour || toHour > closeHour) {
      return '${selected.name} atiende de ${Formatters.hour(openHour)} a ${Formatters.hour(closeHour)}.';
    }
    final start = DateTime(date.year, date.month, date.day, fromHour);
    if (start.isBefore(now)) return 'Elige un horario futuro.';
    final maxHours = selected.rules?.maxReservationHours ?? 0;
    if (maxHours > 0 && hours.length > maxHours) {
      return 'Puedes reservar hasta $maxHours ${maxHours == 1 ? 'hora' : 'horas'} seguidas.';
    }
    if (selected.maxCapacity > 0 && guests > selected.maxCapacity) {
      return 'Máximo ${selected.maxCapacity} asistentes por reserva.';
    }
    if (guests < 1) return 'Indica al menos 1 asistente.';
    if (conflictingHours.isNotEmpty) {
      return 'Horario ocupado: ${conflictingHours.map((h) => Formatters.hourRange(h, h + 1)).join(', ')}.';
    }
    return null;
  }
}

/// Mockup 06 · Nueva reserva.
class NewReservationCubit extends Cubit<NewReservationState> {
  NewReservationCubit(
    this._repository, {
    required List<CommonArea> areas,
    required this.unitId,
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(NewReservationState(
          areas: areas,
          areaId: areas.where((a) => a.isAvailable).firstOrNull?.id,
          date: _tomorrow((now ?? DateTime.now)()),
        )) {
    _fitHoursToArea();
    loadAvailability();
  }

  final ReservationsRepository _repository;

  /// Departamento del residente desde el que se reserva.
  final int unitId;
  final DateTime Function() _now;

  static DateTime _tomorrow(DateTime now) => DateTime(now.year, now.month, now.day + 1);

  void selectArea(int? id) {
    emit(state.copyWith(areaId: id, error: null, takenHours: const {}));
    _fitHoursToArea();
    loadAvailability();
  }

  void selectDate(DateTime date) {
    emit(state.copyWith(date: date, error: null, takenHours: const {}));
    loadAvailability();
  }

  void selectFrom(int hour) {
    // Mantiene la duración elegida al mover la hora de inicio.
    final duration = (state.toHour - state.fromHour).clamp(1, 24);
    emit(state.copyWith(fromHour: hour, toHour: (hour + duration).clamp(hour + 1, state.closeHour), error: null));
  }

  void selectTo(int hour) => emit(state.copyWith(toHour: hour, error: null));
  void setGuests(int guests) => emit(state.copyWith(guests: guests, error: null));
  void acceptRules(bool value) => emit(state.copyWith(acceptedRules: value));

  /// Ajusta el rango al horario de atención del área elegida.
  void _fitHoursToArea() {
    final open = state.openHour;
    final close = state.closeHour;
    if (state.fromHour >= open && state.toHour <= close && state.toHour > state.fromHour) return;
    final from = open.clamp(0, close - 1);
    emit(state.copyWith(fromHour: from, toHour: (from + 1).clamp(from + 1, close)));
  }

  Future<void> loadAvailability() async {
    final areaId = state.areaId;
    if (areaId == null) return;
    final date = state.apiDate;
    emit(state.copyWith(loadingAvailability: true));
    try {
      final slots = await _repository.getOccupiedSlots(commonAreaId: areaId, date: date);
      // Ignora respuestas de una selección anterior.
      if (isClosed || state.areaId != areaId || state.apiDate != date) return;
      emit(state.copyWith(takenHours: occupiedHours(slots), loadingAvailability: false));
    } on ApiException {
      // Sin disponibilidad se puede intentar igual: el backend rechaza los cruces.
      if (!isClosed) emit(state.copyWith(loadingAvailability: false));
    }
  }

  Future<void> submit() async {
    final invalid = state.validationError(_now());
    if (invalid != null) {
      emit(state.copyWith(error: invalid));
      return;
    }
    if (!state.acceptedRules) {
      emit(state.copyWith(error: 'Debes aceptar las reglas del área común.'));
      return;
    }

    emit(state.copyWith(submitting: true, error: null));
    try {
      final created = await _repository.createReservation(
        commonAreaId: state.areaId!,
        unitId: unitId,
        reservationDate: state.apiDate,
        fromHour: state.fromHour,
        toHour: state.toHour,
        notes: 'Asistentes: ${state.guests}',
      );
      emit(state.copyWith(submitting: false, created: ReservationBlock([created])));
    } on ApiException catch (error) {
      if (error.statusCode == 409 && error.code == 'DEBT_PENDING') {
        final amount = error.data?['overdueAmount'];
        emit(state.copyWith(
          submitting: false,
          debtBlocks: state.debtBlocks + 1,
          debtAmount: amount is num ? amount.toDouble() : double.tryParse('$amount') ?? 0,
        ));
        return;
      }
      emit(state.copyWith(submitting: false, error: error.message));
      await loadAvailability();
    }
  }
}
