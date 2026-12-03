import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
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
  Future<DebtStatus> getDebtStatus(int unitId) => guardApiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.debtStatus(unitId));
        return DebtStatus.fromJson(response.data ?? const {});
      });

  @override
  Future<DebtReason?> getDebtReason(int unitId) => guardApiCall(() async {
        final response = await _dio.get<Object>(ApiEndpoints.debtReason(unitId));
        final data = response.data;
        return response.statusCode == 204 || data is! Map<String, dynamic> ? null : DebtReason.fromJson(data);
      });

  @override
  Future<DebtReason> saveDebtReason(int unitId, {required String category, String? comment}) => guardApiCall(() async {
        final response = await _dio.put<Map<String, dynamic>>(
          ApiEndpoints.debtReason(unitId),
          data: {'category': category, 'comment': (comment ?? '').trim().isEmpty ? null : comment!.trim()},
        );
        return DebtReason.fromJson(response.data ?? const {});
      });

  @override
  Future<DepositAccount?> getDepositAccount(int buildingId) async {
    try {
      return await guardApiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.depositAccount(buildingId));
        return DepositAccount.fromJson(response.data ?? const {});
      });
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null; // el edificio aún no tiene cuenta configurada
      rethrow;
    }
  }

  @override
  Future<String> tokenizeCard({
    required String cardNumber,
    required String cvv,
    required String expMonth,
    required String expYear,
    required String email,
  }) async {
    final key = AppConfig.culqiPublicKey;
    if (key.isEmpty) return 'sim_$cardNumber'; // pasarela simulada del backend
    // Dio aparte: a Culqi va la llave pública, nunca el JWT de Edifika.
    final culqi = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Authorization': 'Bearer $key'},
    ));
    try {
      final response = await culqi.post<Map<String, dynamic>>(AppConfig.culqiTokensUrl, data: {
        'card_number': cardNumber,
        'cvv': cvv,
        'expiration_month': expMonth,
        'expiration_year': expYear,
        'email': email,
      });
      final id = response.data?['id'] as String?;
      if (id == null || id.isEmpty) {
        throw const ApiException(ApiErrorKind.unknown, 'No pudimos validar la tarjeta. Intenta de nuevo.');
      }
      return id;
    } on DioException catch (error) {
      if (error.response == null) throw ApiException.fromDio(error); // sin red / timeout
      final data = error.response?.data;
      final message = data is Map
          ? (data['user_message'] ?? data['merchant_message']) as String?
          : null;
      throw ApiException(
        ApiErrorKind.badRequest,
        message ?? 'No pudimos validar la tarjeta. Revisa los datos e intenta de nuevo.',
        statusCode: error.response?.statusCode,
      );
    }
  }

  @override
  Future<OnlinePayment> payOnline({required int feeId, required String culqiToken, required String idempotencyKey}) =>
      guardApiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.onlinePayments,
          data: {'debtId': feeId, 'paymentMethod': 'CULQI', 'culqiToken': culqiToken},
          options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        );
        return OnlinePayment.fromJson(response.data ?? const {});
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
