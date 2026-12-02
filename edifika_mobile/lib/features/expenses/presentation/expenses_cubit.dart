import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/load_status.dart';
import '../../payments/domain/payment_models.dart';
import '../../payments/domain/payments_repository.dart';
import '../domain/expense.dart';
import '../domain/expenses_repository.dart';

/// Periodos que puede elegir el residente.
enum ExpensePeriod {
  month('Este mes', 1),
  quarter('3 meses', 3),
  year('12 meses', 12);

  const ExpensePeriod(this.label, this.months);

  final String label;
  final int months;
}

/// Total de una categoría en el periodo, con sus gastos (más reciente primero).
class CategoryTotal {
  const CategoryTotal(this.category, this.total, this.items);

  final ExpenseCategory category;
  final double total;
  final List<Expense> items;
}

class ExpensesState {
  const ExpensesState({
    this.status = LoadStatus.loading,
    this.error,
    this.expenses = const [],
    this.summary,
    this.period = ExpensePeriod.quarter,
    this.today,
  });

  final LoadStatus status;
  final String? error;

  /// Gastos de los últimos 12 meses (se filtran por periodo en el cliente).
  final List<Expense> expenses;

  /// Deuda del residente; `null` si no se pudo cargar (la pantalla sigue sirviendo).
  final MyDebtSummary? summary;
  final ExpensePeriod period;
  final DateTime? today;

  DateTime get _now => today ?? DateTime.now();

  /// Primer día del periodo elegido.
  DateTime get periodStart => DateTime(_now.year, _now.month - (period.months - 1), 1);

  List<Expense> get inPeriod => expenses.where((e) => !e.expenseDate.isBefore(periodStart)).toList();

  double get total => inPeriod.fold(0, (sum, e) => sum + e.amount);

  /// Categorías con gasto, de mayor a menor.
  List<CategoryTotal> get byCategory {
    final groups = <ExpenseCategory, List<Expense>>{};
    for (final e in inPeriod) {
      groups.putIfAbsent(e.category, () => []).add(e);
    }
    return [
      for (final entry in groups.entries)
        CategoryTotal(
          entry.key,
          entry.value.fold(0, (sum, e) => sum + e.amount),
          entry.value..sort((a, b) => b.expenseDate.compareTo(a.expenseDate)),
        ),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }

  /// Gasto total de cada uno de los últimos 6 meses (del más antiguo al actual).
  List<({DateTime month, double total})> get lastSixMonths => [
        for (var i = 5; i >= 0; i--)
          (
            month: DateTime(_now.year, _now.month - i, 1),
            total: expenses
                .where((e) => e.expenseDate.year == DateTime(_now.year, _now.month - i).year &&
                    e.expenseDate.month == DateTime(_now.year, _now.month - i).month)
                .fold(0.0, (sum, e) => sum + e.amount),
          ),
      ];

  ExpensesState copyWith({
    LoadStatus? status,
    String? error,
    List<Expense>? expenses,
    MyDebtSummary? summary,
    ExpensePeriod? period,
  }) =>
      ExpensesState(
        status: status ?? this.status,
        error: error,
        expenses: expenses ?? this.expenses,
        summary: summary ?? this.summary,
        period: period ?? this.period,
        today: today,
      );
}

/// "¿En qué se gasta?": resumen de solo lectura para el propietario.
/// A diferencia de la web del administrador, no hay registro ni edición de gastos:
/// solo cuánto se gastó, en qué categorías, y cuánto debe el residente.
class ExpensesCubit extends Cubit<ExpensesState> {
  ExpensesCubit({
    required ExpensesRepository expenses,
    required PaymentsRepository payments,
    DateTime Function()? now,
  })  : _expenses = expenses,
        _payments = payments,
        _now = now ?? DateTime.now,
        super(ExpensesState(today: now?.call()));

  final ExpensesRepository _expenses;
  final PaymentsRepository _payments;
  final DateTime Function() _now;

  Future<void> load(int buildingId) async {
    emit(state.copyWith(status: LoadStatus.loading));
    final now = _now();
    try {
      final list = await _expenses.getBuildingExpenses(
        buildingId: buildingId,
        from: DateTime(now.year, now.month - 11, 1),
        to: now,
      );
      MyDebtSummary? summary;
      try {
        summary = await _payments.getMySummary();
      } on ApiException {
        summary = null;
      }
      emit(state.copyWith(status: LoadStatus.ready, expenses: list, summary: summary));
    } on ApiException catch (error) {
      emit(state.copyWith(status: LoadStatus.failure, error: error.message));
    }
  }

  void selectPeriod(ExpensePeriod period) => emit(state.copyWith(period: period));
}
