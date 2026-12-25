import 'package:flutter/material.dart';

import '../theme.dart';

/// A white card of the order screens; [isUrgent] outlines what needs the customer.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.children,
    this.title,
    this.isUrgent = false,
  });

  final String? title;
  final List<Widget> children;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final heading = title;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isUrgent
            ? Border.all(color: kAmber, width: 2)
            : Border.all(color: kInkSoft.withValues(alpha: .2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                header: true,
                child: Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}
