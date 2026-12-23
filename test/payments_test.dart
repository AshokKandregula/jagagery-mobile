import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/payments.dart';
import 'package:jagagery_mobile/razorpay_window.dart';

import 'fake_checkout_window.dart';

final _order = Order.fromJson({
  'id': 7,
  'code': 'VAJ-7',
  'status': 'PENDING',
  'payment_method': 'CARD',
  'payment_due_at': '2026-12-01T10:15:00+05:30',
  'subtotal': '360.00',
  'discount': '0.00',
  'shipping': '49.00',
  'total': '427.00',
});

const _checkout = {
  'key_id': 'test-key-id',
  'razorpay_order_id': 'order_1',
  'amount_paise': 42700,
  'currency': 'INR',
};

Map<String, dynamic> _payment(
  String status, {
  Object? checkout,
  String provider = 'RAZORPAY',
}) => {'id': 3, 'provider': provider, 'status': status, 'checkout': checkout};

void main() {
  late List<String> calls;
  late Object? confirmBody;

  setUp(() {
    Api.baseUrlOverride = 'http://api.test';
    Api.authToken = 'test-token';
    calls = [];
    confirmBody = null;
  });
  tearDown(() {
    Api.baseUrlOverride = null;
    Api.authToken = null;
  });

  /// Runs [payForOrder] against a server that answers the two payment calls.
  Future<void> pay(
    FakeCheckoutWindow window, {
    required Map<String, dynamic> started,
    int startStatus = 200,
    http.Response Function()? confirmed,
  }) {
    final client = MockClient((request) async {
      calls.add(request.url.path);
      if (request.url.path == '/api/payments/') {
        return http.Response(jsonEncode(started), startStatus);
      }
      confirmBody = jsonDecode(request.body);
      return confirmed!();
    });
    return http.runWithClient(() => payForOrder(_order, window), () => client);
  }

  Matcher saying(String text) =>
      throwsA(isA<ApiException>().having((e) => e.message, 'message', text));

  test(
    'a signed payment is confirmed with its proof and ends when the server says paid',
    () async {
      final window = FakeCheckoutWindow.paid();
      await pay(
        window,
        started: _payment('PENDING', checkout: _checkout),
        startStatus: 201,
        confirmed: () => http.Response(jsonEncode(_payment('PAID')), 200),
      );
      expect(calls, ['/api/payments/', '/api/payments/3/confirm/']);
      expect(confirmBody, {
        'razorpay_payment_id': 'pay_1',
        'razorpay_signature': 'signed',
      });
      final opened = window.opened.single;
      expect(opened.checkout.razorpayOrderId, 'order_1');
      expect(opened.checkout.amountPaise, 42700);
      expect(opened.method, 'CARD');
      expect(opened.orderCode, 'VAJ-7');
    },
  );

  test(
    'cash on delivery and an order already paid open no payment window',
    () async {
      final window = FakeCheckoutWindow.paid();
      await pay(window, started: _payment('PENDING', provider: 'COD'));
      await pay(window, started: _payment('PAID'));
      expect(window.opened, isEmpty);
      expect(calls, ['/api/payments/', '/api/payments/']);
    },
  );

  test(
    'the customer is asked to wait, not to pay twice, while the bank is not done',
    () async {
      final window = FakeCheckoutWindow.paid();
      await expectLater(
        pay(window, started: _payment('PENDING')),
        saying(paymentNotConfirmed),
      );
      expect(window.opened, isEmpty);
      await expectLater(
        pay(
          window,
          started: _payment('PENDING', checkout: _checkout),
          confirmed: () => http.Response(jsonEncode(_payment('PENDING')), 200),
        ),
        saying(paymentNotConfirmed),
      );
      await expectLater(
        pay(
          window,
          started: _payment('PENDING', checkout: _checkout),
          confirmed: () => throw http.ClientException('connection lost'),
        ),
        saying(paymentNotConfirmed),
      );
    },
  );

  test('a refused proof shows what the server says', () async {
    await expectLater(
      pay(
        FakeCheckoutWindow.paid(),
        started: _payment('PENDING', checkout: _checkout),
        confirmed: () => http.Response('{"detail": "Not verified."}', 400),
      ),
      saying('Not verified.'),
    );
  });

  test('a closed or failed payment says the order can be paid again', () async {
    await expectLater(
      pay(
        FakeCheckoutWindow.closed(),
        started: _payment('PENDING', checkout: _checkout),
      ),
      saying(
        'The payment was not finished. You can pay again for the same order.',
      ),
    );
    await expectLater(
      pay(
        FakeCheckoutWindow.closed('Declined'),
        started: _payment('PENDING', checkout: _checkout),
      ),
      saying('Declined. You can pay again for the same order.'),
    );
    expect(calls, everyElement('/api/payments/'));
  });

  test('the server says why a payment cannot start', () async {
    await expectLater(
      pay(
        FakeCheckoutWindow.paid(),
        started: {'detail': 'Online payment is not available right now.'},
        startStatus: 503,
      ),
      saying('Online payment is not available right now.'),
    );
  });

  test('an order the server will never take money for is told apart', () async {
    await expectLater(
      pay(
        FakeCheckoutWindow.paid(),
        started: {'detail': 'Please place it again.'},
        startStatus: 400,
      ),
      throwsA(isA<OrderNotPayableException>()),
    );
  });

  test('a lost connection before paying is told in words', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('SocketException uri=http://x'),
    );
    await expectLater(
      http.runWithClient(
        () => payForOrder(_order, FakeCheckoutWindow.paid()),
        () => client,
      ),
      saying(
        'We could not reach the shop. Check your connection and try again.',
      ),
    );
  });

  test('an order whose answer was lost is not sent again blindly', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('SocketException uri=http://x'),
    );
    await expectLater(
      http.runWithClient(
        () => Api.createOrder(
          items: const [],
          address: const Address(
            name: 'A',
            phone: '1',
            line: 'l',
            city: 'c',
            pincode: '531001',
            state: 's',
          ),
        ),
        () => client,
      ),
      saying(
        'We did not hear back, so your order may already be placed. Ask the mill before ordering again.',
      ),
    );
  });

  test('a payment status newer than the app is not taken for paid', () {
    final payment = Payment.fromJson(_payment('ON_HOLD'));
    expect(payment.status, PaymentStatus.unknown);
    expect(payment.isSettled, isFalse);
  });

  test('only the bag an order was made from is recognised as its bag', () {
    CartItem item(int variantId, int quantity) => CartItem(
      variantId: variantId,
      name: 'Jaggery',
      sku: null,
      price: '180.00',
      packSizeGrams: 500,
      formDisplay: 'Block',
      quantity: quantity,
    );
    final order = Order.fromJson({
      'id': 1,
      'code': 'VAJ-1',
      'status': 'PENDING',
      'subtotal': '1.00',
      'discount': '0.00',
      'shipping': '0.00',
      'total': '1.00',
      'items': [
        for (final (lot, quantity) in [2, 1].indexed)
          {
            'id': lot,
            'variant': 5,
            'quantity': quantity,
            'unit_price': '1.00',
            'line_total': '1.00',
          },
      ],
    });
    expect(isBagOfOrder([item(5, 3)], order), isTrue);
    expect(isBagOfOrder([item(5, 2)], order), isFalse);
    expect(isBagOfOrder([item(5, 3), item(6, 1)], order), isFalse);
    expect(isBagOfOrder([], order), isFalse);
  });

  group('failureReason', () {
    test('closing the window is not a failure', () {
      expect(failureReason(2, 'Payment processing cancelled by user'), '');
    });
    test('the bank\'s words are taken out of Razorpay\'s JSON', () {
      expect(
        failureReason(0, '{"error":{"description":"Declined by the bank."}}'),
        'Declined by the bank.',
      );
    });
    test('a plain sentence is kept, and noise is not shown', () {
      expect(failureReason(0, 'Network error.'), 'Network error.');
      for (final noise in [null, 'undefined', '{broken', '{"error":null}']) {
        expect(failureReason(0, noise), '');
      }
    });
  });

  group('Order payment fields', () {
    test('an order is unpaid only while it has a due time', () {
      expect(_order.isAwaitingPayment, isTrue);
      expect(_order.paymentMethod, 'CARD');
    });
    test('an older backend sends neither field', () {
      final old = Order.fromJson({
        'id': 1,
        'code': 'VAJ-1',
        'status': 'PENDING',
        'subtotal': '1.00',
        'discount': '0.00',
        'shipping': '0.00',
        'total': '1.00',
      });
      expect(old.isAwaitingPayment, isFalse);
      expect(old.paymentMethod, '');
    });
  });
}
