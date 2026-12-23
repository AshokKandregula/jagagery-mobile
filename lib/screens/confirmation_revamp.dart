import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../adaptive.dart';
import '../api.dart';
import '../cart.dart';
import '../payments.dart';
import '../razorpay_window.dart';
import '../theme.dart';
import 'tracking.dart';

class ConfirmationScreen extends StatefulWidget {
  const ConfirmationScreen({
    super.key,
    required this.orderId,
    this.window = const RazorpayWindow(),
  });

  final int orderId;
  final CheckoutWindow window;

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  Order? _order;
  Certificate? _certificate;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      // What was loaded before may no longer be true: never show it again if
      // this load fails.
      _order = null;
    });
    try {
      final order = await Api.fetchOrder(widget.orderId);
      // However the payment became known, the bag this order was made from must
      // not be bought twice.
      if (order.isConfirmed && isBagOfOrder(cart.items, order)) cart.clear();
      Certificate? certificate;
      final lots = order.items.map((item) => item.lotCode).whereType<String>();
      if (lots.isNotEmpty) {
        try {
          certificate = await Api.fetchCertificate(lots.first);
        } catch (_) {
          certificate = null;
        }
      }
      if (mounted) {
        setState(() {
          _order = order;
          _certificate = certificate;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    if (usesCupertino(context)) {
      await showCupertinoDialog<void>(
        context: context,
        builder: (_) => CupertinoAlertDialog(
          title: const Text('Copied'),
          content: const Text('The lot number is ready to paste.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lot number copied')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    Widget body;
    if (_loading) {
      body = const Center(child: AdaptiveProgress());
    } else if (order == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Order not found.', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              AdaptivePrimaryButton(label: 'Retry', onPressed: _load),
              TextButton(
                onPressed: () => _close(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
    } else if (order.isAwaitingPayment) {
      body = _UnpaidOrder(
        order: order,
        window: widget.window,
        onChanged: _load,
      );
    } else if (order.isCancelled) {
      body = _OrderNotice(
        title: 'Order cancelled',
        code: order.code,
        text:
            'This order will not be packed. If money left your account for it, the mill will refund it.',
        action: AdaptivePrimaryButton(
          label: 'Close',
          onPressed: () => _close(context),
        ),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 34,
              backgroundColor: Color(0xFFE0F0E2),
              child: Icon(Icons.check, size: 38, color: Color(0xFF2F6B39)),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Order confirmed',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w700,
              color: kInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            order.code,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kAmber,
              letterSpacing: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'We’ll pack it at the mill and update the journey here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kInkSoft),
          ),
          const SizedBox(height: 20),
          _Card(
            title: 'Receipt',
            child: Column(
              children: [
                ...order.items.map(
                  (item) => _row(
                    '${item.productName} × ${item.quantity}',
                    '₹${item.lineTotal}',
                  ),
                ),
                const Divider(),
                _row('Subtotal', '₹${order.subtotal}'),
                _row('Discount', '−₹${order.discount}'),
                _row('Shipping', '₹${order.shipping}'),
                _row('GST', '₹${order.tax}'),
                _row('Total paid', '₹${order.total}', bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_certificate != null)
            _certificateCard(_certificate!)
          else
            const _Card(
              title: 'Certificate of origin',
              child: Text(
                'A certificate shows here only if this lot has a cleared lab report.',
                style: TextStyle(color: kInkSoft),
              ),
            ),
          const SizedBox(height: 16),
          AdaptivePrimaryButton(
            label: 'Track this order',
            icon: Icons.local_shipping_outlined,
            onPressed: () =>
                adaptivePush(context, TrackingScreen(orderId: order.id)),
          ),
        ],
      );
    }
    return AdaptivePage(
      title: order?.isConfirmed ?? false ? 'Thank you' : 'Your order',
      automaticallyImplyLeading: false,
      child: body,
    );
  }

  Widget _certificateCard(Certificate certificate) => _Card(
    title: 'Certificate of origin',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.verified_outlined, color: kJaggery),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Lot ${certificate.lot}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: kInk,
                ),
              ),
            ),
            if (usesCupertino(context))
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => _copy(certificate.lot),
                child: const Text('Copy'),
              )
            else
              IconButton(
                onPressed: () => _copy(certificate.lot),
                icon: const Icon(Icons.copy_outlined),
                tooltip: 'Copy lot number',
              ),
          ],
        ),
        // A blank value is left out, label and all.
        if (certificate.mill.isNotEmpty) _row('Mill', certificate.mill),
        if (certificate.farms.isNotEmpty) _row('Farms', certificate.farms),
        _row('Sulphur', certificate.sulphur),
        if (certificate.moisturePct.isNotEmpty)
          _row('Moisture', '${certificate.moisturePct}%'),
        _row('Lab', certificate.lab),
        if (certificate.fssaiLicence.isNotEmpty)
          _row('FSSAI', certificate.fssaiLicence),
      ],
    ),
  );

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      color: bold ? kInk : kInkSoft,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Flexible(
            child: Text(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

void _close(BuildContext context) =>
    Navigator.of(context).popUntil((route) => route.isFirst);

/// An order that is not confirmed: a heading, its code, what it means and,
/// if there is something to do, [action].
class _OrderNotice extends StatelessWidget {
  const _OrderNotice({
    required this.title,
    required this.code,
    required this.text,
    this.action,
  });

  final String title;
  final String code;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w700,
            color: kInk,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          code,
          textAlign: TextAlign.center,
          style: const TextStyle(color: kJaggery, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: kInkSoft),
        ),
        const SizedBox(height: 20),
        ?action,
      ],
    ),
  );
}

class _UnpaidOrder extends StatefulWidget {
  const _UnpaidOrder({
    required this.order,
    required this.window,
    required this.onChanged,
  });

  final Order order;
  final CheckoutWindow window;
  final Future<void> Function() onChanged;

  @override
  State<_UnpaidOrder> createState() => _UnpaidOrderState();
}

class _UnpaidOrderState extends State<_UnpaidOrder> {
  bool _busy = false;
  String? _error;

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await payForOrder(widget.order, widget.window);
      await widget.onChanged();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The order's time may have run out meanwhile: then the page must say so.
  Future<void> _refresh() async {
    try {
      final order = await Api.fetchOrder(widget.order.id);
      if (!order.isAwaitingPayment) await widget.onChanged();
    } on Exception {
      // The message already shown stands.
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return _OrderNotice(
      title: 'Payment not finished',
      code: widget.order.code,
      text: 'The mill starts packing once the payment arrives.',
      action: Column(
        children: [
          if (error != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: kJaggery,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          AdaptivePrimaryButton(
            label: _busy
                ? 'Waiting for the payment…'
                : 'Pay now · ₹${widget.order.total}',
            onPressed: _busy ? null : _pay,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => _close(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE3D8CA)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: kInk,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}
