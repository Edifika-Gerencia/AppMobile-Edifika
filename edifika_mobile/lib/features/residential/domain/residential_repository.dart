import 'my_residence.dart';
import 'residential_models.dart';

abstract class ResidentialRepository {
  /// Edificio del residente (de `GET /residential/buildings`, que solo trae los suyos).
  Future<Building> getBuilding(int buildingId);

  Future<Unit> getUnit(int unitId);

  /// Unidad activa del usuario del token (`GET /residential/my-units`).
  /// Lanza ApiException 404 si no tiene unidad asignada.
  Future<MyResidence> getMyResidence();
}
