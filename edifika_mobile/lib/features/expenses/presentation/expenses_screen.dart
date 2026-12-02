import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/load_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback_views.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../auth/presentation/residence_gate.dart';
import '../../payments/domain/payment_models.dart';
import '../../residential/domain/residence.dart';
import 'expenses_cubit.dart';

/// Pestaña "Gastos" del propietario: en qué se usa el dinero del edificio y cuánto
/// debe el residente. Solo lectura (la administración registra los gastos en la web).
class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResidenceGate(
      builder: (context, user, residence) => BlocProvider(
        create: (context) =>
            ExpensesCubit(expenses: context.read(), payments: context.read())..load(residence.building.id),
        child: _ExpensesView(residence: residence),
      ),
    );
  }
}

class _ExpensesView extends StatelessWidget {
  const _ExpensesView({required this.residence});

  final Residence residence;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExpensesCubit>();
    Future<void> reload() => cubit.load(residence.building.id);
    return ScreenScaffold(
      title: '¿En qué se gasta?',
      location: residence.location,
      showBack: false,
      onRefresh: reload,
      body: BlocBuilder<ExpensesCubit, ExpensesState>(
        builder: (context, state) => switch (state.status) {
          LoadStatus.loading => const LoadingView(message: 'Cargando los gastos del edificio…'),
          LoadStatus.failure => ErrorView(message: state.error ?? '', onRetry: reload),
          LoadStatus.ready => _Content(state: state, residence: residence),
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state, required this.residence});

  final ExpensesState state;
  final Residence residence;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categories = state.byCategory;
    final participation = residence.unit?.participationPercentage ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.summary != null) _MyFeeCard(summary: state.summary!),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Así se usa el dinero de mantenimiento de ${residence.building.name}.',
          style: textTheme.bodyLarge?.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        SegmentedButton<ExpensePeriod>(
          segments: [
            for (final p in ExpensePeriod.values) ButtonSegment(value: p, label: Text(p.label)),
          ],
          selected: {state.period},
          showSelectedIcon: false,
          onSelectionChanged: (s) => context.read<ExpensesCubit>().selectPeriod(s.first),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gastó el edificio · ${_periodText(state)}', style: textTheme.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(Formatters.money(state.total), style: textTheme.displaySmall),
              if (participation > 0 && state.total > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Tu departamento aporta el ${_pct(participation)} del edificio: '
                  'unos ${Formatters.money(state.total * participation / 100)} de este gasto.',
                  style: textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SectionHeader('¿En qué se gastó?'),
        if (categories.isEmpty)
          const EmptyView(message: 'No hay gastos registrados en este periodo.', icon: Icons.savings_outlined)
        else
          for (final c in categories) ...[
            _CategoryCard(item: c, share: state.total == 0 ? 0 : c.total / state.total),
            const SizedBox(height: AppSpacing.md),
          ],
        const SectionHeader('Últimos 6 meses'),
        _MonthlyBars(months: state.lastSixMonths),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Información registrada por la administración de tu edificio.',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
      ],
    );
  }

  static String _periodText(ExpensesState state) => switch (state.period) {
        ExpensePeriod.month => _capitalize(DateFormat('MMMM yyyy', 'es').format(state.periodStart)),
        _ => 'desde ${DateFormat('MMM yyyy', 'es').format(state.periodStart)}',
      };
}

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String _pct(double value) => '${value.toStringAsFixed(value < 10 ? 1 : 0)} %';

/// Lo que debe el residente (de `/payments/summary/me`).
class _MyFeeCard extends StatelessWidget {
  const _MyFeeCard({required this.summary});

  final MyDebtSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upToDate = summary.totalPending <= 0;
    return AppCard(
      tone: AppCardTone.highlighted,
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: () => context.go('/account'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tu cuota', style: textTheme.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            upToDate ? 'Estás al día' : Formatters.money(summary.totalPending),
            style: upToDate ? textTheme.headlineMedium : textTheme.displaySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!upToDate)
            Text(
              [
                '${summary.openFees} ${summary.openFees == 1 ? 'cobro pendiente' : 'cobros pendientes'}',
                if (summary.totalOverdue > 0) '${Formatters.money(summary.totalOverdue)} vencido',
                if (summary.nextDueDate != null) 'vence el ${Formatters.date(summary.nextDueDate!)}',
              ].join(' · '),
              style: textTheme.bodySmall?.copyWith(color: summary.totalOverdue > 0 ? AppColors.error : null),
            )
          else
            Text('Pagaste ${Formatters.money(summary.totalPaid)} en total.', style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          Text('Ver mis deudas →', style: textTheme.labelMedium?.copyWith(color: AppColors.primary)),
        ],
      ),
    );
  }
}

/// Barra horizontal fina de un solo tono, con extremo redondeado.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.primaryContainer),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction.clamp(0, 1).toDouble(),
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatefulWidget {
  const _CategoryCard({required this.item, required this.share});

  final CategoryTotal item;
  final double share;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  static const _preview = 5;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final items = item.items.take(_preview).toList();
    return Semantics(
      button: true,
      expanded: _open,
      child: AppCard(
        onTap: () => setState(() => _open = !_open),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(item.category.icon, color: AppColors.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.category.label, style: textTheme.titleMedium),
                      Text(item.category.hint, style: textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(Formatters.money(item.total), style: textTheme.labelMedium),
                    Text(_pct(widget.share * 100), style: textTheme.bodySmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _Bar(fraction: widget.share),
            if (_open) ...[
              const Divider(height: AppSpacing.xxl),
              for (final e in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.description, style: textTheme.bodyMedium),
                            Text(
                              DateFormat('dd/MM/yyyy').format(e.expenseDate) +
                                  (e.supplier.isEmpty ? '' : ' · ${e.supplier}'),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(Formatters.money(e.amount), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              if (item.items.length > _preview)
                Text('y ${item.items.length - _preview} gastos más', style: textTheme.bodySmall),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  '${item.items.length} ${item.items.length == 1 ? 'gasto' : 'gastos'} · toca para ver el detalle',
                  style: textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gasto mensual del edificio: una fila por mes, barra relativa al mes más alto.
class _MonthlyBars extends StatelessWidget {
  const _MonthlyBars({required this.months});

  final List<({DateTime month, double total})> months;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final max = months.fold<double>(0, (m, e) => e.total > m ? e.total : m);
    return AppCard(
      child: Column(
        children: [
          for (final (i, m) in months.indexed)
            Padding(
              padding: EdgeInsets.only(bottom: i == months.length - 1 ? 0 : AppSpacing.md),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      _capitalize(DateFormat('MMM yy', 'es').format(m.month)),
                      style: i == months.length - 1 ? textTheme.labelMedium : textTheme.bodySmall,
                    ),
                  ),
                  Expanded(child: _Bar(fraction: max == 0 ? 0 : m.total / max)),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    width: 96,
                    child: Text(
                      Formatters.money(m.total),
                      textAlign: TextAlign.end,
                      style: i == months.length - 1 ? textTheme.labelMedium : textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
