import 'package:flutter/material.dart';

import '../api.dart';
import '../cart.dart';
import '../theme.dart';
import 'bag.dart';

export 'detail_revamp.dart';

/// Product detail: pick a pack (variant) and add it to the bag.
class LegacyProductDetailScreen extends StatefulWidget {
  const LegacyProductDetailScreen({super.key, required this.productId});
  final int productId;

  @override
  State<LegacyProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<LegacyProductDetailScreen> {
  Product? _product;
  int? _selectedId;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Api.fetchProduct(widget.productId)
        .then((p) {
          setState(() {
            _product = p;
            _selectedId = p.preferredVariant?.id;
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

  void _addToBag() {
    final p = _product;
    if (p == null) return;
    final v = p.variants.firstWhere((x) => x.id == _selectedId);
    if (!v.isActive || !v.isAvailable) return;
    cart.addVariant(p, v);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Added to bag'),
        action: SnackBarAction(
          label: 'VIEW BAG',
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const BagScreen())),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(backgroundColor: kJaggery, foregroundColor: Colors.white),
      body: _loading
          ? const Center(child: Text('Loading…'))
          : p == null
          ? Center(child: Text(_error ?? 'Not found.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  p.description.isEmpty
                      ? 'Slow-set, iron-boiled, single origin.'
                      : p.description,
                  style: const TextStyle(color: kInkSoft, height: 1.4),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  children: p.variants.map((v) {
                    return ChoiceChip(
                      label: Text(
                        '${v.packSizeGrams}g · ${v.formDisplay}'
                        '${v.isAvailable ? '' : ' · Out of stock'}',
                      ),
                      selected: _selectedId == v.id,
                      onSelected: v.isActive
                          ? (_) => setState(() => _selectedId = v.id)
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                if (_selectedId != null)
                  Text(
                    '₹ ${double.parse(p.variants.firstWhere((x) => x.id == _selectedId).price).toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: kJaggery,
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed:
                      _selectedId == null ||
                          !p.variants
                              .firstWhere((x) => x.id == _selectedId)
                              .isAvailable
                      ? null
                      : _addToBag,
                  style: FilledButton.styleFrom(backgroundColor: kJaggery),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Add to bag'),
                  ),
                ),
              ],
            ),
    );
  }
}
