import 'reservation_models.dart';

abstract class ReservationsRepository {
  /// Áreas comunes activas del edificio del residente.
  Future<List<CommonArea>> getCommonAreas();

  /// Reservas del residente (el backend solo devuelve las del usuario del token).
  Future<List<Reservation>> getReservations();

  /// Franjas ocupadas de un área en una fecha (`yyyy-MM-dd`), en horas.
  Future<List<({int from, int to})>> getOccupiedSlots({required int commonAreaId, required String date});

  /// Lanza `ApiException` con `ApiErrorKind.conflict` si el horario se superpone.
  Future<Reservation> createReservation({
    required int commonAreaId,
    required int unitId,
    required String reservationDate,
    required int fromHour,
    required int toHour,
    String? notes,
  });

  Future<Reservation> cancelReservation(int reservationId);
}
