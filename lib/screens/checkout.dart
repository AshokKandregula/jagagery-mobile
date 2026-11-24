import 'package:flutter/material.dart';

import '../api.dart';
import '../cart.dart';
import '../theme.dart';
import 'account.dart';
import 'confirmation.dart';

export 'checkout_revamp.dart';

/// Checkout: address + coupon + payment. Requires sign-in first. The server recomputes
/// all money, so we only send items + address.
class LegacyCheckoutScreen extends StatefulWidget {
  const LegacyCheckoutScreen({super.key});

  @override
  State<LegacyCheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<LegacyCheckoutScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _line = TextEditingController();
  final _city = TextEditingController();
  final _pincode = TextEditingController();
  final _state = TextEditingController();
  final _coupon = TextEditingController();
  String _payment = 'UPI';
  bool _busy = false;
  String? _error;

  static const _payments = ['UPI', 'CARD', 'NETBANKING', 'COD'];

  @override
  void dispose() {
    for (final c in [_name, _phone, _line, _city, _pincode, _state, _coupon]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _signIn() async {
    final ok = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const AccountScreen()));
    if (ok == true && mounted) setState(() {});
  }

  Future<void> _place() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final order = await Api.createOrder(
        items: cart.items.map((i) => i.toOrderLine()).toList(),
        address: Address(
          name: _name.text,
          phone: _phone.text,
          line: _line.text,
          city: _city.text,
          pincode: _pincode.text,
          state: _state.text,
        ),
        coupon: _coupon.text,
        paymentMethod: _payment,
      );
      cart.clear();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ConfirmationScreen(orderId: order.id),
          ),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _addressComplete =>
      _name.text.isNotEmpty &&
      _line.text.isNotEmpty &&
      _city.text.isNotEmpty &&
      _pincode.text.isNotEmpty &&
      _state.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
      ),
      body: !Api.isSignedIn
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Please sign in to place your order.',
                    style: TextStyle(color: kInkSoft),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kJaggery),
                    onPressed: _signIn,
                    child: const Text('Sign in'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Color(0xFF8A3413)),
                    ),
                  ),
                const Text(
                  'Where should it go?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                _field(_name, 'Full name'),
                _field(_phone, 'Phone'),
                _field(_line, 'Address'),
                _field(_city, 'City'),
                _field(_pincode, 'Pincode'),
                _field(_state, 'State'),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _payment,
                  decoration: const InputDecoration(
                    labelText: 'Payment method',
                    border: OutlineInputBorder(),
                  ),
                  items: _payments
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() => _payment = v ?? 'UPI'),
                ),
                const SizedBox(height: 12),
                _field(_coupon, 'Coupon (optional)'),
                const SizedBox(height: 8),
                Text(
                  'Subtotal ₹${cart.subtotalValue.toStringAsFixed(0)} · server confirms the final total',
                  style: const TextStyle(color: kInkSoft, fontSize: 13),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kJaggery),
                  onPressed: (_busy || !_addressComplete) ? null : _place,
                  child: Text(_busy ? 'Placing…' : 'Place order'),
                ),
              ],
            ),
    );
  }

  Widget _field(TextEditingController c, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );
}
