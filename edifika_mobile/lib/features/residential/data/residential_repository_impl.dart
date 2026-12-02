import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/my_residence.dart';
import '../domain/residential_models.dart';
import '../domain/residential_repository.dart';

class ResidentialRepositoryImpl implements ResidentialRepository {
  ResidentialRepositoryImpl(this._dio);

  final Dio _dio;

  /// El residente solo recibe los edificios donde vive; no existe `GET /buildings/{id}`.
  @override
  Future<Building> getBuilding(int buildingId) => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.buildings);
        final building = parseList(response.data, Building.fromJson).where((b) => b.id == buildingId).firstOrNull;
        if (building == null) throw const ApiException(ApiErrorKind.notFound, 'No se encontró tu edificio.', statusCode: 404);
        return building;
      });

  @override
  Future<Unit> getUnit(int unitId) => guardApiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>('${ApiEndpoints.units}/$unitId');
        return Unit.fromJson(response.data!);
      });

  /// Toma la primera asignación activa; propietario antes que inquilino.
  @override
  Future<MyResidence> getMyResidence() => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.myUnits);
        final units = parseList(response.data, MyResidence.fromJson)
          ..sort((a, b) => (a.relationType == 'OWNER' ? 0 : 1).compareTo(b.relationType == 'OWNER' ? 0 : 1));
        if (units.isEmpty) {
          throw const ApiException(ApiErrorKind.notFound, 'Sin departamento asignado.', statusCode: 404);
        }
        return units.first;
      });
}
