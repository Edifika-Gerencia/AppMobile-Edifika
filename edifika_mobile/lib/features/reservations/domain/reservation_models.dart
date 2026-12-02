/// Modelos del servicio Reservation (vía API Gateway).
library;

double _num(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

/// `"18:00"` / `"18:00:00"` → 18. Con minutos (p. ej. `"22:30"`) se redondea hacia
/// arriba si [ceil] (fin de un horario) y hacia abajo si no.
int parseHour(Object? time, {bool ceil = false, int fallback = 0}) {
  final parts = '${time ?? ''}'.split(':');
  final hour = int.tryParse(parts.first);
  if (hour == null) return fallback;
  final minutes = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return ceil && minutes > 0 ? hour + 1 : hour;
}

/// `14` → `"14:00"` (formato `LocalTime` que espera el backend).
String apiTime(int hour) => '${hour.toString().padLeft(2, '0')}:00';

/// Reglas del área, derivadas de los campos de `CommonArea`.
class CommonAreaRule {
  const CommonAreaRule({
    this.maxReservationHours = 0,
    this.price = 0,
    this.penaltyAmount = 0,
    this.penaltyHoursBefore = 24,
    this.allowCancellation = true,
  });

  final int maxReservationHours;

  /// Precio por hora reservada (se cobra al departamento).
  final double price;
  final double penaltyAmount;

  /// El backend aplica la penalidad si se cancela con menos de 24 h.
  final int penaltyHoursBefore;
  final bool allowCancellation;

  bool get requiresPayment => price > 0;
}

/// `CommonArea` de `GET /common-areas` (el residente solo recibe las activas de su edificio).
class CommonArea {
  const CommonArea({
    required this.id,
    required this.name,
    required this.status,
    this.buildingId = 0,
    this.description = '',
    this.maxCapacity = 0,
    this.openHour = 6,
    this.closeHour = 22,
    this.rules,
  });

  factory CommonArea.fromJson(Map<String, dynamic> json) {
    final active = json['active'] as bool? ?? true;
    return CommonArea(
      id: (json['id'] as num).toInt(),
      buildingId: (json['buildingId'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'Área común',
      description: json['description'] as String? ?? '',
      status: active ? 'AVAILABLE' : 'INACTIVE',
      maxCapacity: (json['capacity'] as num?)?.toInt() ?? 0,
      openHour: parseHour(json['openTime'], fallback: 6),
      closeHour: parseHour(json['closeTime'], ceil: true, fallback: 22),
      rules: CommonAreaRule(
        maxReservationHours: (json['maxHours'] as num?)?.toInt() ?? 0,
        price: _num(json['price']),
        penaltyAmount: _num(json['penaltyAmount']),
      ),
    );
  }

  final int id;
  final int buildingId;
  final String name;
  final String description;
  final String status;
  final int maxCapacity;
  final int openHour;
  final int closeHour;
  final CommonAreaRule? rules;

  bool get isAvailable => status.toUpperCase() == 'AVAILABLE';

  /// Tipo deducido del nombre (el backend no guarda un tipo), para elegir el ícono.
  String get type {
    final n = name.toLowerCase();
    if (n.contains('piscina')) return 'POOL';
    if (n.contains('gimnasio') || n.contains('gym')) return 'GYM';
    if (n.contains('parrilla') || n.contains('bbq')) return 'BBQ_AREA';
    if (n.contains('salón') || n.contains('salon') || n.contains('fiesta') || n.contains('usos múltiples')) {
      return 'PARTY_ROOM';
    }
    if (n.contains('cowork') || n.contains('reunion') || n.contains('reunión')) return 'MEETING_ROOM';
    if (n.contains('cancha') || n.contains('deport')) return 'SPORTS_COURT';
    if (n.contains('juego') || n.contains('niños')) return 'PLAYGROUND';
    if (n.contains('terraza')) return 'TERRACE';
    if (n.contains('jardín') || n.contains('jardin')) return 'GARDEN';
    if (n.contains('lavander')) return 'LAUNDRY_ROOM';
    return 'OTHER';
  }
}

/// `ReservationView` de `GET /reservations` (el residente solo recibe las suyas).
class Reservation {
  const Reservation({
    required this.id,
    required this.residentId,
    required this.commonAreaId,
    required this.reservationDate,
    required this.timeSlot,
    required this.endSlot,
    required this.status,
    this.unitId = 0,
    this.commonAreaName = '',
    this.price = 0,
    this.penaltyApplied = false,
    this.penaltyAmount = 0,
    this.notes = '',
  });

  factory Reservation.fromJson(Map<String, dynamic> json) {
    final start = parseHour(json['startTime']);
    return Reservation(
      id: (json['id'] as num).toInt(),
      residentId: (json['userId'] as num?)?.toInt() ?? 0,
      commonAreaId: (json['commonAreaId'] as num).toInt(),
      commonAreaName: json['commonAreaName'] as String? ?? '',
      unitId: (json['unitId'] as num?)?.toInt() ?? 0,
      reservationDate: json['reservationDate'] as String? ?? '',
      timeSlot: start,
      endSlot: parseHour(json['endTime'], ceil: true, fallback: start + 1),
      status: json['status'] as String? ?? '',
      price: _num(json['price']),
      penaltyApplied: json['penaltyApplied'] as bool? ?? false,
      penaltyAmount: _num(json['penaltyAmount']),
      notes: json['notes'] as String? ?? '',
    );
  }

  final int id;
  final int residentId;
  final int commonAreaId;
  final String commonAreaName;
  final int unitId;

  /// `yyyy-MM-dd`
  final String reservationDate;

  /// Hora de inicio (0-23).
  final int timeSlot;

  /// Hora de fin (exclusiva).
  final int endSlot;

  /// ACTIVE o CANCELLED.
  final String status;
  final double price;
  final bool penaltyApplied;
  final double penaltyAmount;
  final String notes;

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  /// Asistentes guardados en las notas ("Asistentes: 4").
  int get numberOfGuests {
    final match = RegExp(r'Asistentes:\s*(\d+)').firstMatch(notes);
    return match == null ? 0 : int.parse(match.group(1)!);
  }
}

/// Horas ocupadas a partir de las franjas de `GET /common-areas/{id}/availability`.
Set<int> occupiedHours(Iterable<({int from, int to})> slots) => {
      for (final s in slots)
        for (var h = s.from; h < s.to; h++) h,
    };
