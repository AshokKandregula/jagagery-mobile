import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../theme.dart';
import 'orders.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _consent = false;
  bool _marketing = false;
  bool _busy = false;
  String? _error;
  int _resendIn = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendIn <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendIn = 0);
      } else {
        setState(() => _resendIn--);
      }
    });
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.requestOtp(_phone.text.trim());
      if (mounted) {
        setState(() => _codeSent = true);
        _startCountdown();
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.verifyOtp(
        _phone.text.trim(),
        _code.text.trim(),
        consentFulfilment: _consent,
        consentMarketing: _marketing,
      );
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Api.isSignedIn ? _signedIn(context) : _signIn(context);
    return widget.embedded
        ? body
        : AdaptivePage(title: 'Your account', child: body);
  }

  Widget _signedIn(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const CircleAvatar(
        radius: 34,
        backgroundColor: Color(0xFFFFE4B2),
        child: Icon(Icons.person_outline, size: 34, color: kJaggery),
      ),
      const SizedBox(height: 16),
      const Text(
        'You are signed in',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: kInk,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Orders, certificates and tracking stay linked to this phone.',
        textAlign: TextAlign.center,
        style: TextStyle(color: kInkSoft),
      ),
      const SizedBox(height: 22),
      AdaptivePrimaryButton(
        label: 'Your orders',
        onPressed: () => adaptivePush(context, const OrdersScreen()),
        icon: Icons.receipt_long_outlined,
      ),
      const SizedBox(height: 12),
      AdaptivePrimaryButton(
        label: 'Sign out',
        onPressed: () => setState(Api.signOut),
        icon: Icons.logout,
      ),
    ],
  );

  Widget _signIn(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(Icons.lock_outline, size: 38, color: kJaggery),
            SizedBox(height: 10),
            Text(
              'Password-free sign in',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: kInk,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'We’ll text a six-digit code. Your number is used only as you choose below.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kInkSoft, height: 1.35),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      if (_error != null) ...[
        Text(_error!, style: const TextStyle(color: Color(0xFF8A3413))),
        const SizedBox(height: 10),
      ],
      if (!_codeSent) ...[
        AdaptiveField(
          controller: _phone,
          label: 'Phone number',
          placeholder: '+91 98765 43210',
          keyboardType: TextInputType.phone,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        AdaptivePrimaryButton(
          label: _busy ? 'Sending…' : 'Send code',
          onPressed: _busy || _phone.text.trim().length < 10 ? null : _send,
        ),
      ] else ...[
        AdaptiveField(
          controller: _code,
          label: 'Six-digit code',
          placeholder: '000000',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        _ConsentRow(
          value: _consent,
          requiredLabel: true,
          label: 'Use my details to fulfil and support this order.',
          onChanged: (value) => setState(() => _consent = value),
        ),
        _ConsentRow(
          value: _marketing,
          label: 'Send occasional harvest and new-lot updates.',
          onChanged: (value) => setState(() => _marketing = value),
        ),
        const SizedBox(height: 10),
        AdaptivePrimaryButton(
          label: _busy ? 'Verifying…' : 'Verify & continue',
          onPressed: _busy || !_consent ? null : _verify,
        ),
        const SizedBox(height: 6),
        if (usesCupertino(context))
          CupertinoButton(
            onPressed: _resendIn == 0 ? _send : null,
            child: Text(
              _resendIn == 0 ? 'Resend code' : 'Resend in ${_resendIn}s',
            ),
          )
        else
          TextButton(
            onPressed: _resendIn == 0 ? _send : null,
            child: Text(
              _resendIn == 0 ? 'Resend code' : 'Resend in ${_resendIn}s',
            ),
          ),
      ],
    ],
  );
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.value,
    required this.label,
    required this.onChanged,
    this.requiredLabel = false,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;
  final bool requiredLabel;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onChanged(!value),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (usesCupertino(context))
            CupertinoSwitch(value: value, onChanged: onChanged)
          else
            Checkbox(
              value: value,
              onChanged: (next) => onChanged(next ?? false),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label${requiredLabel ? ' (required)' : ' (optional)'}',
              style: const TextStyle(
                color: kInkSoft,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
