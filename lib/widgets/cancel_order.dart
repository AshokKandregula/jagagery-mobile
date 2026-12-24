import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../order_facts.dart';
import '../theme.dart';
import 'adaptive_link.dart';

/// Shown where a refund would stand when no online money was paid.
const nothingToRefund =
    'Nothing was paid online, so there is nothing to refund.';

/// Cancels the whole order: what goes back and a reason first, then the button
/// that does it.
class CancelOrder extends StatefulWidget {
  const CancelOrder({
    super.key,
    required this.orderId,
    required this.cancellation,
    required this.isLocked,
    required this.onStart,
    required this.onDone,
  });

  final int orderId;
  final OrderCancellation cancellation;

  /// Another change of this order is under way.
  final bool isLocked;

  /// Takes away the message of an earlier try.
  final VoidCallback onStart;

  /// Reads the order again; the message says why it failed, null that it worked.
  final Future<void> Function(String? failure) onDone;

  @override
  State<CancelOrder> createState() => _CancelOrderState();
}

class _CancelOrderState extends State<CancelOrder> {
  bool _isOpen = false;
  bool _busy = false;
  String? _reason;

  Future<void> _cancel(String reason) async {
    setState(() => _busy = true);
    widget.onStart();
    String? failure;
    try {
      await Api.cancelOrder(widget.orderId, reason);
    } catch (error) {
      failure = error is ApiException
          ? error.message
          : 'Could not cancel this order.';
    }
    if (mounted) await widget.onDone(failure);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    const ink = TextStyle(color: kInk);
    if (!_isOpen) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'You can cancel until the mill packs your order.',
            style: ink,
          ),
          AdaptiveLink(
            'Cancel order',
            onPressed: widget.isLocked
                ? null
                : () => setState(() => _isOpen = true),
          ),
        ],
      );
    }
    final refund = widget.cancellation.refundAmount;
    final reason = _reason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isAboveZero(refund)
              ? '₹$refund goes back to the way you paid.'
              : 'There is nothing to refund.',
          style: ink,
        ),
        const SizedBox(height: 12),
        const Text(
          'Why do you want to cancel?',
          style: TextStyle(color: kInk, fontWeight: FontWeight.w700),
        ),
        for (final (:code, :label) in widget.cancellation.reasons)
          _Reason(
            label: label,
            isChosen: code == reason,
            onTap: _busy ? null : () => setState(() => _reason = code),
          ),
        const SizedBox(height: 8),
        AdaptivePrimaryButton(
          label: _busy ? 'Cancelling…' : 'Yes, cancel the order',
          onPressed: _busy || widget.isLocked || reason == null
              ? null
              : () => _cancel(reason),
        ),
        AdaptiveLink(
          'Keep the order',
          onPressed: _busy ? null : () => setState(() => _isOpen = false),
        ),
      ],
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason({
    required this.label,
    required this.isChosen,
    required this.onTap,
  });

  final String label;
  final bool isChosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isChosen,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(
                isChosen
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isChosen ? kJaggery : kInkSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: const TextStyle(color: kInk)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
