/// Asignación activa del residente (`UserUnitResource` de `GET /residential/my-units`).
class MyResidence {
  const MyResidence({
    required this.buildingId,
    required this.unitId,
    required this.unitNumber,
    required this.relationType,
  });

  factory MyResidence.fromJson(Map<String, dynamic> json) => MyResidence(
        buildingId: (json['idBuilding'] as num).toInt(),
        unitId: (json['idUnit'] as num).toInt(),
        unitNumber: (json['unitNumber'] as num?)?.toInt() ?? 0,
        relationType: json['relationType'] as String? ?? '',
      );

  final int buildingId;
  final int unitId;
  final int unitNumber;

  /// OWNER, TENANT o POSSESSOR.
  final String relationType;
}
