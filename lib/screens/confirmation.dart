import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import 'tracking.dart';

export 'confirmation_revamp.dart';

/// Order placed — the receipt. Shows the code + totals and a link to tracking.
class LegacyConfirmationScreen extends StatefulWidget {
  const LegacyConfirmationScreen({super.key, required this.orderId});
  final int orderId;

  @override
  State<LegacyConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<LegacyConfirmationScreen> {
  Order? _order;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Api.fetchOrder(widget.orderId)
        .then((o) {
          setState(() {
            _order = o;
            _loading = false;
          });
        })
        .catchError((Object e) {
          setState(() {
            _error = e.toString();
            _loading = false;
          });
        });
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: _loading
          ? const Center(child: Text('Loading…'))
          : o == null
          ? Center(child: Text(_error ?? 'Not found.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'THANK YOU',
                  style: TextStyle(
                    color: kAmber,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Order ${o.code} placed',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'A confirmation is on its way. We ship within 24 hours.',
                  style: TextStyle(color: kInkSoft),
                ),
                const SizedBox(height: 18),
                ...o.items.map(
                  (it) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${it.productName} × ${it.quantity}'),
                        Text('₹${it.lineTotal}'),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                _row('Subtotal', '₹${o.subtotal}'),
                _row('Discount', '−₹${o.discount}'),
                _row('Shipping', '₹${o.shipping}'),
                _row('Total paid', '₹${o.total}', bold: true),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kJaggery),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TrackingScreen(orderId: o.id),
                    ),
                  ),
                  child: const Text('Track this order'),
                ),
              ],
            ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: bold ? kInk : kInkSoft,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
