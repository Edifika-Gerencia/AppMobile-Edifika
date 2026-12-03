import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback_views.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/presentation/residence_gate.dart';
import '../../payments/presentation/debt_reason_section.dart';
import '../domain/app_notification.dart';
import '../domain/notifications_repository.dart';

/// Detalle de un aviso (`/home/notifications/:id`). Al abrirlo se marca como leído.
///
/// Solo en avisos de deuda (`type = DEBT_REMINDER`, o los antiguos por título) aparece
/// "Registrar motivo" / "Actualizar motivo" ([DebtReasonSection]).
class NotificationDetailScreen extends StatelessWidget {
  const NotificationDetailScreen({super.key, required this.notificationId});

  final int notificationId;

  @override
  Widget build(BuildContext context) {
    return ResidenceGate(
      builder: (context, user, residence) => _Detail(
        key: ValueKey(notificationId),
        notificationId: notificationId,
        fallbackUnitId: residence.unit?.id,
        location: residence.location,
      ),
    );
  }
}

class _Detail extends StatefulWidget {
  const _Detail({super.key, required this.notificationId, required this.fallbackUnitId, required this.location});

  final int notificationId;
  final int? fallbackUnitId;
  final String location;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  AppNotification? _notification;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final notifications = context.read<NotificationsRepository>();
    setState(() => _error = null);
    try {
      var n = await notifications.getById(widget.notificationId);
      if (!n.read) {
        try {
          n = await notifications.markMineAsRead(n.id);
        } on ApiException {
          // Si no se pudo marcar, igual se muestra el aviso.
        }
      }
      if (mounted) setState(() => _notification = n);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _notification;
    return ScreenScaffold(
      title: 'Aviso',
      location: widget.location,
      showBack: true,
      onRefresh: _load,
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : n == null
              ? const LoadingView()
              : _content(context, n),
    );
  }

  Widget _content(BuildContext context, AppNotification n) {
    final textTheme = Theme.of(context).textTheme;
    final unitId = n.unitId ?? widget.fallbackUnitId;
    final debt = n.isDebtNotice && unitId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(debt ? Icons.account_balance_wallet_outlined : Icons.notifications_none, color: AppColors.primary),
                  const Spacer(),
                  StatusChip(n.read ? 'Leída' : 'No leída', tone: n.read ? StatusTone.neutral : StatusTone.pending),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(n.title, style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(Formatters.instant(n.createdAt, fallback: ''), style: textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
              Text(n.content, style: textTheme.bodyLarge?.copyWith(fontSize: 15)),
            ],
          ),
        ),
        if (debt) ...[
          const SizedBox(height: AppSpacing.lg),
          DebtReasonSection(unitId: unitId),
        ],
      ],
    );
  }
}
