import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../domain/expense.dart';
import '../domain/expenses_repository.dart';

class ExpensesRepositoryImpl implements ExpensesRepository {
  ExpensesRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<Expense>> getBuildingExpenses({required int buildingId, required DateTime from, required DateTime to}) =>
      guardApiCall(() async {
        final response = await _dio.get<Object>(
          ApiEndpoints.expenses,
          queryParameters: {'buildingId': buildingId, 'from': Formatters.apiDate(from), 'to': Formatters.apiDate(to)},
        );
        return parseList(response.data, Expense.fromJson);
      });
}
