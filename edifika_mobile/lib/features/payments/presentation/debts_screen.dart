import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/load_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback_views.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/presentation/residence_gate.dart';
import '../../residential/domain/residence.dart';
import '../domain/payment_models.dart';
import 'account_cubits.dart';
import 'pay_debt_screen.dart';

/// Mockup 03 · Mis deudas (pestaña Cuenta).
class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ResidenceGate(
      builder: (context, user, residence) => BlocProvider(
        create: (context) => DebtsCubit(context.read())..load(residence.unit?.id),
        child: _DebtsView(residence: residence, canPay: user.isOwner),
      ),
    );
  }
}

class _DebtsView extends StatelessWidget {
  const _DebtsView({required this.residence, required this.canPay});

  final Residence residence;

  /// Solo el propietario paga (el inquilino no tiene pestaña Cuenta).
  final bool canPay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cubit = context.read<DebtsCubit>();
    final unitLabel = residence.unit == null ? '' : ' · Departamento ${residence.unit!.unitNumber}';

    return ScreenScaffold(
      title: 'Mis deudas',
      location: residence.location,
      onRefresh: () => cubit.load(residence.unit?.id),
      body: BlocBuilder<DebtsCubit, DebtsState>(
        builder: (context, state) {
          return switch (state.status) {
            LoadStatus.loading => const LoadingView(),
            LoadStatus.failure => ErrorView(message: state.error ?? '', onRetry: () => cubit.load(residence.unit?.id)),
            LoadStatus.ready => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    tone: AppCardTone.highlighted,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total por pagar$unitLabel', style: textTheme.labelMedium),
                        const SizedBox(height: AppSpacing.sm),
                        Text(Formatters.money(state.total, state.currency), style: textTheme.displaySmall),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          state.debts.isEmpty
                              ? 'Estás al día. Solo se muestran las deudas de tu departamento.'
                              : '${state.debts.length} ${state.debts.length == 1 ? 'concepto' : 'conceptos'} sin pagar. '
                                  'Solo se muestran las deudas de tu departamento.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SectionHeader('Detalle de mi deuda'),
                  if (state.debts.isEmpty)
                    const EmptyView(message: 'No tienes deudas pendientes.', icon: Icons.verified_outlined)
                  else
                    for (final debt in state.debts) ...[
                      _DebtCard(
                        debt: debt,
                        notice: state.pendingNotices[debt.id],
                        onPay: canPay && !state.pendingNotices.containsKey(debt.id)
                            ? () async {
                                final paid = await context.push<bool>('/account/pay', extra: PayDebtArgs(debt: debt));
                                if (paid == true) await cubit.load(residence.unit?.id);
                              }
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/account/payments'),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Ver mi historial de pagos'),
                  ),
                ],
              ),
          };
        },
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard({required this.debt, this.notice, this.onPay});

  final Debt debt;

  /// Aviso de pago enviado y aún no revisado por la administración.
  final PaymentNotice? notice;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final overdue = debt.isOverdue(DateTime.now());
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  Formatters.money(debt.amount, debt.currency),
                  style: textTheme.headlineSmall,
                ),
              ),
              StatusChip(
                notice != null ? 'En revisión' : overdue ? 'Vencida' : debt.isPartial ? 'Pago parcial' : 'Pendiente',
                tone: notice != null
                    ? StatusTone.pending
                    : overdue
                        ? StatusTone.danger
                        : StatusTone.pending,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(debt.description.isEmpty ? debt.typeLabel : debt.description, style: textTheme.bodyLarge),
          if (debt.isPartial) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pagaste ${Formatters.money(debt.paidAmount)} de ${Formatters.money(debt.total)}.',
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: Text('Vencimiento', style: textTheme.bodyMedium)),
              Text(Formatters.date(debt.dueDate), style: textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            notice != null
                ? 'Informaste un pago de ${Formatters.money(notice!.amount)} (operación ${notice!.operationNumber}). '
                    'La administración lo está revisando.'
                : overdue
                    ? 'La fecha de vencimiento ya pasó.'
                    : 'Aún dentro del plazo de pago.',
            style: textTheme.bodySmall?.copyWith(color: notice == null && overdue ? AppColors.error : null),
          ),
          if (onPay != null) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onPay,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Informar mi pago'),
            ),
          ],
        ],
      ),
    );
  }
}
