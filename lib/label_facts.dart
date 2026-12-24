import 'package:flutter/material.dart';

import 'adaptive.dart';
import 'api.dart';
import 'cart.dart';
import 'theme.dart';

/// Shown for a fact nobody has recorded; nothing is guessed.
const kNotGiven = 'Not given yet';

/// Shown for the best-before date while no lot of the pack is in stock.
const kNoLot = 'Shown when a lot is in stock';

/// One line of the packet's label.
class LabelFact {
  LabelFact(this.label, String? value, {String whenMissing = kNotGiven})
    : value = value == null || value.isEmpty ? whenMissing : value;

  final String label;
  final String value;
}

/// Listed prices exclude GST, so say what is added at checkout. [gstRate] is the
/// API's decimal string ("5.00"); it is printed without trailing zeros.
String gstCaption(String gstRate) {
  final rate = gstRateValue(gstRate);
  if (rate == 0) return 'No GST';
  final text = rate
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return '+ $text% GST at checkout';
}

/// "500 g", "1 kg", "1.4 kg".
String netQuantity(int grams) {
  if (grams < 1000) return '$grams g';
  final kilograms = (grams / 1000).toString();
  return '${kilograms.replaceFirst(RegExp(r'\.0$'), '')} kg';
}

/// Facts of the product and the chosen pack.
List<LabelFact> packFacts(Product product, Variant variant) {
  final perKg = variant.unitPricePerKg;
  final certificate = product.organicCertificate;
  return [
    LabelFact('Net quantity', netQuantity(variant.packSizeGrams)),
    LabelFact(
      'MRP (including all taxes)',
      variant.mrp.isEmpty ? null : '₹${variant.mrp}',
    ),
    LabelFact(
      'Unit price',
      perKg == null ? null : '₹$perKg per kg · ${gstCaption(product.gstRate)}',
    ),
    LabelFact(
      'Best before (current lot)',
      variant.currentLot?.bestBefore,
      whenMissing: kNoLot,
    ),
    LabelFact('Country of origin', product.countryOfOrigin),
    if (certificate != null)
      LabelFact(
        'Organic certificate',
        '${certificate.certifier}, no. ${certificate.number}, '
            'valid until ${certificate.validUntilOn}',
      ),
  ];
}

/// Facts that are the same for everything the shop sells.
List<LabelFact> shopFacts(Seller seller) => [
  LabelFact('Packed by', seller.packerName),
  LabelFact('Packer’s address', seller.packerAddress),
  LabelFact(
    'Customer care',
    [
      seller.customerCarePhone,
      seller.customerCareEmail,
    ].where((way) => way.isNotEmpty).join(' · '),
  ),
  LabelFact('FSSAI licence number', seller.fssaiLicence),
];

/// What the packet's label says about the chosen pack.
class LabelFactsCard extends StatefulWidget {
  const LabelFactsCard({
    super.key,
    required this.product,
    required this.variant,
    this.sellerLoader,
  });

  final Product product;
  final Variant variant;

  /// Where the shop's facts come from; tests pass a fake. Defaults to the API.
  final Future<Seller> Function()? sellerLoader;

  @override
  State<LabelFactsCard> createState() => _LabelFactsCardState();
}

class _LabelFactsCardState extends State<LabelFactsCard> {
  Seller? _seller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final seller = await (widget.sellerLoader ?? Api.fetchSeller)();
      if (mounted) setState(() => _seller = seller);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final seller = _seller;
    final error = _error;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kInkSoft.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What the label says',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: kInk,
            ),
          ),
          const SizedBox(height: 8),
          for (final fact in packFacts(widget.product, widget.variant))
            _LabelRow(fact),
          if (seller != null)
            for (final fact in shopFacts(seller)) _LabelRow(fact)
          else if (error != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(error, style: const TextStyle(color: kInk)),
            ),
            AdaptivePrimaryButton(label: 'Try again', onPressed: _load),
          ] else
            const Text(
              'Loading the packer’s details…',
              style: TextStyle(color: kInkSoft),
            ),
        ],
      ),
    );
  }
}

class _LabelRow extends StatelessWidget {
  const _LabelRow(this.fact);

  final LabelFact fact;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(fact.label, style: const TextStyle(color: kInkSoft, fontSize: 12)),
        Text(
          fact.value,
          style: const TextStyle(color: kInk, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
