import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../cart.dart';
import '../label_facts.dart';
import '../theme.dart';
import 'bag.dart';

/// The line under the "Your pack" price: listed prices exclude GST, so say what
/// is added at checkout. [gstRate] is the API's decimal string ("5.00"); the
/// rate is printed without trailing zeros.
String gstCaption(String gstRate) {
  final rate = gstRateValue(gstRate);
  if (rate == 0) return 'No GST';
  final text = rate
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return '+ $text% GST at checkout';
}

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
    this.productLoader,
    this.sellerLoader,
  });

  final int productId;
  final Product? initialProduct;
  final Future<Product> Function(int id)? productLoader;
  final Future<Seller> Function()? sellerLoader;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _product;
  int? _selectedId;
  String? _error;
  bool _loading = true;
  bool _added = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialProduct != null) {
      _receive(widget.initialProduct!);
    } else {
      _load();
    }
  }

  void _receive(Product product) {
    _product = product;
    _selectedId = product.preferredVariant?.id;
    _loading = false;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final product = await (widget.productLoader ?? Api.fetchProduct)(
        widget.productId,
      );
      if (mounted) {
        setState(() => _receive(product));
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

  void _add() {
    final product = _product;
    if (product == null || _selectedId == null) return;
    final variant = product.variants.firstWhere(
      (item) => item.id == _selectedId,
    );
    if (!variant.isActive || !variant.isAvailable) return;
    cart.addVariant(product, variant);
    setState(() => _added = true);
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final variant = product == null || _selectedId == null
        ? null
        : product.variants.firstWhere((item) => item.id == _selectedId);
    final lot = variant?.currentLot;
    final canBuy = variant?.isActive == true && variant?.isAvailable == true;
    Widget body;
    if (_loading) {
      body = const Center(child: AdaptiveProgress());
    } else if (product == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Product not found.', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              AdaptivePrimaryButton(label: 'Retry', onPressed: _load),
            ],
          ),
        ),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Container(
            height: 245,
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF3C878), Color(0xFF8D4919)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Stack(
              children: [
                const Center(
                  child: Icon(
                    Icons.spa_outlined,
                    size: 88,
                    color: Color(0xB3FFFFFF),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      lot == null ? 'Not currently stocked' : 'Lot ${lot.code}',
                      style: const TextStyle(
                        color: kJaggery,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 28,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: kInk,
                        ),
                      ),
                    ),
                    const Icon(Icons.favorite_border, color: kJaggery),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  product.subtitle,
                  style: const TextStyle(color: kInkSoft, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Text(
                  '★ ${product.rating} · ${product.reviewCount} verified reviews',
                  style: const TextStyle(
                    color: kAmber,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  product.description,
                  style: const TextStyle(color: kInkSoft, height: 1.45),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Choose a pack',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 10),
                _variantPicker(context, product),
                const SizedBox(height: 20),
                const Text(
                  'Good for',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      (product.useCases.isEmpty
                              ? ['Chai', 'Cooking', 'Daily use']
                              : product.useCases)
                          .map(
                            (use) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE4B2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                use,
                                style: const TextStyle(
                                  color: kJaggery,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 22),
                _ProofCard(variant: variant),
                if (variant != null) ...[
                  const SizedBox(height: 14),
                  LabelFactsCard(
                    product: product,
                    variant: variant,
                    sellerLoader: widget.sellerLoader,
                  ),
                ],
                if (!canBuy) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE7E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'This pack is currently out of stock.',
                      style: TextStyle(
                        color: Color(0xFF8B2F24),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (_added) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F2E8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Added to your bag',
                            style: TextStyle(
                              color: Color(0xFF24552B),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (usesCupertino(context))
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () =>
                                adaptivePush(context, const BagScreen()),
                            child: const Text('View bag'),
                          )
                        else
                          TextButton(
                            onPressed: () =>
                                adaptivePush(context, const BagScreen()),
                            child: const Text('View bag'),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }
    final bottom = product == null || variant == null
        ? null
        : Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Color(0x18000000), blurRadius: 12)],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your pack',
                          style: TextStyle(fontSize: 11, color: kInkSoft),
                        ),
                        Text(
                          '₹${double.parse(variant.price).toStringAsFixed(0)} · ${variant.packSizeGrams}g',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: kJaggery,
                          ),
                        ),
                        Text(
                          gstCaption(product.gstRate),
                          style: const TextStyle(fontSize: 11, color: kInkSoft),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 174,
                    child: AdaptivePrimaryButton(
                      label: _added ? 'Add another' : 'Add to bag',
                      onPressed: canBuy ? _add : null,
                    ),
                  ),
                ],
              ),
            ),
          );
    return AdaptivePage(title: 'Product', bottom: bottom, child: body);
  }

  Widget _variantPicker(BuildContext context, Product product) {
    if (usesCupertino(context)) {
      return SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<int>(
          groupValue: _selectedId,
          children: {
            for (final variant in product.variants)
              variant.id: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Text(
                  '${variant.packSizeGrams}g${variant.isAvailable ? '' : ' · Out'}',
                ),
              ),
          },
          onValueChanged: (value) {
            if (value == null) return;
            final variant = product.variants.firstWhere(
              (item) => item.id == value,
            );
            if (!variant.isActive) return;
            setState(() {
              _selectedId = value;
              _added = false;
            });
          },
        ),
      );
    }
    return Wrap(
      spacing: 8,
      children: product.variants
          .map(
            (variant) => ChoiceChip(
              label: Text(
                '${variant.packSizeGrams}g · ${variant.formDisplay}'
                '${variant.isAvailable ? '' : ' · Out of stock'}',
              ),
              selected: _selectedId == variant.id,
              onSelected: variant.isActive
                  ? (_) => setState(() {
                      _selectedId = variant.id;
                      _added = false;
                    })
                  : null,
            ),
          )
          .toList(),
    );
  }
}

class _ProofCard extends StatelessWidget {
  const _ProofCard({required this.variant});
  final Variant? variant;

  @override
  Widget build(BuildContext context) {
    final lot = variant?.currentLot;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4D8C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, color: kJaggery),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lot == null
                      ? 'Lot proof not available'
                      : 'Proof for this lot',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (lot == null)
            const Text(
              'Provenance appears after this pack is allocated to current, sellable stock.',
              style: TextStyle(color: kInkSoft),
            )
          else ...[
            if (lot.sulphur.isNotEmpty) _row('Sulphur', lot.sulphur),
            if (lot.moisturePct.isNotEmpty)
              _row('Moisture', '${lot.moisturePct}%'),
            _row('Pressed', '${lot.pressedKg} kg'),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: kInkSoft)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(color: kInk, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
