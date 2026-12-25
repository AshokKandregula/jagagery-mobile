import 'package:flutter/widgets.dart';

import '../adaptive.dart';
import '../theme.dart';

/// Stands in for orders that cannot be shown: a sentence and what to do next.
class OrdersMessage extends StatelessWidget {
  const OrdersMessage({
    super.key,
    required this.text,
    this.detail,
    required this.actionLabel,
    required this.onAction,
  });

  /// For someone who is signed out.
  const OrdersMessage.signIn({super.key, required this.onAction})
    : text = 'Sign in to see your orders.',
      detail = 'Use the phone number you ordered with.',
      actionLabel = 'Sign in with phone';

  final String text;
  final String? detail;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final more = detail;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: kInk),
              ),
            ),
            if (more != null) ...[
              const SizedBox(height: 6),
              Text(
                more,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kInkSoft),
              ),
            ],
            const SizedBox(height: 16),
            AdaptivePrimaryButton(label: actionLabel, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}
