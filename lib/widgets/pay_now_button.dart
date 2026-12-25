import 'package:flutter/widgets.dart';

import '../adaptive.dart';
import '../api.dart';
import '../payments.dart';

/// Pays an order that is still unpaid.
class PayNowButton extends StatefulWidget {
  const PayNowButton({
    super.key,
    required this.orderId,
    required this.amount,
    required this.window,
    this.isLocked = false,
    required this.onStart,
    required this.onPaid,
    required this.onFailed,
  });

  final int orderId;
  final String amount;
  final CheckoutWindow window;

  /// Another change of this order is under way.
  final bool isLocked;

  /// Takes away the message of an earlier try.
  final VoidCallback onStart;
  final Future<void> Function() onPaid;

  /// Shows the message and reads the order again: it may be paid, held by a
  /// bank, or too late by now.
  final Future<void> Function(String message) onFailed;

  @override
  State<PayNowButton> createState() => _PayNowButtonState();
}

class _PayNowButtonState extends State<PayNowButton> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    widget.onStart();
    try {
      await payForOrder(await Api.fetchOrder(widget.orderId), widget.window);
    } catch (error) {
      final message = error is ApiException
          ? error.message
          : 'The payment could not start.';
      if (mounted) await widget.onFailed(message);
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (mounted) await widget.onPaid();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AdaptivePrimaryButton(
    label: _busy ? 'Waiting for the payment…' : 'Pay now · ₹${widget.amount}',
    onPressed: _busy || widget.isLocked ? null : _pay,
  );
}
