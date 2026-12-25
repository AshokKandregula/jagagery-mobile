import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../adaptive.dart';

/// A text button in the platform's own style. [semanticLabel] names what it
/// is about when the text alone does not.
class AdaptiveLink extends StatelessWidget {
  const AdaptiveLink(
    this.text, {
    super.key,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String text;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = Text(text, semanticsLabel: semanticLabel);
    return usesCupertino(context)
        ? CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: onPressed,
            child: label,
          )
        : TextButton(onPressed: onPressed, child: label);
  }
}
