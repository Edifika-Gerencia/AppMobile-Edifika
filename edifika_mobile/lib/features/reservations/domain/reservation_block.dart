import 'reservation_models.dart';

/// Una reserva mostrada como bloque horario ("16:00–18:00").
///
/// El backend reserva por rango, así que cada bloque es una sola reserva; se
/// conserva la lista para no cambiar la API de las pantallas.
class ReservationBlock {
  const ReservationBlock(this.reservations);

  /// No vacía.
  final List<Reservation> reservations;

  Reservation get first => reservations.first;
  int get commonAreaId => first.commonAreaId;
  String get date => first.reservationDate;
  int get fromHour => first.timeSlot;
  int get toHour => reservations.last.endSlot;
  String get status => first.status.toUpperCase();
  int get guests => first.numberOfGuests;
  List<int> get ids => [for (final r in reservations) r.id];

  /// Código legible para el residente, p. ej. `R-20261017-12`.
  String get code => 'R-${date.replaceAll('-', '')}-${first.id}';

  DateTime get start {
    final day = DateTime.parse(date);
    return DateTime(day.year, day.month, day.day, fromHour);
  }

  bool isUpcoming(DateTime now) => status == 'ACTIVE' && !start.add(Duration(hours: toHour - fromHour)).isBefore(now);
}

/// Un bloque por reserva, ordenados por fecha y hora de inicio.
List<ReservationBlock> groupReservations(Iterable<Reservation> reservations) =>
    [for (final r in reservations) ReservationBlock([r])]..sort((a, b) => a.start.compareTo(b.start));
