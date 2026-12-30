import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/errors.dart';
import '../../../core/formatters.dart';
import '../data/payment_service.dart';

enum PaymentOutcome { confirmed, pending, declined, cancelled, unavailable }

/// Creates (or reuses) the order for [entryId], opens checkout, and waits for
/// the webhook to confirm the entry. Shows the result as a snackbar.
Future<PaymentOutcome> payForEntry(BuildContext context, String entryId) async {
  final payments = context.read<PaymentService>();
  final messenger = ScaffoldMessenger.of(context);
  void say(String m) => messenger.showSnackBar(SnackBar(content: Text(m)));

  final PaymentOrder order;
  try {
    order = await payments.createOrder(entryId);
  } catch (e) {
    say(friendlyError(e));
    return PaymentOutcome.cancelled;
  }
  if (!context.mounted) return PaymentOutcome.cancelled;

  if (!order.isMock) {
    // Live Razorpay Checkout (UPI Intent on mobile, QR on web) plugs in here
    // once test keys are configured; see docs/PROJECT_STATUS.md.
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Online payment not enabled yet'),
        content: const Text('This build is not connected to the payment provider. Your spot stays held until the hold ends.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
    return PaymentOutcome.unavailable;
  }

  final outcome = await showModalBottomSheet<PaymentOutcome>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    showDragHandle: true,
    builder: (_) => RepositoryProvider.value(value: payments, child: MockCheckoutSheet(order: order, entryId: entryId)),
  );
  switch (outcome ?? PaymentOutcome.cancelled) {
    case PaymentOutcome.confirmed:
      say("Payment received. You're in!");
    case PaymentOutcome.pending:
      say('Payment received. Confirmation is taking longer than usual; check My entries shortly.');
    case PaymentOutcome.declined:
      say('Payment declined. Your spot is still held; you can try again from My entries.');
    case PaymentOutcome.cancelled:
    case PaymentOutcome.unavailable:
      break;
  }
  return outcome ?? PaymentOutcome.cancelled;
}

/// Development stand-in for Razorpay Checkout. Uses the real order and the
/// real signed-webhook path on the server; only the customer's tap is simulated.
class MockCheckoutSheet extends StatefulWidget {
  const MockCheckoutSheet({super.key, required this.order, required this.entryId});
  final PaymentOrder order;
  final String entryId;

  @override
  State<MockCheckoutSheet> createState() => _MockCheckoutSheetState();
}

class _MockCheckoutSheetState extends State<MockCheckoutSheet> {
  String _method = 'upi_app';
  String? _busy;
  String? _error;

  Future<void> _complete({required bool success}) async {
    final payments = context.read<PaymentService>();
    setState(() { _busy = success ? 'Confirming payment…' : 'Declining…'; _error = null; });
    try {
      await payments.completeMockPayment(widget.order.orderId, success: success);
      if (!success) {
        if (mounted) Navigator.pop(context, PaymentOutcome.declined);
        return;
      }
      final ok = await payments.awaitConfirmation(widget.entryId);
      if (mounted) Navigator.pop(context, ok ? PaymentOutcome.confirmed : PaymentOutcome.pending);
    } catch (e) {
      if (mounted) setState(() { _busy = null; _error = friendlyError(e); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = widget.order;
    final busy = _busy != null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Test checkout', style: theme.textTheme.titleLarge),
              Chip(
                label: const Text('No real money moves'),
                visualDensity: VisualDensity.compact,
                backgroundColor: theme.colorScheme.tertiaryContainer,
              ),
            ]),
            const SizedBox(height: 4),
            Text(o.description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Text(formatFee(o.amountPaise),
                key: const Key('checkout-amount'),
                style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
            if (o.payBy != null)
              Text('Your spot is held until ${DateFormat('h:mm a').format(o.payBy!)}', style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Text('Pay with', style: theme.textTheme.labelLarge),
            RadioListTile<String>(
              value: 'upi_app', groupValue: _method, onChanged: busy ? null : (v) => setState(() => _method = v!),
              title: const Text('UPI app on this phone'), contentPadding: EdgeInsets.zero,
            ),
            RadioListTile<String>(
              value: 'upi_qr', groupValue: _method, onChanged: busy ? null : (v) => setState(() => _method = v!),
              title: const Text('Scan a UPI QR code'), contentPadding: EdgeInsets.zero,
            ),
            if (_error != null) Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('checkout-pay'),
              onPressed: busy ? null : () => _complete(success: true),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: busy
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 12),
                      Text(_busy!),
                    ])
                  : Text('Pay ${formatFee(o.amountPaise)}'),
            ),
            TextButton(
              key: const Key('checkout-decline'),
              onPressed: busy ? null : () => _complete(success: false),
              child: const Text('Simulate a declined payment'),
            ),
          ],
        ),
      ),
    );
  }
}
