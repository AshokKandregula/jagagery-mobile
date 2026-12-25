import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../adaptive.dart';
import '../api.dart';
import '../phone.dart';
import '../theme.dart';
import 'orders.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    this.embedded = false,
    this.clock = DateTime.now,
  });
  final bool embedded;
  final DateTime Function() clock;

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
  bool _signingOut = false;
  String _sentTo = '';
  String? _error;
  DateTime? _waitUntil;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Read from the clock each time: the count must be right after the phone
  /// slept.
  int get _secondsLeft {
    final until = _waitUntil;
    if (until == null) return 0;
    final left = until.difference(widget.clock());
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  void _waitFor(Duration wait) {
    _timer?.cancel();
    setState(() => _waitUntil = widget.clock().add(wait));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft == 0) timer.cancel();
      setState(() {});
    });
  }

  void _stopWaiting() {
    _timer?.cancel();
    setState(() => _waitUntil = null);
  }

  Future<void> _send() async {
    final phone = _codeSent ? _sentTo : indianMobile(_phone.text);
    if (phone == null) {
      setState(() => _error = phoneMessage);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final wait = await Api.requestOtp(phone);
      if (!mounted) return;
      // The code of an earlier message no longer works.
      _code.clear();
      setState(() {
        _sentTo = phone;
        _codeSent = true;
      });
      _waitFor(wait);
    } on SignInLimitException catch (limit) {
      if (!mounted) return;
      setState(() => _error = limit.message);
      _waitFor(limit.retryAfter);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() {
      _signingOut = true;
      _error = null;
    });
    String? problem;
    try {
      await Api.signOut();
    } on ApiException {
      problem =
          'You are signed out on this device, but the shop did not confirm that the session has ended.';
    }
    if (!mounted) return;
    _stopWaiting();
    _phone.clear();
    _code.clear();
    setState(() {
      _signingOut = false;
      _codeSent = false;
      _consent = false;
      _marketing = false;
      _error = problem;
    });
  }

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.verifyOtp(
        _sentTo,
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
    final body = Api.isSignedIn || _signingOut
        ? _signedIn(context)
        : _signIn(context);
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
      if (Api.signedInPhone case final phone?) ...[
        const SizedBox(height: 6),
        Text(
          phone,
          textAlign: TextAlign.center,
          style: const TextStyle(color: kInk),
        ),
      ],
      const SizedBox(height: 6),
      const Text(
        'Orders and tracking stay linked to this phone.',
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
        label: _signingOut ? 'Signing out…' : 'Sign out',
        onPressed: _signingOut ? null : _signOut,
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
        Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            style: const TextStyle(color: Color(0xFF8A3413)),
          ),
        ),
        const SizedBox(height: 10),
      ],
      if (!_codeSent) ...[
        AdaptiveField(
          controller: _phone,
          label: 'Phone number',
          placeholder: '+91 98765 43210',
          keyboardType: TextInputType.phone,
          onChanged: (_) {
            _error = null;
            _stopWaiting();
          },
        ),
        const SizedBox(height: 14),
        AdaptivePrimaryButton(
          label: _busy
              ? 'Sending…'
              : _secondsLeft > 0
              ? 'New code in ${waitLabel(_secondsLeft)}'
              : 'Send code',
          onPressed: _busy || _secondsLeft > 0 || _phone.text.trim().length < 10
              ? null
              : _send,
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
        _resendButton(context),
      ],
    ],
  );

  Widget _resendButton(BuildContext context) {
    final onPressed = _busy || _secondsLeft > 0 ? null : _send;
    final label = Text(
      _secondsLeft == 0
          ? 'Resend code'
          : 'Resend in ${waitLabel(_secondsLeft)}',
    );
    return usesCupertino(context)
        ? CupertinoButton(onPressed: onPressed, child: label)
        : TextButton(onPressed: onPressed, child: label);
  }
}

/// 75 becomes `1:15`.
String waitLabel(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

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
