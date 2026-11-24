import 'package:flutter/material.dart';

import '../cart.dart';
import '../theme.dart';
import 'checkout.dart';

export 'bag_revamp.dart';

/// The bag: adjust quantities, remove lines, see the money, then checkout.
class LegacyBagScreen extends StatelessWidget {
  const LegacyBagScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(
        title: const Text('Your bag'),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          final items = cart.items;
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'Your bag is empty.',
                style: TextStyle(color: kInkSoft),
              ),
            );
          }
          final sub = cart.subtotalValue;
          final ship = shippingFor(sub);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: items.map((i) {
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        title: Text(i.name),
                        subtitle: Text(
                          '${i.packSizeGrams}g · ${i.formDisplay}  ·  ₹${double.parse(i.price).toStringAsFixed(0)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              tooltip: 'Decrease ${i.name}',
                              onPressed: () =>
                                  cart.setQuantity(i.variantId, i.quantity - 1),
                            ),
                            Text(
                              '${i.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'Increase ${i.name}',
                              onPressed: () =>
                                  cart.setQuantity(i.variantId, i.quantity + 1),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              _Summary(subtotal: sub, shipping: ship),
            ],
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.subtotal, required this.shipping});
  final double subtotal;
  final double shipping;

  @override
  Widget build(BuildContext context) {
    final total = subtotal + shipping;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(color: Colors.white),
      child: Column(
        children: [
          _row('Subtotal', '₹${subtotal.toStringAsFixed(0)}'),
          _row(
            'Shipping',
            shipping == 0 ? 'Free' : '₹${shipping.toStringAsFixed(0)}',
          ),
          const Divider(),
          _row('Total', '₹${total.toStringAsFixed(0)}', bold: true),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kJaggery),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const CheckoutScreen())),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('Checkout'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontSize: bold ? 17 : 14,
      color: bold ? kInk : kInkSoft,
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
