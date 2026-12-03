import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_top_banner.dart';

/// Banner "No se pudo reservar por deuda vigente". Al tocarlo lleva a "Mis deudas" (donde se paga).
void showDebtPendingBanner(BuildContext context, double overdueAmount) {
  final router = GoRouter.of(context);
  AppTopBanner.show(
    context,
    title: 'No se pudo reservar por deuda vigente',
    message: 'Tienes cuotas vencidas por ${Formatters.money(overdueAmount)}. Regulariza tu pago para reservar.',
    onTap: () => router.go('/account'),
  );
}
