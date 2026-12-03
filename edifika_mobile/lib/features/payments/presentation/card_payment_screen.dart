import 'dart:math';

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

class CardPaymentArgs {
  const CardPaymentArgs({required this.debt, required this.email, required this.buildingId, this.buildingName});

  final Debt debt;
  final String email;
  final int buildingId;
  final String? buildingName;
}

/// Pagar una cuota con tarjeta (Culqi).
///
/// 1. La tarjeta se tokeniza en el celular (Culqi `/v2/tokens` con la llave pública).
/// 2. Se envía solo el token a `POST /payments/online` con una `Idempotency-Key`.
///    El servidor cobra el saldo de la cuota; la app no envía el monto.
/// 3. Aprobado: se muestra la operación, el recibo y la cuenta a la que se depositó.
class CardPaymentScreen extends StatefulWidget {
  const CardPaymentScreen({super.key, required this.args});

  final CardPaymentArgs args;

  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  late final TextEditingController _email = TextEditingController(text: widget.args.email);

  bool _sending = false;
  String? _error;

  /// Resultado final (aprobado). Rechazado se muestra como error y se puede reintentar.
  OnlinePayment? _approved;

  /// El pago quedó "en verificación": no se debe reintentar.
  bool _inVerification = false;

  /// Una key por intento. Se conserva si el intento falló por red (reintentar es seguro:
  /// el servidor devuelve el mismo resultado) y se renueva tras una respuesta definitiva.
  String _idempotencyKey = _uuidV4();

