import 'package:flutter/widgets.dart';

import '../api.dart';
import '../theme.dart';
import 'adaptive_link.dart';

/// Changes an unpaid online order to cash on delivery.
class PayInCash extends StatefulWidget {
  const PayInCash({
    super.key,
    required this.orderId,
    required this.amount,
    required this.isLocked,
    required this.onStart,
    required this.onDone,
  });

  final int orderId;

  /// The server's price in cash, its fee included.
  final String amount;

  /// Another change of this order is under way.
  final bool isLocked;

  /// Takes away the message of an earlier try.
  final VoidCallback onStart;

  /// Reads the order again; the message says why it failed, null that it worked.
  final Future<void> Function(String? failure) onDone;

  @override
  State<PayInCash> createState() => _PayInCashState();
}

class _PayInCashState extends State<PayInCash> {
  bool _busy = false;

  Future<void> _change() async {
    setState(() => _busy = true);
    widget.onStart();
    String? failure;
    try {
      await Api.switchToCash(widget.orderId);
    } catch (error) {
      failure = error is ApiException
          ? error.message
          : 'Could not change how this order is paid.';
    }
    if (mounted) await widget.onDone(failure);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 8),
      AdaptiveLink(
        _busy
            ? 'Changing…'
            : 'Pay cash on delivery instead · ₹${widget.amount}',
        onPressed: _busy || widget.isLocked ? null : _change,
      ),
      const Text(
        'Includes the cash on delivery fee.',
        style: TextStyle(color: kInkSoft, fontSize: 13),
      ),
    ],
  );
}
