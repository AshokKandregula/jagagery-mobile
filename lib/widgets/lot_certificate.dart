import 'package:flutter/widgets.dart';

import '../api.dart';
import 'adaptive_link.dart';
import 'order_fact.dart';
import '../order_facts.dart';
import '../theme.dart';

/// A lot, and its certificate when the customer asks for it.
class LotCertificate extends StatefulWidget {
  const LotCertificate({super.key, required this.lot});
  final String lot;

  @override
  State<LotCertificate> createState() => _LotCertificateState();
}

class _LotCertificateState extends State<LotCertificate> {
  Certificate? _certificate;
  String? _error;
  bool _isOpen = false;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_certificate != null) {
      setState(() => _isOpen = !_isOpen);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final certificate = await Api.fetchCertificate(widget.lot);
      if (!mounted) return;
      setState(() {
        _certificate = certificate;
        _isOpen = true;
      });
    } catch (error) {
      final message = error is ApiException
          ? error.message
          : 'The certificate could not be loaded.';
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final certificate = _certificate;
    final error = _error;
    final link = _isOpen ? 'Hide certificate' : 'See certificate';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Lot ${widget.lot}',
                style: const TextStyle(color: kInkSoft),
              ),
            ),
            AdaptiveLink(
              link,
              semanticLabel: '$link of lot ${widget.lot}',
              onPressed: _busy ? null : _toggle,
            ),
          ],
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(error, style: const TextStyle(color: kJaggery)),
          ),
        if (certificate != null && _isOpen) ...[
          // What the lot's report and origin record do not have is left out.
          for (final (label, value) in [
            ('Pressed', formatDay(certificate.pressedOn)),
            ('Best before', formatDay(certificate.bestBefore)),
            ('Mill', certificate.mill),
            ('Farms', certificate.farms),
            ('Sulphur', certificate.sulphur),
            (
              'Moisture',
              certificate.moisturePct.isEmpty
                  ? ''
                  : '${certificate.moisturePct}%',
            ),
            ('Lab', certificate.lab),
          ])
            if (value.isNotEmpty) OrderFact(label, value),
        ],
      ],
    );
  }
}
