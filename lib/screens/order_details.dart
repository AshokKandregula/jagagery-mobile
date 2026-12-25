import 'dart:async';

import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../order_facts.dart';
import '../payments.dart';
import '../razorpay_window.dart';
import '../theme.dart';
import '../widgets/cancel_order.dart';
import '../widgets/lot_certificate.dart';
import '../widgets/order_card.dart';
import '../widgets/order_fact.dart';
import '../widgets/orders_loading.dart';
import '../widgets/orders_message.dart';
import '../widgets/pay_in_cash.dart';
import '../widgets/pay_now_button.dart';
import 'account.dart';
import 'confirmation.dart';

typedef _Facts = ({
  Order order,
  OrderPayment payment,
  Tracking tracking,
  OrderCancellation cancellation,
});

/// Everything about one past order.
class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    this.window = const RazorpayWindow(),
  });

  final int orderId;
  final CheckoutWindow window;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  _Facts? _facts;
  String? _error;
  String? _changeError;
  bool _isChanging = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reload() {
    if (Api.isSignedIn) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await _read();
    } on SignedOutException {
      _forget();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Could not load this order.',
      );
    }
  }

  Future<void> _read() async {
    final reads = (
      Api.fetchOrder(widget.orderId),
      Api.fetchOrderPayment(widget.orderId),
      Api.fetchTracking(widget.orderId),
      Api.fetchCancellation(widget.orderId),
    );
    try {
      final (order, payment, tracking, cancellation) = await reads.wait;
      if (!mounted) return;
      setState(
        () => _facts = (
          order: order,
          payment: payment,
          tracking: tracking,
          cancellation: cancellation,
        ),
      );
    } on ParallelWaitError<
      Object?,
      (AsyncError?, AsyncError?, AsyncError?, AsyncError?)
    > catch (failure) {
      final (ofOrder, ofPayment, ofTracking, ofCancellation) = failure.errors;
      final reasons = [
        ofOrder,
        ofPayment,
        ofTracking,
        ofCancellation,
      ].nonNulls.map((failed) => failed.error).toList();
      throw reasons.whereType<SignedOutException>().firstOrNull ??
          reasons.first;
    }
  }

  /// The next person to sign in on this phone may be someone else.
  void _forget() {
    if (!mounted) return;
    setState(() {
      _facts = null;
      _changeError = null;
    });
  }

  Future<void> _signIn() async {
    await adaptivePush(context, const AccountScreen());
    if (mounted) setState(_reload);
  }

  Future<void> _paid() async {
    await adaptivePush(
      context,
      ConfirmationScreen(orderId: widget.orderId, window: widget.window),
    );
    if (!mounted) return;
    setState(() => _isChanging = false);
    await _load();
  }

  /// One change at a time: paying, switching and cancelling lock each other.
  void _startChange() => setState(() {
    _changeError = null;
    _isChanging = true;
  });

  /// Reads the order again after the customer changed it, or tried to:
  /// [failure] is why that did not work, or null when it did. It is dropped when
  /// [isDone] shows that the change was made and only its answer was lost.
  Future<void> _changed(
    String? failure, [
    bool Function(Order order)? isDone,
  ]) async {
    setState(() {
      _changeError = failure;
      _isChanging = false;
    });
    // The card just used may shrink or go: show the top, where the news stands.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (failure == null) return _load();
    try {
      await _read();
      final order = _facts?.order;
      if (mounted && order != null && (isDone?.call(order) ?? false)) {
        setState(() => _changeError = null);
      }
    } on SignedOutException {
      _forget();
    } catch (_) {
      // The message about what failed already stands.
    }
  }

  @override
  Widget build(BuildContext context) => AdaptivePage(
    title: 'Order details',
    child: SafeArea(child: _body()),
  );

  Widget _body() {
    if (!Api.isSignedIn) return OrdersMessage.signIn(onAction: _signIn);
    final error = _error;
    if (error != null) {
      return OrdersMessage(
        text: error,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    final facts = _facts;
    if (facts == null) return const OrdersLoading('Loading your order…');
    final (:order, :payment, :tracking, :cancellation) = facts;
    final changeError = _changeError;
    final isShipped = tracking.courier != null;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      children: [
        Semantics(
          header: true,
          child: Text(
            order.code,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: kInk,
            ),
          ),
        ),
        Text(
          'Placed ${formatTime(order.createdAt)}',
          style: const TextStyle(color: kInkSoft),
        ),
        const SizedBox(height: 12),
        if (payment.canPayNow)
          OrderCard(
            isUrgent: true,
            children: [
              const Text(
                'The mill starts packing once the payment arrives.',
                style: TextStyle(color: kInk),
              ),
              const SizedBox(height: 12),
              PayNowButton(
                orderId: order.id,
                amount: payment.amount,
                window: widget.window,
                isLocked: _isChanging,
                onStart: _startChange,
                onPaid: _paid,
                onFailed: _changed,
              ),
              if (payment.cashOnDeliveryAmount case final amount?)
                PayInCash(
                  orderId: order.id,
                  amount: amount,
                  isLocked: _isChanging,
                  onStart: _startChange,
                  onDone: (failure) => _changed(
                    failure,
                    (order) => order.paymentMethod == 'COD',
                  ),
                ),
            ],
          ),
        if (changeError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(changeError, style: const TextStyle(color: kJaggery)),
            ),
          ),
        OrderCard(
          title: 'Status: ${order.statusDisplay}',
          children: order.isCancelled
              ? _cancelled(cancellation)
              : [
                  for (final step in orderSteps(order.status))
                    _Step(label: step.label, state: step.state),
                ],
        ),
        OrderCard(
          title: 'Products',
          children: [for (final item in order.items) _ProductLine(item)],
        ),
        OrderCard(
          title: 'Price',
          children: [
            OrderFact('Subtotal', '₹${order.subtotal}'),
            if (isAboveZero(order.discount))
              OrderFact(
                order.couponCode.isEmpty
                    ? 'Discount'
                    : 'Discount (${order.couponCode})',
                '−₹${order.discount}',
              ),
            OrderFact('Shipping', '₹${order.shipping}'),
            OrderFact('GST', '₹${order.tax}'),
            if (isAboveZero(payment.handlingFee))
              OrderFact('Cash on delivery fee', '₹${payment.handlingFee}'),
            OrderFact('Total', '₹${payment.amount}', isStrong: true),
          ],
        ),
        OrderCard(
          title: 'Payment',
          children: [
            OrderFact('Method', paymentMethodName(order.paymentMethod)),
            OrderFact('Status', payment.stateDisplay),
            if (payment.paidAt case final paidAt?)
              OrderFact('Paid on', formatTime(paidAt)),
            if (payment.reference.isNotEmpty)
              OrderFact('Reference', payment.reference),
            for (final refund in payment.refunds)
              OrderFact(
                'Refund',
                '₹${refund.amount} · ${refund.statusDisplay}',
              ),
          ],
        ),
        OrderCard(
          title: 'Delivery',
          children: [
            Text(
              order.shipName,
              style: const TextStyle(fontWeight: FontWeight.w700, color: kInk),
            ),
            const SizedBox(height: 4),
            Text(order.shipPhone, style: const TextStyle(color: kInk)),
            const SizedBox(height: 4),
            Text(order.shipAddress, style: const TextStyle(color: kInk)),
          ],
        ),
        if (isShipped || !order.isCancelled)
          OrderCard(
            title: 'Tracking',
            children: isShipped
                ? _parcel(tracking)
                : const [
                    Text(
                      'Not shipped yet. Tracking begins after packing.',
                      style: TextStyle(color: kInk),
                    ),
                  ],
          ),
        if (cancellation.canCancel)
          OrderCard(
            title: 'Cancel this order',
            children: [
              CancelOrder(
                orderId: order.id,
                cancellation: cancellation,
                isLocked: _isChanging,
                onStart: _startChange,
                onDone: (failure) =>
                    _changed(failure, (order) => order.isCancelled),
              ),
            ],
          ),
        if (const {'PACKED', 'SHIPPED'}.contains(order.status))
          OrderCard(
            title: 'Need to cancel?',
            children: [
              Text(
                'This order is ${order.statusDisplay.toLowerCase()}, so it '
                'cannot be cancelled here. To get help, contact the mill and '
                'give your order number ${order.code}.',
                style: const TextStyle(color: kInk),
              ),
            ],
          ),
      ],
    );
  }

  List<Widget> _cancelled(OrderCancellation cancellation) {
    const ink = TextStyle(color: kInk);
    return [
      const Text('This order was cancelled.', style: ink),
      if (cancellation.cancelledAt case final at?)
        Text('${cancellation.cancelledText} on ${formatTime(at)}.', style: ink),
      Text(
        cancellation.hasNothingToRefund
            ? nothingToRefund
            : 'Refund: ₹${cancellation.refundAmount} · '
                  '${cancellation.refundStateDisplay}',
        style: ink,
      ),
    ];
  }

  List<Widget> _parcel(Tracking tracking) => [
    OrderFact('Courier', tracking.courier ?? ''),
    if (tracking.awb case final awb? when awb.isNotEmpty)
      OrderFact('Tracking number', awb),
    OrderFact('Status', tracking.shipmentStatus ?? ''),
    if (tracking.expectedDelivery case final day?)
      OrderFact('Expected', formatDay(day)),
    for (final event in tracking.events)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event.label,
              style: const TextStyle(fontWeight: FontWeight.w700, color: kInk),
            ),
            if (event.detail.isNotEmpty)
              Text(event.detail, style: const TextStyle(color: kInkSoft)),
            Text(
              formatTime(event.happenedAt),
              style: const TextStyle(color: kInkSoft),
            ),
          ],
        ),
      ),
  ];
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.state});
  final String label;
  final OrderStepState state;

  @override
  Widget build(BuildContext context) {
    final (icon, meaning) = switch (state) {
      OrderStepState.done => (Icons.check_circle, 'done'),
      OrderStepState.current => (Icons.radio_button_checked, 'now'),
      OrderStepState.next => (Icons.radio_button_unchecked, 'not yet'),
    };
    final isNext = state == OrderStepState.next;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(
              icon,
              semanticLabel: meaning,
              color: isNext ? kInkSoft : kJaggery,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: isNext ? kInkSoft : kInk,
                fontWeight: state == OrderStepState.current
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductLine extends StatelessWidget {
  const _ProductLine(this.item);
  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final lot = item.lotCode;
    const soft = TextStyle(color: kInkSoft);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '₹${item.lineTotal}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: kInk,
                ),
              ),
            ],
          ),
          Text(
            '${formName(item.form)} ${item.packSizeGrams}g · '
            '${item.quantity} × ₹${item.unitPrice}',
            style: soft,
          ),
          Text('GST ${item.taxRate}%: ₹${item.taxAmount}', style: soft),
          if (lot != null) LotCertificate(lot: lot),
        ],
      ),
    );
  }
}
