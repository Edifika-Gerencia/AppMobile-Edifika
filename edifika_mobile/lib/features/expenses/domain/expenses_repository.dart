import 'expense.dart';

abstract class ExpensesRepository {
  /// Gastos del edificio entre [from] y [to] (inclusive), del más reciente al más antiguo.
  /// Solo lectura; el backend lo permite al propietario de un departamento del edificio.
  Future<List<Expense>> getBuildingExpenses({required int buildingId, required DateTime from, required DateTime to});
}
