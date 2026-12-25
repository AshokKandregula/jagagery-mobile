import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../order_facts.dart';
import '../payments.dart';
import '../razorpay_window.dart';
import '../theme.dart';
import '../widgets/adaptive_link.dart';
import '../widgets/order_card.dart';
import '../widgets/orders_loading.dart';
import '../widgets/orders_message.dart';
import '../widgets/pay_now_button.dart';
import 'account.dart';
import 'confirmation.dart';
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
  int _signOutsBefore = 0;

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
      _signOutsBefore = Api.signOutCount;
      _error = null;
    });
    try {
      final page = await Api.fetchOrderHistory(before: before);
      if (!mounted) return;
      setState(() {
        _orders = [if (before != null) ...?_orders, ...page.results];
        _nextBefore = page.nextBefore;
      });
    } on SignedOutException {
      _forget();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Could not load your orders.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// The next person to sign in on this phone may be someone else.
  void _forget() {
    if (mounted) setState(() => _orders = null);
  }

  Future<void> _signIn() async {
    await adaptivePush(context, const AccountScreen());
    if (mounted) setState(_reload);
  }

  /// Reads one order again; the page that starts just above it begins with it.
  Future<void> _refresh(int orderId) async {
    if (_signOutsBefore != Api.signOutCount) {
      _forget();
      return _reload();
    }
    try {
      final page = await Api.fetchOrderHistory(before: orderId + 1);
      if (!mounted) return;
      final fresh = page.results.where((row) => row.id == orderId).firstOrNull;
      if (fresh == null) return;
      setState(() {
        _orders = [
          for (final shown in _orders ?? const <OrderHistoryRow>[])
            shown.id == orderId ? fresh : shown,
        ];
      });
    } on SignedOutException {
      _forget();
    } catch (_) {
      // What is shown, and the message about a payment, already stand.
    }
  }

  @override
  Widget build(BuildContext context) => AdaptivePage(
    title: 'Your orders',
    child: SafeArea(child: _body()),
  );

  Widget _body() {
    if (!Api.isSignedIn) return OrdersMessage.signIn(onAction: _signIn);
    final orders = _orders;
    final error = _error;
    if (orders == null) {
      return error == null
          ? const OrdersLoading('Loading your orders…')
          : OrdersMessage(
              text: error,
              actionLabel: 'Try again',
              onAction: _load,
            );
    }
    if (orders.isEmpty) {
      return OrdersMessage(
        text: 'No orders yet.',
        detail: 'Choose your jaggery in the Shop tab.',
        actionLabel: 'Close',
        onAction: () => Navigator.of(context).pop(),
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
            onRefresh: () => _refresh(order.id),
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

  /// Opens a page about this order; what happened there may have changed it.
  Future<void> _open(Widget page) async {
    await adaptivePush(context, page);
    if (mounted) await widget.onRefresh();
  }

  Future<void> _paymentFailed(String message) async {
    setState(() => _payError = message);
    await widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final payError = _payError;
    const soft = TextStyle(color: kInkSoft);
    const plain = TextStyle(color: kInk);
    return OrderCard(
      title: order.code,
      isUrgent: order.canPayNow,
      children: [
        Text(formatTime(order.createdAt), style: soft),
        const SizedBox(height: 8),
        for (final product in order.products)
          Text(productLine(product), style: plain),
        const SizedBox(height: 8),
        Text(
          '₹${order.amount}',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: kInk,
          ),
        ),
        Text(order.statusDisplay, style: plain),
        Text(order.paymentStateDisplay, style: soft),
        Align(
          alignment: Alignment.centerLeft,
          child: AdaptiveLink(
            'See details',
            semanticLabel: 'See details of order ${order.code}',
            onPressed: () => _open(
              OrderDetailsScreen(orderId: order.id, window: widget.window),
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
            onStart: () => setState(() => _payError = null),
            onPaid: () => _open(
              ConfirmationScreen(orderId: order.id, window: widget.window),
            ),
            onFailed: _paymentFailed,
          ),
        ],
      ],
    );
  }
}
