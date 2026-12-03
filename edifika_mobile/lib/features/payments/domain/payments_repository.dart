import 'payment_models.dart';

abstract class PaymentsRepository {
  /// Cobros de un departamento del residente (`GET /payments/fees?unitId=`).
  Future<List<Debt>> getDebtsByUnit(int unitId);

  /// Pagos registrados en los departamentos del residente (`GET /payments`).
  Future<List<Payment>> getMyPayments();

  /// Avisos de pago enviados por el residente (`GET /payments/notices`).
  Future<List<PaymentNotice>> getMyNotices();

  /// Resumen de deuda del residente (`GET /payments/summary/me`).
  Future<MyDebtSummary> getMySummary();

  /// Deuda vigente de la unidad: si hay cuotas vencidas, no se puede reservar.
  Future<DebtStatus> getDebtStatus(int unitId);

  /// Motivo vigente de la deuda del departamento; `null` si no hay (204).
  Future<DebtReason?> getDebtReason(int unitId);

  /// Registra o actualiza el motivo (`PUT`); el backend lo guarda con `source = RESIDENT`.
  Future<DebtReason> saveDebtReason(int unitId, {required String category, String? comment});

  /// Cuenta de depósito referencial del edificio (enmascarada). `null` si no está configurada.
  Future<DepositAccount?> getDepositAccount(int buildingId);

  /// Tokeniza la tarjeta. Con `CULQI_PUBLIC_KEY` (dart-define) llama a Culqi (`/v2/tokens`):
  /// el número de tarjeta nunca va al backend de Edifika. Sin llave devuelve un token de la
  /// pasarela simulada (`sim_<número>`), útil con `PAYMENT_GATEWAY_PROVIDER=simulated`.
  Future<String> tokenizeCard({
    required String cardNumber,
    required String cvv,
    required String expMonth,
    required String expYear,
    required String email,
  });

  /// `POST /payments/online` con `Idempotency-Key`: el servidor cobra el saldo de la cuota.
  Future<OnlinePayment> payOnline({required int feeId, required String culqiToken, required String idempotencyKey});

  /// `POST /payments/notices`: el residente informa un pago hecho por transferencia,
  /// depósito o Yape/Plin. La administración lo confirma y entonces se registra el pago.
  Future<PaymentNotice> submitNotice({
    required int feeId,
    required double amount,
    required NoticeMethod method,
    required String operationNumber,
    required String paidDate,
    String? note,
  });
}
