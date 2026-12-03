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
    this.buildingId = 0,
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
        buildingId: (json['buildingId'] as num?)?.toInt() ?? 0,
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
  final int buildingId;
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
    this.operationId,
    this.cardLastFour,
    this.cardBrand,
    this.depositBankName,
    this.depositAccountHolder,
    this.depositAccountMasked,
  });

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        id: (json['id'] as num).toInt(),
        debtId: (json['feeId'] as num?)?.toInt() ?? 0,
        amount: _num(json['amount']),
        paymentDate: json['paymentDate'] as String? ?? '',
        status: json['status'] as String? ?? '',
        paymentMethod: json['method'] as String? ?? '',
        receiptNumber: json['receiptNumber'] as String?,
        operationId: json['reference'] as String?,
        cardLastFour: json['cardLastFour'] as String?,
        cardBrand: json['cardBrand'] as String?,
        depositBankName: json['depositBankName'] as String?,
        depositAccountHolder: json['depositAccountHolder'] as String?,
        depositAccountMasked: json['depositAccountMasked'] as String?,
      );

  final int id;

  /// N.º de operación (en pagos con tarjeta, el id del cargo en Culqi).
  final String? operationId;

  /// Solo pagos con tarjeta (Culqi).
  final String? cardLastFour;
  final String? cardBrand;

  /// Cuenta referencial del edificio donde "se depositó" (solo pagos en línea).
  final String? depositBankName;
  final String? depositAccountHolder;
  final String? depositAccountMasked;

  bool get isCard => paymentMethod.toUpperCase() == 'CULQI';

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

/// Cuenta bancaria REFERENCIAL (demo) del edificio: `GET /payments/deposit-accounts/buildings/{id}`.
class DepositAccount {
  const DepositAccount({required this.bankName, required this.accountHolder, required this.accountNumberMasked});

  factory DepositAccount.fromJson(Map<String, dynamic> json) => DepositAccount(
        bankName: json['bankName'] as String? ?? '',
        accountHolder: json['accountHolder'] as String? ?? '',
        accountNumberMasked: json['accountNumberMasked'] as String? ?? '',
      );

  final String bankName;
  final String accountHolder;

  /// ****1234
  final String accountNumberMasked;

  String get summary => '$bankName · $accountNumberMasked · $accountHolder';

  /// Cuenta de ejemplo (inventada) para cuando el edificio aún no tiene una configurada o el
  /// servidor no la devuelve: así la app siempre indica a qué cuenta se deposita.
  factory DepositAccount.demo(int buildingId, {String? buildingName}) {
    final id = buildingId < 0 ? 0 : buildingId;
    final name = (buildingName ?? '').trim();
    return DepositAccount(
      bankName: 'Banco Demo',
      accountHolder: name.isNotEmpty
          ? 'Junta de Propietarios $name'
          : id > 0
              ? 'Junta de Propietarios Edificio $id'
              : 'Junta de Propietarios',
      accountNumberMasked: '****${(4000 + id % 1000).toString()}',
    );
  }
}

/// Resultado de `POST /payments/online` (pago con tarjeta vía Culqi).
class OnlinePayment {
  const OnlinePayment({
    required this.id,
    required this.status,
    required this.amount,
    this.declineMessage,
    this.receiptNumber,
    this.providerTransactionId,
    this.cardLastFour,
    this.cardBrand,
    this.depositAccount,
    this.paymentDate,
    this.replayed = false,
  });

  factory OnlinePayment.fromJson(Map<String, dynamic> json) {
    final deposit = json['depositAccount'];
    return OnlinePayment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? '',
      amount: _num(json['amount']),
      declineMessage: json['declineMessage'] as String?,
      receiptNumber: json['receiptNumber'] as String?,
      providerTransactionId: json['providerTransactionId'] as String?,
      cardLastFour: json['cardLastFour'] as String?,
      cardBrand: json['cardBrand'] as String?,
      depositAccount: deposit is Map<String, dynamic> ? DepositAccount.fromJson(deposit) : null,
      paymentDate: json['paymentDate'] as String?,
      replayed: json['replayed'] as bool? ?? false,
    );
  }

  final int id;

  /// APPROVED, REJECTED, PENDING_VERIFICATION o PROCESSING.
  final String status;
  final double amount;
  final String? declineMessage;
  final String? receiptNumber;
  final String? providerTransactionId;
  final String? cardLastFour;
  final String? cardBrand;
  final DepositAccount? depositAccount;
  final String? paymentDate;
  final bool replayed;

  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';
}

String paymentMethodLabel(String method) => switch (method.toUpperCase()) {
      'CULQI' => 'Tarjeta (Culqi)',
      'YAPE_PLIN' => 'Yape / Plin',
      'TRANSFER' => 'Transferencia bancaria',
      'DEPOSIT' => 'Depósito',
      'CARD' => 'Tarjeta',
      'CASH' => 'Efectivo',
      '' => 'Método no indicado',
      _ => method,
    };

/// `GET /payments/debt-status/units/{unitId}`: cuotas vencidas con saldo (incluye cobros de reservas).
class DebtStatus {
  const DebtStatus({required this.hasDebt, required this.overdueAmount, required this.overdueFeesCount});

  factory DebtStatus.fromJson(Map<String, dynamic> json) => DebtStatus(
        hasDebt: json['hasDebt'] as bool? ?? false,
        overdueAmount: _num(json['overdueAmount']),
        overdueFeesCount: (json['overdueFeesCount'] as num?)?.toInt() ?? 0,
      );

  final bool hasDebt;
  final double overdueAmount;
  final int overdueFeesCount;
}

/// Motivo vigente de la deuda de un departamento (`/payments/debt-reasons/units/{unitId}`).
class DebtReason {
  const DebtReason({required this.category, this.comment, required this.source, this.updatedAt});

  factory DebtReason.fromJson(Map<String, dynamic> json) => DebtReason(
        category: json['category'] as String? ?? 'OTRO',
        comment: json['comment'] as String?,
        source: json['source'] as String? ?? 'RESIDENT',
        updatedAt: json['updatedAt'] as String?,
      );

  final String category;
  final String? comment;

  /// ADMIN | RESIDENT: quién lo registró.
  final String source;
  final String? updatedAt;

  bool get byResident => source == 'RESIDENT';

  /// Categorías del backend con su texto para el residente.
  static const categories = {
    'FALTA_DE_LIQUIDEZ': 'Falta de liquidez',
    'DESACUERDO_CON_EL_COBRO': 'Desacuerdo con el cobro',
    'OLVIDO': 'Olvido',
    'VIAJE_O_AUSENCIA': 'Viaje o ausencia',
    'PROBLEMA_CON_EL_PAGO': 'Problema con el pago',
    'OTRO': 'Otro',
  };

  String get label => categories[category] ?? category;
}
