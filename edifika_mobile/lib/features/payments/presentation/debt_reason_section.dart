import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../domain/payment_models.dart';
import '../domain/payments_repository.dart';

/// "Registrar motivo" / "Actualizar motivo" de la deuda de un departamento.
///
/// Muestra el motivo vigente (si hay), y un formulario (categoría + comentario) que guarda con
/// `PUT /payments/debt-reasons/units/{unitId}` (el backend lo registra como `RESIDENT`).
/// Se usa en Mis deudas y en el detalle de un aviso de deuda.
class DebtReasonSection extends StatefulWidget {
  const DebtReasonSection({super.key, required this.unitId});

  final int unitId;

  @override
  State<DebtReasonSection> createState() => _DebtReasonSectionState();
}

class _DebtReasonSectionState extends State<DebtReasonSection> {
  DebtReason? _reason;
  bool _loaded = false;
  bool _formOpen = false;
  bool _saving = false;
  String? _formError;
  String? _category;
  final _comment = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(DebtReasonSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unitId != widget.unitId) _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    DebtReason? reason;
    try {
      reason = await context.read<PaymentsRepository>().getDebtReason(widget.unitId);
    } catch (_) {
      reason = null; // no se pudo leer: igual se puede registrar (el PUT informa el error)
    }
    if (!mounted) return;
    setState(() {
      _reason = reason;
      _loaded = true;
    });
  }

  void _openForm() {
    setState(() {
      _formOpen = true;
      _formError = null;
      _category = _reason?.category;
      _comment.text = _reason?.comment ?? '';
    });
  }

  Future<void> _save() async {
    final category = _category;
    final comment = _comment.text.trim();
    if (category == null) return setState(() => _formError = 'Elige una categoría.');
    if (category == 'OTRO' && comment.isEmpty) return setState(() => _formError = 'Si eliges «Otro», explica el motivo.');
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final saved = await context.read<PaymentsRepository>().saveDebtReason(widget.unitId, category: category, comment: comment);
      if (!mounted) return;
      setState(() {
        _reason = saved;
        _saving = false;
        _formOpen = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Motivo registrado. La administración lo verá en tu cuenta.')));
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _formError = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final reason = _reason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reason != null && !_formOpen)
          AppCard(
            tone: AppCardTone.highlighted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Motivo registrado', style: textTheme.labelMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(reason.label, style: textTheme.titleMedium),
                if ((reason.comment ?? '').isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(reason.comment!, style: textTheme.bodyMedium),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Registrado por ${reason.byResident ? 'ti' : 'la administración'}'
                  '${reason.updatedAt == null ? '' : ' · ${Formatters.dateTime(reason.updatedAt)}'}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        if (_formOpen)
          _ReasonForm(
            category: _category,
            comment: _comment,
            saving: _saving,
            error: _formError,
            onCategory: (c) => setState(() => _category = c),
            onCancel: () => setState(() => _formOpen = false),
            onSave: _save,
          )
        else ...[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _openForm,
            icon: Icon(reason == null ? Icons.edit_note : Icons.edit_outlined),
            label: Text(reason == null ? 'Registrar motivo' : 'Actualizar motivo'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '¿No puedes pagar por ahora? Cuéntale el motivo a la administración. Solo la administración lo ve.',
            style: textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _ReasonForm extends StatelessWidget {
  const _ReasonForm({
    required this.category,
    required this.comment,
    required this.saving,
    required this.error,
    required this.onCategory,
    required this.onCancel,
    required this.onSave,
  });

  final String? category;
  final TextEditingController comment;
  final bool saving;
  final String? error;
  final ValueChanged<String?> onCategory;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Motivo de la deuda', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const ValueKey('reason-category'),
            initialValue: category,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: [
              for (final e in DebtReason.categories.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: saving ? null : onCategory,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('reason-comment'),
            controller: comment,
            enabled: !saving,
            maxLength: 500,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(labelText: category == 'OTRO' ? 'Comentario' : 'Comentario (opcional)'),
          ),
          if (error != null) ...[
            Text(error!, style: textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: saving ? null : onCancel, child: const Text('Cancelar'))),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(onPressed: saving ? null : onSave, child: Text(saving ? 'Guardando…' : 'Guardar')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