  Debt get _debt => widget.args.debt;

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _email.dispose();
    super.dispose();
  }

  static String _uuidV4() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  String get _digits => _number.text.replaceAll(' ', '');

  static bool _luhn(String digits) {
    var sum = 0;
    var alt = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var n = digits.codeUnitAt(i) - 48;
      if (alt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  String? _validateNumber(String? _) {
    final d = _digits;
    if (d.length < 13 || d.length > 19 || !_luhn(d)) return 'Revisa el número de la tarjeta.';
    return null;
  }

  String? _validateExpiry(String? value) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch((value ?? '').trim());
    if (m == null) return 'Usa el formato MM/AA.';
    final month = int.parse(m.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    if (month < 1 || month > 12) return 'Mes no válido.';
    final now = DateTime.now();
    if (year < now.year || (year == now.year && month < now.month)) return 'La tarjeta está vencida.';
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final repo = context.read<PaymentsRepository>();
    try {
      final parts = _expiry.text.trim().split('/');
      final token = await repo.tokenizeCard(
        cardNumber: _digits,
        cvv: _cvv.text.trim(),
        expMonth: parts[0],
        expYear: '20${parts[1]}',
        email: _email.text.trim(),
      );
      final result = await repo.payOnline(feeId: _debt.id, culqiToken: token, idempotencyKey: _idempotencyKey);
      if (!mounted) return;
      if (result.isApproved) {
        setState(() => _approved = result);
      } else if (result.isRejected) {
        setState(() {
          _error = result.declineMessage ?? 'La tarjeta fue rechazada. Prueba con otra tarjeta.';
          _idempotencyKey = _uuidV4(); // nuevo intento con otra tarjeta
        });
      } else {
        setState(() => _inVerification = true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.statusCode == 502) {
          _inVerification = true; // la pasarela no respondió: la administración lo verifica
        } else {
          _error = error.statusCode == 404
              ? 'El pago con tarjeta aún no está disponible en este servidor.'
              : error.message;
          // Sin respuesta del servidor (red / timeout) se conserva la key: reintentar es seguro.
          if (error.statusCode != null) _idempotencyKey = _uuidV4();
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _approved != null
        ? 'Pago confirmado'
        : _inVerification
            ? 'Pago en verificación'
            : 'Pagar con tarjeta';
    return ScreenScaffold(
      title: title,
      location: _debt.description.isEmpty ? _debt.typeLabel : _debt.description,
      body: _approved != null
          ? _buildApproved(context, _approved!)
          : _inVerification
              ? _buildVerification(context)
              : _buildForm(context),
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
                Text('Monto a pagar', style: textTheme.labelMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(Formatters.money(_debt.amount, _debt.currency), style: textTheme.displaySmall),
                const SizedBox(height: AppSpacing.sm),
                Text('Vence el ${Formatters.date(_debt.dueDate)}', style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          DepositAccountNote(buildingId: widget.args.buildingId, buildingName: widget.args.buildingName),
          const SizedBox(height: AppSpacing.xl),
          LabeledField(
            label: 'Número de tarjeta',
            child: TextFormField(
              controller: _number,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.creditCardNumber],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(19), _CardNumberFormatter()],
              decoration: const InputDecoration(prefixIcon: Icon(Icons.credit_card)),
              validator: _validateNumber,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Vencimiento',
                  child: TextFormField(
                    controller: _expiry,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4), _ExpiryFormatter()],
                    decoration: const InputDecoration(hintText: 'MM/AA'),
                    validator: _validateExpiry,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: LabeledField(
                  label: 'CVV',
                  child: TextFormField(
                    controller: _cvv,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                    validator: (v) => (v ?? '').length < 3 ? 'CVV no válido.' : null,
                  ),
                ),
              ),
            ],
          ),
          LabeledField(
            label: 'Correo para el comprobante',
            child: TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Correo no válido.',
            ),
          ),
          if (_error != null) ...[
            InfoBanner(title: 'No se pudo completar el pago', message: _error, icon: Icons.error_outline),
            const SizedBox(height: AppSpacing.md),
          ],
          FilledButton.icon(
            onPressed: _sending ? null : _submit,
            icon: _sending
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.lock_outline),
            label: Text(_sending ? 'Procesando…' : 'Pagar ${Formatters.money(_debt.amount, _debt.currency)}'),
          ),
        ],
      ),
    );
  }

  Widget _buildApproved(BuildContext context, OnlinePayment p) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        const Center(
          child: CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.successContainer,
            child: Icon(Icons.check_circle_outline, color: AppColors.success, size: 40),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          liveRegion: true,
          child: Text('¡Pago realizado!', textAlign: TextAlign.center, style: textTheme.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(Formatters.money(p.amount), textAlign: TextAlign.center, style: textTheme.displaySmall),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            children: [
              _row(context, 'Cuota', _debt.description.isEmpty ? _debt.typeLabel : _debt.description),
              if (p.cardLastFour != null) _row(context, 'Tarjeta', '${p.cardBrand ?? 'Tarjeta'} ****${p.cardLastFour}'),
              if (p.providerTransactionId != null) _row(context, 'Operación Culqi', p.providerTransactionId!),
              if (p.receiptNumber != null) _row(context, 'Recibo', p.receiptNumber!),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        DepositAccountNote(
          buildingId: widget.args.buildingId,
          buildingName: widget.args.buildingName,
          snapshot: p.depositAccount,
          prefix: 'Depositado en:',
        ),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(onPressed: () => context.pop(true), child: const Text('Volver a mis deudas')),
      ],
    );
  }

  Widget _buildVerification(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        const Center(
          child: CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.primaryContainer,
            child: Icon(Icons.hourglass_top, color: AppColors.primary, size: 36),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Estamos verificando tu pago', textAlign: TextAlign.center, style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'La pasarela no confirmó el resultado a tiempo. No vuelvas a pagar: la administración '
          'lo revisará y verás el pago en tu historial cuando se confirme.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        DepositAccountNote(buildingId: widget.args.buildingId, buildingName: widget.args.buildingName),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(onPressed: () => context.pop(true), child: const Text('Volver a mis deudas')),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          const SizedBox(width: AppSpacing.md),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: textTheme.labelMedium)),
        ],
      ),
    );
  }
}

/// "4111111111111111" -> "4111 1111 1111 1111"
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text;
    final buf = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(d[i]);
    }
    final text = buf.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// "0930" -> "09/30"
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text;
    final text = d.length <= 2 ? d : '${d.substring(0, 2)}/${d.substring(2)}';
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
