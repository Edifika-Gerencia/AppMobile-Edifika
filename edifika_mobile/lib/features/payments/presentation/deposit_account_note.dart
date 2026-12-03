import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../domain/payment_models.dart';
import '../domain/payments_repository.dart';

/// "Tus pagos se depositan en: `banco` · `cuenta enmascarada` · `titular`" + "Cuenta del edificio `nombre`".
///
/// Si se pasa [snapshot] se muestra ese dato (p. ej. el guardado en un pago); si no, se consulta la cuenta
/// actual del edificio [buildingId].
class DepositAccountNote extends StatefulWidget {
  const DepositAccountNote({
    super.key,
    this.buildingId,
    this.buildingName,
    this.snapshot,
    this.prefix = 'Tus pagos se depositan en:',
  });

  final int? buildingId;
  final String? buildingName;
  final DepositAccount? snapshot;
  final String prefix;

  @override
  State<DepositAccountNote> createState() => _DepositAccountNoteState();
}

class _DepositAccountNoteState extends State<DepositAccountNote> {
  Future<DepositAccount?>? _future;

  @override
  void initState() {
    super.initState();
    final id = widget.buildingId;
    if (widget.snapshot == null && id != null && id > 0) {
      try {
        _future = context.read<PaymentsRepository>().getDepositAccount(id).catchError((Object _) => null);
      } catch (_) {
        _future = null;
      }
    }
  }

  /// La cuenta se menciona SIEMPRE: si el edificio no tiene una configurada (o el servidor no
  /// responde) se muestra la cuenta de ejemplo del edificio.
  DepositAccount get _fallback => DepositAccount.demo(widget.buildingId ?? 0, buildingName: widget.buildingName);

  @override
  Widget build(BuildContext context) {
    if (widget.snapshot != null) return _content(context, widget.snapshot!);
    if (_future == null) return _content(context, _fallback);
    return FutureBuilder<DepositAccount?>(
      future: _future,
      builder: (context, snap) => _content(context, snap.data ?? _fallback),
    );
  }

  String get _ownerLine {
    final name = (widget.buildingName ?? '').trim();
    return name.isEmpty ? 'Cuenta del edificio' : 'Cuenta del edificio $name';
  }

  Widget _content(BuildContext context, DepositAccount account) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '${widget.prefix} ${account.summary}. $_ownerLine.',
      child: ExcludeSemantics(
        child: AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.account_balance_outlined, color: AppColors.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.prefix, style: textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(account.summary, style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(_ownerLine,
                        style: textTheme.labelSmall?.copyWith(color: AppColors.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
