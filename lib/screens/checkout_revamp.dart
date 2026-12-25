import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../cart.dart';
import '../payments.dart';
import '../razorpay_window.dart';
import '../theme.dart';
import 'account.dart';
import 'confirmation.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.window = const RazorpayWindow()});

  final CheckoutWindow window;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _line = TextEditingController();
  final _city = TextEditingController();
  final _pincode = TextEditingController();
  final _state = TextEditingController(text: 'Andhra Pradesh');
  final _coupon = TextEditingController();
  int _stage = 0;
  String _chosenPayment = 'UPI';
  bool _onlineAvailable = true;
  bool _busy = false;
  String? _error;
  Order? _pendingOrder;

  static const _labels = ['Address', 'Payment', 'Review'];
  static const _payments = {
    'UPI': 'UPI · Google Pay, PhonePe or any UPI app',
    'CARD': 'Credit or debit card',
    'NETBANKING': 'Net banking',
    'COD': 'Cash on delivery',
  };

  String get _payment => _onlineAvailable ? _chosenPayment : 'COD';
  double get _estimatedTotal => grandTotal(cart.items) + codFeeFor(_payment);

  @override
  void initState() {
    super.initState();
    _loadPaymentOptions();
  }

  Future<void> _loadPaymentOptions() async {
    try {
      final available = await Api.isOnlinePaymentAvailable();
      if (!mounted || available) return;
      setState(() {
        _onlineAvailable = false;
        // A late answer must not turn a reviewed online order into cash on
        // delivery unseen.
        if (!_busy && _pendingOrder == null) _backToPayment();
      });
    } on Exception {
      // Keep offering it: starting the payment gives the server's answer.
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _line,
      _city,
      _pincode,
      _state,
      _coupon,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _addressComplete =>
      _name.text.trim().isNotEmpty &&
      _phone.text.trim().length >= 10 &&
      _line.text.trim().isNotEmpty &&
      _city.text.trim().isNotEmpty &&
      _pincode.text.trim().length == 6 &&
      _state.text.trim().isNotEmpty;

  Future<void> _signIn() async {
    final signedIn = await adaptivePush<bool>(context, const AccountScreen());
    if (signedIn == true && mounted) setState(() {});
  }

  /// Shows the choice again when cash on delivery replaced what was chosen.
  void _backToPayment() {
    if (_stage == 2 && _chosenPayment != 'COD') _stage = 1;
  }

  Future<void> _openOrder(Order order) => adaptiveReplace<void, void>(
    context,
    ConfirmationScreen(orderId: order.id, window: widget.window),
  );

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final order =
          _pendingOrder ??
          await Api.createOrder(
            items: cart.items.map((item) => item.toOrderLine()).toList(),
            address: Address(
              name: _name.text.trim(),
              phone: _phone.text.trim(),
              line: _line.text.trim(),
              city: _city.text.trim(),
              pincode: _pincode.text.trim(),
              state: _state.text.trim(),
            ),
            coupon: _coupon.text.trim(),
            paymentMethod: _payment,
          );
      _pendingOrder = order;
      await payForOrder(order, widget.window);
      cart.clear();
      if (mounted) await _openOrder(order);
    } on OrderNotPayableException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _pendingOrder = null;
          _stage = 1;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        if (_pendingOrder == null && !_onlineAvailable) _backToPayment();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Api.isSignedIn) {
      return AdaptivePage(
        title: 'Checkout',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_person_outlined,
                  size: 52,
                  color: kJaggery,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Sign in to continue',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your OTP keeps this order and its lab certificate linked to you.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kInkSoft),
                ),
                const SizedBox(height: 18),
                AdaptivePrimaryButton(
                  label: 'Sign in with OTP',
                  onPressed: _signIn,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        _StageHeader(stage: _stage),
        const SizedBox(height: 20),
        if (_stage == 0)
          _addressStage()
        else if (_stage == 1)
          _paymentStage(context)
        else
          _reviewStage(),
      ],
    );
    final label = _stage < 2
        ? 'Continue to ${_labels[_stage + 1]}'
        : _busy
        ? 'Processing…'
        : _pendingOrder == null
        ? 'Pay ₹${formatRupees(_estimatedTotal)}'
        : 'Retry payment for ${_pendingOrder!.code}';
    final error = _error;
    final canContinue = _stage != 0 || _addressComplete;
    return PopScope(
      // Leaving while the payment runs would lose its result.
      canPop: !_busy,
      child: AdaptivePage(
        title: 'Checkout',
        bottom: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (error != null) _errorBox(error),
                Row(
                  children: [
                    // A placed order can no longer be changed here.
                    if (_stage > 0 && _pendingOrder == null) ...[
                      if (usesCupertino(context))
                        CupertinoButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _stage--),
                          child: const Text('Back'),
                        )
                      else
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _stage--),
                          child: const Text('Back'),
                        ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: AdaptivePrimaryButton(
                        label: label,
                        onPressed: _busy || !canContinue
                            ? null
                            : _stage < 2
                            ? () => setState(() => _stage++)
                            : _pay,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        child: body,
      ),
    );
  }

  /// What went wrong, right above the pay button so that it is never scrolled
  /// out of sight.
  Widget _errorBox(String error) {
    final order = _pendingOrder;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE0D4),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(error, style: const TextStyle(color: Color(0xFF8A3413))),
            if (order != null)
              TextButton(
                onPressed: _busy ? null : () => _openOrder(order),
                child: Text('Open order ${order.code}'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _addressStage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Where should it go?',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: kInk,
        ),
      ),
      const SizedBox(height: 14),
      ...[
        (_name, 'Full name', TextInputType.name),
        (_phone, 'Phone', TextInputType.phone),
        (_line, 'House, street and area', TextInputType.streetAddress),
        (_city, 'City', TextInputType.text),
        (_pincode, 'Pincode', TextInputType.number),
        (_state, 'State', TextInputType.text),
      ].map(
        (field) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AdaptiveField(
            controller: field.$1,
            label: field.$2,
            keyboardType: field.$3,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ),
    ],
  );

  Widget _paymentStage(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'How would you like to pay?',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: kInk,
        ),
      ),
      const SizedBox(height: 12),
      if (!_onlineAvailable) ...[
        const Text(onlineNotAvailable, style: TextStyle(color: kInk)),
        const SizedBox(height: 12),
      ],
      ..._payments.entries.map(
        (entry) => _paymentChoice(entry.key, entry.value),
      ),
      const SizedBox(height: 8),
      const Text(
        'Payment is confirmed before the bag is cleared.',
        style: TextStyle(color: kInkSoft, fontSize: 12),
      ),
    ],
  );

  Widget _paymentChoice(String method, String label) {
    final isSelected = _payment == method;
    final isAvailable = _onlineAvailable || method == 'COD';
    return Semantics(
      button: true,
      selected: isSelected,
      enabled: isAvailable,
      child: GestureDetector(
        onTap: isAvailable
            ? () => setState(() => _chosenPayment = method)
            : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? kJaggery : const Color(0xFFE0D6C8),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: isAvailable ? kJaggery : kInkSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: isAvailable ? kInk : kInkSoft),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reviewStage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Review your order',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: kInk,
        ),
      ),
      const SizedBox(height: 12),
      ...cart.items.map(
        (item) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: kInk,
                      ),
                    ),
                    Text(
                      item.lotCode == null
                          ? '${item.packSizeGrams}g · Lot confirmed by the server'
                          : '${item.packSizeGrams}g · Current allocation ${item.lotCode}',
                      style: const TextStyle(color: kInkSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '× ${item.quantity}  ₹${(double.parse(item.price) * item.quantity).toStringAsFixed(0)}',
                style: const TextStyle(
                  color: kJaggery,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      if (_pendingOrder == null)
        AdaptiveField(
          controller: _coupon,
          label: 'Coupon (optional)',
          placeholder: 'Enter code',
        ),
      const SizedBox(height: 14),
      // Once the order exists (payment failed, retry pending) the server has
      // fixed every amount, so show its figures instead of the bag preview.
      if (_pendingOrder != null)
        ..._orderSummaryRows(_pendingOrder!)
      else ...[
        _totalRow('Subtotal', '₹${formatRupees(cart.subtotalValue)}'),
        _totalRow(
          'Shipping',
          shippingFor(cart.subtotalValue) == 0
              ? 'Free'
              : '₹${shippingFor(cart.subtotalValue).toStringAsFixed(0)}',
        ),
        _totalRow(
          'GST (estimated)',
          '₹${formatRupees(estimatedTax(cart.items))}',
        ),
        ..._codFeeRow(_payment),
        const Divider(),
        _totalRow(
          'Estimated total',
          '₹${formatRupees(_estimatedTotal)}',
          bold: true,
        ),
      ],
      const SizedBox(height: 8),
      Text(
        'Deliver to ${_name.text}, ${_line.text}, ${_city.text} ${_pincode.text}',
        style: const TextStyle(color: kInkSoft, fontSize: 12),
      ),
    ],
  );

  List<Widget> _codFeeRow(String paymentMethod) {
    final fee = codFeeFor(paymentMethod);
    if (fee == 0) return const [];
    return [_totalRow('Cash handling fee', '₹${formatRupees(fee)}')];
  }

  /// The summary of an order that already exists, from the server's amounts
  /// (display; nothing here is sent back). The order's total leaves out the
  /// cash fee: the server adds it to the payment.
  List<Widget> _orderSummaryRows(Order order) {
    double amount(String value) => double.tryParse(value) ?? 0;
    final discount = amount(order.discount);
    final shipping = amount(order.shipping);
    return [
      _totalRow('Subtotal', '₹${formatRupees(amount(order.subtotal))}'),
      if (discount > 0) _totalRow('Discount', '−₹${formatRupees(discount)}'),
      _totalRow(
        'Shipping',
        shipping == 0 ? 'Free' : '₹${formatRupees(shipping)}',
      ),
      _totalRow('GST', '₹${formatRupees(amount(order.tax))}'),
      ..._codFeeRow(order.paymentMethod),
      const Divider(),
      _totalRow(
        'Order total',
        '₹${formatRupees(amount(order.total) + codFeeFor(order.paymentMethod))}',
        bold: true,
      ),
    ];
  }

  Widget _totalRow(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: bold ? kInk : kInkSoft,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: bold ? kInk : kInkSoft,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ],
    ),
  );
}

class _StageHeader extends StatelessWidget {
  const _StageHeader({required this.stage});
  final int stage;

  @override
  Widget build(BuildContext context) => Row(
    children: List.generate(
      3,
      (index) => Expanded(
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: index <= stage ? kJaggery : const Color(0xFFE2D8CB),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: index <= stage ? Colors.white : kInkSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                _CheckoutScreenState._labels[index],
                style: TextStyle(
                  fontSize: 11,
                  color: index <= stage ? kJaggery : kInkSoft,
                ),
              ),
            ),
            if (index < 2) const Expanded(child: Divider()),
          ],
        ),
      ),
    ),
  );
}
