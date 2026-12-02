import 'package:flutter/material.dart';

/// Gasto del edificio (`Expense` de `GET /payments/expenses?buildingId=`).
class Expense {
  const Expense({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.expenseDate,
    this.supplier = '',
  });

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: (json['id'] as num).toInt(),
        category: ExpenseCategory.fromCode(json['category'] as String? ?? ''),
        description: json['description'] as String? ?? '',
        supplier: json['supplier'] as String? ?? '',
        amount: json['amount'] is num ? (json['amount'] as num).toDouble() : double.tryParse('${json['amount']}') ?? 0,
        expenseDate: DateTime.tryParse(json['expenseDate'] as String? ?? '') ?? DateTime(1970),
      );

  final int id;
  final ExpenseCategory category;
  final String description;
  final String supplier;
  final double amount;
  final DateTime expenseDate;
}

/// Categorías del servicio Payment, con nombres que entiende un vecino.
enum ExpenseCategory {
  cleaning('CLEANING', 'Limpieza', 'Personal y útiles de limpieza', Icons.cleaning_services_outlined),
  maintenance('MAINTENANCE', 'Mantenimiento', 'Ascensores, bombas, jardines y áreas comunes', Icons.handyman_outlined),
  utilities('UTILITIES', 'Servicios', 'Luz, agua y gas de las áreas comunes', Icons.bolt_outlined),
  salaries('SALARIES', 'Personal', 'Conserjería y personal del edificio', Icons.badge_outlined),
  security('SECURITY', 'Seguridad', 'Vigilancia y sistemas de seguridad', Icons.shield_outlined),
  repairs('REPAIRS', 'Reparaciones', 'Arreglos puntuales', Icons.build_outlined),
  insurance('INSURANCE', 'Seguros', 'Pólizas del edificio', Icons.verified_user_outlined),
  administrative('ADMINISTRATIVE', 'Administración', 'Gestión, banco y trámites', Icons.description_outlined),
  other('OTHER', 'Otros', 'Gastos varios', Icons.more_horiz);

  const ExpenseCategory(this.code, this.label, this.hint, this.icon);

  final String code;
  final String label;
  final String hint;
  final IconData icon;

  static ExpenseCategory fromCode(String code) =>
      values.where((c) => c.code == code.toUpperCase()).firstOrNull ?? ExpenseCategory.other;
}
