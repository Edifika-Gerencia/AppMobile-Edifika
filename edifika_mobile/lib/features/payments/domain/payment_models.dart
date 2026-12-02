/// Modelos del servicio Payment (vía API Gateway). Montos en soles (PEN).
library;

double _num(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

/// Cobro del departamento: `FeeView` de `GET /payments/fees`.
/// [amount] es el **saldo pendiente**; [total] el monto original del cobro.
class Debt {
  const Debt({
    required this.id,
    required this.unitId,
    required this.description,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.total = 0,
    this.paidAmount = 0,
    this.period = '',
    this.type = '',
    this.overdue = false,
    this.currency = 'PEN',
  });

  factory Debt.fromJson(Map<String, dynamic> json) => Debt(
        id: (json['id'] as num).toInt(),
        unitId: (json['unitId'] as num?)?.toInt() ?? 0,
        description: json['description'] as String? ?? '',
        amount: _num(json['balance'] ?? json['amount']),
        total: _num(json['amount']),
        paidAmount: _num(json['paidAmount']),
        dueDate: json['dueDate'] as String? ?? '',
        status: json['status'] as String? ?? '',
        period: json['period'] as String? ?? '',
        type: json['type'] as String? ?? '',
        overdue: json['overdue'] as bool? ?? false,
      );

  final int id;
  final int unitId;
  final String description;
  final double amount;
  final double total;
  final double paidAmount;
  final String currency;
  final String dueDate;

  /// PENDING, PARTIAL, PAID o CANCELLED.
  final String status;

  /// `yyyy-MM`.
  final String period;

  /// MAINTENANCE, EXTRAORDINARY, WATER, RESERVATION u OTHER.
  final String type;
  final bool overdue;

  bool get isPending => const {'PENDING', 'PARTIAL'}.contains(status.toUpperCase());
  bool get isPartial => status.toUpperCase() == 'PARTIAL';

  bool isOverdue(DateTime now) {
    final due = DateTime.tryParse(dueDate);
    return isPending && (overdue || (due != null && due.isBefore(DateTime(now.year, now.month, now.day))));
  }

  String get typeLabel => switch (type.toUpperCase()) {
        'MAINTENANCE' => 'Cuota de mantenimiento',
        'EXTRAORDINARY' => 'Cuota extraordinaria',
        'WATER' => 'Consumo de agua',
        'RESERVATION' => 'Reserva de área común',
        _ => 'Otro cobro',
      };
}

/// Pago registrado: `PaymentView` de `GET /payments` (solo los de mis departamentos).
class Payment {
  const Payment({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.paymentDate,
    required this.status,
    this.paymentMethod = '',
    this.receiptNumber,
    this.currency = 'PEN',
  });

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        id: (json['id'] as num).toInt(),
        debtId: (json['feeId'] as num?)?.toInt() ?? 0,
        amount: _num(json['amount']),
        paymentDate: json['paymentDate'] as String? ?? '',
        status: json['status'] as String? ?? '',
        paymentMethod: json['method'] as String? ?? '',
        receiptNumber: json['receiptNumber'] as String?,
      );

  final int id;

  /// Cobro (`feeId`) al que se aplicó.
  final int debtId;
  final double amount;
  final String currency;
  final String paymentDate;

  /// REGISTERED o VOIDED.
  final String status;
  final String paymentMethod;
  final String? receiptNumber;

  bool get isRegistered => status.toUpperCase() == 'REGISTERED';
}

/// Aviso de pago del residente (`PaymentNotice`): la administración lo confirma o rechaza.
class PaymentNotice {
  const PaymentNotice({
    required this.id,
    required this.feeId,
    required this.amount,
    required this.status,
    this.method = '',
    this.operationNumber = '',
    this.paidDate = '',
    this.reviewNote,
  });

  factory PaymentNotice.fromJson(Map<String, dynamic> json) => PaymentNotice(
        id: (json['id'] as num).toInt(),
        feeId: (json['feeId'] as num).toInt(),
        amount: _num(json['amount']),
        status: json['status'] as String? ?? '',
        method: json['method'] as String? ?? '',
        operationNumber: json['operationNumber'] as String? ?? '',
        paidDate: json['paidDate'] as String? ?? '',
        reviewNote: json['reviewNote'] as String?,
      );

  final int id;
  final int feeId;
  final double amount;

  /// PENDING, CONFIRMED o REJECTED.
  final String status;
  final String method;
  final String operationNumber;
  final String paidDate;
  final String? reviewNote;

  bool get isPending => status.toUpperCase() == 'PENDING';
}

/// Métodos que acepta `POST /payments/notices`.
enum NoticeMethod {
  transfer('TRANSFER', 'Transferencia bancaria'),
  deposit('DEPOSIT', 'Depósito en cuenta'),
  yapePlin('YAPE_PLIN', 'Yape / Plin');

  const NoticeMethod(this.code, this.label);

  final String code;
  final String label;
}

/// Resumen de deuda del residente: `GET /payments/summary/me`.
class MyDebtSummary {
  const MyDebtSummary({
    this.totalPending = 0,
    this.totalOverdue = 0,
    this.totalPaid = 0,
    this.openFees = 0,
    this.nextDueDate,
  });

  factory MyDebtSummary.fromJson(Map<String, dynamic> json) => MyDebtSummary(
        totalPending: _num(json['totalPending']),
        totalOverdue: _num(json['totalOverdue']),
        totalPaid: _num(json['totalPaid']),
        openFees: (json['openFees'] as num?)?.toInt() ?? 0,
        nextDueDate: json['nextDueDate'] as String?,
      );

  /// Saldo pendiente total (incluye lo vencido).
  final double totalPending;
  final double totalOverdue;
  final double totalPaid;
  final int openFees;
  final String? nextDueDate;
}

String paymentMethodLabel(String method) => switch (method.toUpperCase()) {
      'YAPE_PLIN' => 'Yape / Plin',
      'TRANSFER' => 'Transferencia bancaria',
      'DEPOSIT' => 'Depósito',
      'CARD' => 'Tarjeta',
      'CASH' => 'Efectivo',
      '' => 'Método no indicado',
      _ => method,
    };
