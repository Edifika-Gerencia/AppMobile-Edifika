import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback_views.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../domain/payment_models.dart';
import '../domain/payments_repository.dart';
import 'deposit_account_note.dart';

class PayDebtArgs {
  const PayDebtArgs({required this.debt, this.buildingName});

  final Debt debt;
  final String? buildingName;
}

/// Informar un pago (solo OWNER, desde "Mis deudas").
///
/// El residente paga por transferencia, depósito o Yape/Plin y envía el número de
/// operación con `POST /payments/notices`. La administración lo confirma desde la web
/// y recién entonces se registra el pago y se emite el recibo.
class PayDebtScreen extends StatefulWidget {
  const PayDebtScreen({super.key, required this.args});

  final PayDebtArgs args;

  @override
  State<PayDebtScreen> createState() => _PayDebtScreenState();
}

class _PayDebtScreenState extends State<PayDebtScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount =
      TextEditingController(text: widget.args.debt.amount.toStringAsFixed(2));
  final _operation = TextEditingController();
  final _note = TextEditingController();

  NoticeMethod _method = NoticeMethod.transfer;
  DateTime _paidDate = DateTime.now();
  bool _sending = false;
  String? _error;
  PaymentNotice? _sent;

  Debt get _debt => widget.args.debt;

  @override
  void dispose() {
    _amount.dispose();
    _operation.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = double.tryParse((value ?? '').replaceAll(',', '.'));
    if (amount == null || amount <= 0) return 'Ingresa un monto mayor que 0.';
    if (amount > _debt.amount + 0.001) return 'No puede superar el saldo de ${Formatters.money(_debt.amount)}.';
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final notice = await context.read<PaymentsRepository>().submitNotice(
            feeId: _debt.id,
            amount: double.parse(_amount.text.replaceAll(',', '.')),
            method: _method,
            operationNumber: _operation.text.trim(),
            paidDate: Formatters.apiDate(_paidDate),
            note: _note.text.trim(),
          );
      if (mounted) setState(() => _sent = notice);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: _sent == null ? 'Informar mi pago' : 'Pago informado',
      location: _debt.description.isEmpty ? _debt.typeLabel : _debt.description,
      body: _sent == null ? _buildForm(context) : _buildSent(context, _sent!),
    );
  }

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            tone: AppCardTone.highlighted,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_debt.description.isEmpty ? _debt.typeLabel : _debt.description, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.xs),
                Text('Saldo pendiente', style: textTheme.labelMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(Formatters.money(_debt.amount), style: textTheme.displaySmall),
                const SizedBox(height: AppSpacing.sm),
                Text('Vence el ${Formatters.date(_debt.dueDate)}', style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          DepositAccountNote(buildingId: _debt.buildingId, buildingName: widget.args.buildingName),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Paga a la cuenta de tu edificio y registra aquí los datos de la operación. '
            'La administración lo revisará y te llegará el recibo.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xl),
          LabeledField(
            label: 'Medio de pago',
            child: DropdownButtonFormField<NoticeMethod>(
              initialValue: _method,
              isExpanded: true,
              items: [for (final m in NoticeMethod.values) DropdownMenuItem(value: m, child: Text(m.label))],
              onChanged: (m) => setState(() => _method = m ?? _method),
            ),
          ),
          LabeledField(
            label: 'Monto pagado (S/)',
            child: TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              validator: _validateAmount,
            ),
          ),
          LabeledField(
            label: 'Número de operación',
            child: TextFormField(
              controller: _operation,
              maxLength: 80,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'Ej. 00123456', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Ingresa el número de operación.' : null,
            ),
          ),
          LabeledField(
            label: 'Fecha del pago',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.button),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _paidDate,
                  firstDate: now.subtract(const Duration(days: 365)),
                  lastDate: now,
                );
                if (picked != null) setState(() => _paidDate = picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(suffixIcon: Icon(Icons.calendar_today_outlined)),
                child: Text(Formatters.dateWithWeekday(_paidDate), style: textTheme.bodyLarge),
              ),
            ),
          ),
          LabeledField(
            label: 'Comentario (opcional)',
            child: TextFormField(
              controller: _note,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Ej. Pago desde la cuenta de mi esposa'),
            ),
          ),
          if (_error != null) ...[
            InfoBanner(title: 'No se pudo enviar', message: _error, icon: Icons.error_outline),
            const SizedBox(height: AppSpacing.md),
          ],
          FilledButton.icon(
            onPressed: _sending ? null : _submit,
            icon: _sending
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_outlined),
            label: Text(_sending ? 'Enviando…' : 'Enviar aviso de pago'),
          ),
        ],
      ),
    );
  }

  Widget _buildSent(BuildContext context, PaymentNotice notice) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        const Center(
          child: CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.successContainer,
            child: Icon(Icons.mark_email_read_outlined, color: AppColors.success, size: 36),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          liveRegion: true,
          child: Text('¡Aviso enviado!', textAlign: TextAlign.center, style: textTheme.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Informaste ${Formatters.money(notice.amount)} con la operación ${notice.operationNumber}. '
          'Cuando la administración lo confirme, verás el pago y su recibo en tu historial.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        DepositAccountNote(buildingId: _debt.buildingId, buildingName: widget.args.buildingName, prefix: 'Depositado en:'),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(onPressed: () => context.pop(true), child: const Text('Volver a mis deudas')),
      ],
    );
  }
}
