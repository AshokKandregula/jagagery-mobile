import 'package:flutter/widgets.dart';

import '../adaptive.dart';
import '../theme.dart';

/// A spinner that says what is loading.
class OrdersLoading extends StatelessWidget {
  const OrdersLoading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AdaptiveProgress(),
        const SizedBox(height: 12),
        Text(text, style: const TextStyle(color: kInkSoft)),
      ],
    ),
  );
}
