import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../order_card.dart';
import '../order_facts.dart';
import '../orders_message.dart';
import '../pay_now_button.dart';
import '../payments.dart';
import '../razorpay_window.dart';
import '../theme.dart';
import 'account.dart';
import 'order_details.dart';

/// The customer's past orders, newest first, a page at a time.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.window = const RazorpayWindow()});

  final CheckoutWindow window;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<OrderHistoryRow>? _orders;
  int? _nextBefore;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    if (Api.isSignedIn) _load();
  }

  Future<void> _load({int? before}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await Api.fetchOrderHistory(before: before);
      if (!mounted) return;
      setState(() {
        _orders = [if (before != null) ...?_orders, ...page.results];
        _nextBefore = page.nextBefore;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signIn() async {
    await adaptivePush(context, const AccountScreen());
    if (mounted) setState(_reload);
  }

  /// Reads one order again; the page that starts just above it begins with it.
  Future<void> _refresh(OrderHistoryRow order) async {
    final OrderHistoryPage page;
    try {
      page = await Api.fetchOrderHistory(before: order.id + 1);
    } on ApiException {
      return; // The message about the payment already stands.
    }
    if (!mounted) return;
    setState(() {
      for (final fresh in page.results.where((row) => row.id == order.id)) {
        _orders = [
          for (final shown in _orders ?? const <OrderHistoryRow>[])
            shown.id == fresh.id ? fresh : shown,
        ];
      }
    });
  }

  @override
  Widget build(BuildContext context) => AdaptivePage(
    title: 'Your orders',
    child: SafeArea(bottom: false, child: _body()),
  );

  Widget _body() {
    if (!Api.isSignedIn) return OrdersMessage.signIn(onAction: _signIn);
    final orders = _orders;
    final error = _error;
    if (orders == null) {
      return error == null
          ? const Center(child: AdaptiveProgress())
          : OrdersMessage(
              text: error,
              actionLabel: 'Try again',
              onAction: _load,
            );
    }
    if (orders.isEmpty) {
      return OrdersMessage(
        text: 'No orders yet.',
        actionLabel: 'Shop this harvest',
        onAction: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
      );
    }
    final nextBefore = _nextBefore;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final order in orders)
          _OrderRow(
            key: ValueKey(order.id),
            order: order,
            window: widget.window,
            onRefresh: () => _refresh(order),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(error, style: const TextStyle(color: kJaggery)),
            ),
          ),
        if (nextBefore != null)
          AdaptivePrimaryButton(
            label: _loading ? 'Loading…' : 'Show older orders',
            onPressed: _loading ? null : () => _load(before: nextBefore),
          ),
      ],
    );
  }
}

class _OrderRow extends StatefulWidget {
  const _OrderRow({
    super.key,
    required this.order,
    required this.window,
    required this.onRefresh,
  });

  final OrderHistoryRow order;
  final CheckoutWindow window;
  final Future<void> Function() onRefresh;

  @override
  State<_OrderRow> createState() => _OrderRowState();
}

class _OrderRowState extends State<_OrderRow> {
  String? _payError;

  Future<void> _paymentEnded(String? message) async {
    setState(() => _payError = message);
    await widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final payError = _payError;
    const soft = TextStyle(color: kInkSoft);
    return OrderCard(
      isUrgent: order.canPayNow,
      children: [
        Semantics(
          button: true,
          label: 'Details of order ${order.code}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => adaptivePush(
              context,
              OrderDetailsScreen(orderId: order.id, window: widget.window),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.code,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: kInk,
                        ),
                      ),
                      Text(formatTime(order.createdAt), style: soft),
                      const SizedBox(height: 8),
                      for (final product in order.products)
                        Text(
                          productLine(product),
                          style: const TextStyle(color: kInk),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        '₹${order.amount}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: kInk,
                        ),
                      ),
                      Text(
                        order.statusDisplay,
                        style: const TextStyle(color: kInk),
                      ),
                      Text(order.paymentStateDisplay, style: soft),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: kInkSoft),
              ],
            ),
          ),
        ),
        if (payError != null) ...[
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(payError, style: const TextStyle(color: kJaggery)),
          ),
        ],
        if (order.canPayNow) ...[
          const SizedBox(height: 12),
          PayNowButton(
            orderId: order.id,
            amount: order.amount,
            window: widget.window,
            onEnded: _paymentEnded,
          ),
        ],
      ],
    );
  }
}
