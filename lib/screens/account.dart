import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';

export 'account_revamp.dart';

/// Phone-OTP sign-in with DPDP consent. Pops `true` on success so the caller
/// (checkout) can continue.
class LegacyAccountScreen extends StatefulWidget {
  const LegacyAccountScreen({super.key});

  @override
  State<LegacyAccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<LegacyAccountScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _consent = false;
  bool _marketing = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.requestOtp(_phone.text);
      setState(() => _codeSent = true);
    } catch (e) {
      setState(() => _error = e.toString());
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
        _phone.text,
        _code.text,
        consentFulfilment: _consent,
        consentMarketing: _marketing,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(
        title: const Text('Sign in'),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'We’ll text a six-digit code. No password to forget.',
            style: TextStyle(color: kInkSoft),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFF8A3413)),
              ),
            ),
          if (!_codeSent) ...[
            TextField(
              controller: _phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '+9198…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kJaggery),
              onPressed: _busy ? null : _send,
              child: const Text('Send code'),
            ),
          ] else ...[
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Six-digit code',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _consent,
              onChanged: (v) => setState(() => _consent = v ?? false),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'I agree to my details being used to fulfil my order (required).',
                style: TextStyle(fontSize: 13),
              ),
            ),
            CheckboxListTile(
              value: _marketing,
              onChanged: (v) => setState(() => _marketing = v ?? false),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Send me occasional harvest updates (optional).',
                style: TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kJaggery),
              onPressed: (_busy || !_consent) ? null : _verify,
              child: const Text('Verify & continue'),
            ),
          ],
        ],
      ),
    );
  }
}
