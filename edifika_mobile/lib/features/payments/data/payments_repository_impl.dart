import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../domain/payment_models.dart';
import '../domain/payments_repository.dart';

class PaymentsRepositoryImpl implements PaymentsRepository {
  PaymentsRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<Debt>> getDebtsByUnit(int unitId) => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.fees, queryParameters: {'unitId': unitId});
        return parseList(response.data, Debt.fromJson);
      });

  @override
  Future<List<Payment>> getMyPayments() => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.payments);
        return parseList(response.data, Payment.fromJson);
      });

  @override
  Future<List<PaymentNotice>> getMyNotices() => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.paymentNotices);
        return parseList(response.data, PaymentNotice.fromJson);
      });

  @override
  Future<MyDebtSummary> getMySummary() => guardApiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.mySummary);
        return MyDebtSummary.fromJson(response.data ?? const {});
      });

  @override
  Future<PaymentNotice> submitNotice({
    required int feeId,
    required double amount,
    required NoticeMethod method,
    required String operationNumber,
    required String paidDate,
    String? note,
  }) =>
      guardApiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.paymentNotices,
          data: {
            'feeId': feeId,
            'amount': amount,
            'method': method.code,
            'operationNumber': operationNumber,
            'paidDate': paidDate,
            if (note != null && note.isNotEmpty) 'note': note,
          },
        );
        return PaymentNotice.fromJson(response.data!);
      });
}
