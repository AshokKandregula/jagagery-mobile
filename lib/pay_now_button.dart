import 'package:flutter/widgets.dart';

import 'adaptive.dart';
import 'api.dart';
import 'payments.dart';
import 'screens/confirmation.dart';

/// Pays an order that is still unpaid, then opens its page.
class PayNowButton extends StatefulWidget {
  const PayNowButton({
    super.key,
    required this.orderId,
    required this.amount,
    required this.window,
    required this.onEnded,
  });

  final int orderId;
  final String amount;
  final CheckoutWindow window;

  /// Reads the order again: it may be paid, held by a bank, or too late by now.
  /// The message says why a payment failed; it is null after a paid order.
  final Future<void> Function(String? message) onEnded;

  @override
  State<PayNowButton> createState() => _PayNowButtonState();
}

class _PayNowButtonState extends State<PayNowButton> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      final order = await Api.fetchOrder(widget.orderId);
      await payForOrder(order, widget.window);
      if (!mounted) return;
      await adaptivePush(
        context,
        ConfirmationScreen(orderId: widget.orderId, window: widget.window),
      );
      if (mounted) await widget.onEnded(null);
    } on ApiException catch (error) {
      if (mounted) await widget.onEnded(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AdaptivePrimaryButton(
    label: _busy ? 'Waiting for the payment…' : 'Pay now · ₹${widget.amount}',
    onPressed: _busy ? null : _pay,
  );
}
