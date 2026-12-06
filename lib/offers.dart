import 'package:flutter/material.dart';

import 'api.dart';
import 'theme.dart';

/// Advertised discount codes, shown in the bag.
///
/// A nice-to-have: while loading, when there are none, or when the request
/// fails, it takes up no space rather than get in the way of the bag.
class OffersPanel extends StatefulWidget {
  const OffersPanel({super.key, this.loader});

  /// Where the offers come from; tests pass a fake. Defaults to the API.
  final Future<List<Offer>> Function()? loader;

  @override
  State<OffersPanel> createState() => _OffersPanelState();
}

class _OffersPanelState extends State<OffersPanel> {
  List<Offer> _offers = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final offers = await (widget.loader ?? Api.fetchOffers)();
      if (mounted) setState(() => _offers = offers);
    } catch (_) {
      // Stay hidden: an offers failure must not surface as an error in the bag.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_offers.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OFFERS',
            style: TextStyle(
              color: kAmber,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 8),
          for (final offer in _offers)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: kAmber),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      offer.code,
                      style: const TextStyle(
                        color: kInk,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      offer.label,
                      style: const TextStyle(color: kInk),
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'Enter the code at checkout. The discount is confirmed when you place the order.',
            style: TextStyle(color: kInkSoft, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
