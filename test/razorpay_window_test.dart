import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/payments.dart';
import 'package:jagagery_mobile/razorpay_window.dart';

/// The real plugin class with its platform channel answered by the test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('razorpay_flutter');
  final checkout = RazorpayCheckout.fromJson({
    'key_id': 'test-key-id',
    'razorpay_order_id': 'order_1',
    'amount_paise': 42700,
    'currency': 'INR',
  });
  Map<dynamic, dynamic>? options;

  Matcher saying(String text) =>
      throwsA(isA<ApiException>().having((e) => e.message, 'message', text));

  void answer(Object? Function() open, {Object? resync}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method != 'open') {
            // Like the plugin: a kept answer is handed over once.
            final kept = resync;
            resync = null;
            return kept;
          }
          options = call.arguments as Map<dynamic, dynamic>;
          return open();
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
  }

  Map<String, dynamic> success(String orderId, String paymentId) => {
    'type': 0,
    'data': {
      'razorpay_payment_id': paymentId,
      'razorpay_order_id': orderId,
      'razorpay_signature': 'signed',
    },
  };

  Future<CheckoutResult> open() =>
      const RazorpayWindow().open(checkout, method: 'UPI', orderCode: 'VAJ-7');

  test(
    'opens the server\'s order on the chosen method, with no personal details',
    () async {
      answer(() => success('order_1', 'pay_1'));
      final result = await open();
      expect(options, {
        'key': 'test-key-id',
        'order_id': 'order_1',
        'amount': 42700,
        'currency': 'INR',
        'name': 'Verified Anakapalli Jaggery',
        'description': 'Order VAJ-7',
        'prefill': {'method': 'upi'},
      });
      expect((result as CheckoutSigned).proof.paymentId, 'pay_1');
      expect(result.proof.signature, 'signed');
    },
  );

  test(
    'the phone number is filled in only when the server hands it over',
    () async {
      answer(() => success('order_1', 'pay_1'));
      await const RazorpayWindow().open(
        RazorpayCheckout.fromJson({
          'key_id': 'test-key-id',
          'razorpay_order_id': 'order_1',
          'amount_paise': 42700,
          'currency': 'INR',
          'contact': '+919000000001',
        }),
        method: 'UPI',
        orderCode: 'VAJ-7',
      );
      expect(options?['prefill'], {
        'method': 'upi',
        'contact': '+919000000001',
      });
    },
  );

  test('a cancelled window is closed without a reason', () async {
    answer(
      () => {
        'type': 1,
        'data': {'code': 2, 'message': 'Payment cancelled'},
      },
    );
    expect((await open() as CheckoutClosed).reason, '');
  });

  test('an answer kept from an earlier payment cannot end this one', () async {
    for (final kept in [
      success('order_0', 'pay_0'),
      {
        'type': 1,
        'data': {'code': 2, 'message': 'Payment cancelled'},
      },
    ]) {
      answer(() => success('order_1', 'pay_1'), resync: kept);
      expect((await open() as CheckoutSigned).proof.paymentId, 'pay_1');
    }
  });

  test('a window that cannot open is an error, not a wait for ever', () async {
    answer(() => throw PlatformException(code: 'broken'));
    await expectLater(
      open(),
      saying(
        'The payment window could not open. Check your connection and try again.',
      ),
    );
  });

  test('a success without its signature may still be money sent', () async {
    answer(
      () => {
        'type': 0,
        'data': {'razorpay_payment_id': 'pay_1'},
      },
    );
    await expectLater(open(), saying(paymentNotConfirmed));
    answer(() => {'type': 0});
    await expectLater(open(), saying(paymentNotConfirmed));
  });

  test('any other answer ends the wait', () async {
    for (final other in [
      {
        'type': 2,
        'data': {'external_wallet': 'paytm'},
      },
      {'type': 9},
    ]) {
      answer(() => other);
      expect(await open(), isA<CheckoutClosed>());
    }
  });
}
