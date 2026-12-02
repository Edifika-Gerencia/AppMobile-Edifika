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
