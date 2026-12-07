import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../cart.dart';
import '../offers.dart';
import '../theme.dart';
import 'checkout.dart';

class BagScreen extends StatelessWidget {
  const BagScreen({super.key, this.embedded = false, this.offersLoader});
  final bool embedded;

  /// Where the offers panel gets its data; tests pass a fake. Defaults to the API.
  final Future<List<Offer>> Function()? offersLoader;

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        final items = cart.items;
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_bag_outlined, size: 52, color: kInkSoft),
                  SizedBox(height: 12),
                  Text(
                    'Your bag is empty.',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: kInk,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Published products remain browseable while stock is prepared.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kInkSoft),
                  ),
                ],
              ),
            ),
          );
        }
        final sub = cart.subtotalValue;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE4B2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Free delivery over ₹799 · packed at the mill',
                      style: TextStyle(
                        color: kJaggery,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OffersPanel(loader: offersLoader),
                  ...items.map((item) => _BagLine(item: item)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_user_outlined, color: kJaggery),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Lot-linked packs · lab evidence shown when available · secure checkout',
                            style: TextStyle(color: kInkSoft, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _BagSummary(
              subtotal: sub,
              shipping: shippingFor(sub),
              estimatedTax: estimatedTax(items),
            ),
          ],
        );
      },
    );
    return embedded ? content : AdaptivePage(title: 'Your bag', child: content);
  }
}

class _BagLine extends StatelessWidget {
  const _BagLine({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    void decrease() => cart.setQuantity(item.variantId, item.quantity - 1);
    void increase() => cart.setQuantity(item.variantId, item.quantity + 1);
    Widget quantityButton(IconData icon, VoidCallback action, String tooltip) {
      if (usesCupertino(context)) {
        return CupertinoButton(
          padding: const EdgeInsets.all(8),
          minimumSize: const Size(34, 34),
          onPressed: action,
          child: Icon(icon, size: 18, color: kJaggery),
        );
      }
      return IconButton(
        onPressed: action,
        icon: Icon(icon),
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE4A447), kJaggery],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.packSizeGrams}g · ${item.formDisplay} · ₹${double.parse(item.price).toStringAsFixed(0)}',
                  style: const TextStyle(color: kInkSoft, fontSize: 12),
                ),
                if (item.lotCode != null)
                  Text(
                    'Lot ${item.lotCode}',
                    style: const TextStyle(
                      color: kAmber,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              quantityButton(Icons.remove, decrease, 'Decrease ${item.name}'),
              Text(
                '${item.quantity}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              quantityButton(Icons.add, increase, 'Increase ${item.name}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BagSummary extends StatelessWidget {
  const _BagSummary({
    required this.subtotal,
    required this.shipping,
    required this.estimatedTax,
  });
  final double subtotal;
  final double shipping;
  final double estimatedTax;

  @override
  Widget build(BuildContext context) {
    final total = subtotal + shipping + estimatedTax;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _moneyRow('Subtotal', '₹${subtotal.toStringAsFixed(0)}'),
            _moneyRow(
              'Shipping',
              shipping == 0 ? 'Free' : '₹${shipping.toStringAsFixed(0)}',
            ),
            _moneyRow('GST (estimated)', '₹${estimatedTax.toStringAsFixed(0)}'),
            const Divider(),
            _moneyRow('Total', '₹${total.toStringAsFixed(0)}', bold: true),
            const SizedBox(height: 10),
            AdaptivePrimaryButton(
              label: 'Checkout · ₹${total.toStringAsFixed(0)}',
              onPressed: () => adaptivePush(context, const CheckoutScreen()),
              icon: Icons.lock_outline,
            ),
          ],
        ),
      ),
    );
  }

  Widget _moneyRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      color: bold ? kInk : kInkSoft,
      fontSize: bold ? 17 : 14,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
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
