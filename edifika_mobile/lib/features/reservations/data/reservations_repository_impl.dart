import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/events/data_changes.dart';
import '../../../core/network/api_client.dart';
import '../domain/reservation_models.dart';
import '../domain/reservations_repository.dart';

class ReservationsRepositoryImpl implements ReservationsRepository {
  ReservationsRepositoryImpl(this._dio, [this._changes]);

  final Dio _dio;
  final DataChanges? _changes;

  @override
  Future<List<CommonArea>> getCommonAreas() => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.commonAreas);
        return parseList(response.data, CommonArea.fromJson);
      });

  @override
  Future<List<Reservation>> getReservations() => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.reservations);
        return parseList(response.data, Reservation.fromJson);
      });

  @override
  Future<List<({int from, int to})>> getOccupiedSlots({required int commonAreaId, required String date}) =>
      guardApiCall(() async {
        final response = await _dio.get<Object>(
          ApiEndpoints.areaAvailability(commonAreaId),
          queryParameters: {'date': date},
        );
        return parseList(
          response.data,
          (json) => (from: parseHour(json['startTime']), to: parseHour(json['endTime'], ceil: true)),
        );
      });

  @override
  Future<Reservation> createReservation({
    required int commonAreaId,
    required int unitId,
    required String reservationDate,
    required int fromHour,
    required int toHour,
    String? notes,
  }) =>
      guardApiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.reservations,
          data: {
            'commonAreaId': commonAreaId,
            'unitId': unitId,
            'reservationDate': reservationDate,
            'startTime': apiTime(fromHour),
            // 24 no es una hora válida: se usa el último minuto del día.
            'endTime': toHour >= 24 ? '23:59' : apiTime(toHour),
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          },
        );
        _changes?.notify();
        return Reservation.fromJson(response.data!);
      });

  @override
  Future<Reservation> cancelReservation(int reservationId) => guardApiCall(() async {
        final response = await _dio.put<Map<String, dynamic>>(ApiEndpoints.cancelReservation(reservationId));
        _changes?.notify();
        return Reservation.fromJson(response.data!);
      });
}
