import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'adaptive.dart';
import 'api.dart';
import 'order_fact.dart';
import 'order_facts.dart';
import 'theme.dart';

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
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final certificate = _certificate;
    final error = _error;
    final label = Text(_isOpen ? 'Hide certificate' : 'See certificate');
    final onPressed = _busy ? null : _toggle;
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
            if (usesCupertino(context))
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onPressed,
                child: label,
              )
            else
              TextButton(onPressed: onPressed, child: label),
          ],
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(error, style: const TextStyle(color: kJaggery)),
          ),
        if (certificate != null && _isOpen) ...[
          OrderFact('Pressed', formatDay(certificate.pressedOn)),
          OrderFact('Best before', formatDay(certificate.bestBefore)),
          OrderFact('Mill', certificate.mill),
          OrderFact('Farms', certificate.farms),
          OrderFact('Sulphur', certificate.sulphur),
          OrderFact('Moisture', '${certificate.moisturePct}%'),
          OrderFact('Lab', certificate.lab),
        ],
      ],
    );
  }
}
