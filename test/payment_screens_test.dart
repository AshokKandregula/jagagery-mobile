import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/payments.dart';
import 'package:jagagery_mobile/screens/checkout.dart';
import 'package:jagagery_mobile/screens/confirmation.dart';

import 'fake_checkout_window.dart';

Map<String, dynamic> _order({
  String status = 'PENDING',
  String? due = '2026-12-01T10:15:00+05:30',
}) => {
  'id': 7,
  'code': 'VAJ-7',
  'status': status,
  'payment_method': 'UPI',
  'payment_due_at': due,
  'subtotal': '360.00',
  'discount': '0.00',
  'shipping': '49.00',
  'tax': '18.00',
  'total': '427.00',
  'items': [
    {
      'id': 1,
      'variant': 1,
      'product_name': 'Jaggery',
      'quantity': 2,
      'unit_price': '180.00',
      'line_total': '360.00',
    },
  ],
};

/// A small server: one order, unpaid until its payment is confirmed.
class _Server {
  bool isOnlineAvailable = true;

  /// Set to hold back the answer about payment options until it completes.
  Future<void>? optionsWait;

  /// Set to answer a started payment with 400 and these words.
  String? refusal;

  /// How many order reads still answer before the connection is gone.
  int readsLeft = 99;
  Map<String, dynamic> order = _order();
  final List<String> calls = [];
  Object? orderBody;

  http.Client get client => MockClient((request) async {
    final path = request.url.path;
    calls.add('${request.method} $path');
    if (path == '/api/payments/options/') {
      await optionsWait;
      return _json({'is_online_available': isOnlineAvailable});
    }
    if (request.method == 'POST' && path == '/api/orders/') {
      orderBody = jsonDecode(request.body);
      return _json(order, 201);
    }
    final why = refusal;
    if (path == '/api/payments/' && why != null) {
      return _json({'detail': why}, 400);
    }
    if (path == '/api/payments/') {
      return _json({
        'id': 3,
        'provider': isOnlineAvailable ? 'RAZORPAY' : 'COD',
        'status': 'PENDING',
        'checkout': {
          'key_id': 'test-key-id',
          'razorpay_order_id': 'order_1',
          'amount_paise': 42700,
          'currency': 'INR',
        },
      }, 201);
    }
    if (path == '/api/payments/3/confirm/') {
      order = _order(due: null);
      return _json({'id': 3, 'provider': 'RAZORPAY', 'status': 'PAID'});
    }
    if (readsLeft-- <= 0) return _json({'detail': 'Server is down.'}, 500);
    return _json(order);
  });

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Widget _host(TargetPlatform platform, Widget child) => PlatformScope(
  platform: platform,
  child: platform == TargetPlatform.iOS
      ? CupertinoApp(home: child)
      : MaterialApp(home: child),
);

void _useSize(WidgetTester tester, TargetPlatform platform) {
  tester.view.physicalSize = platform == TargetPlatform.iOS
      ? const Size(390, 844)
      : const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _goToPayment(
  WidgetTester tester,
  TargetPlatform platform,
  CheckoutWindow window,
) async {
  await tester.pumpWidget(_host(platform, CheckoutScreen(window: window)));
  await tester.pumpAndSettle();
  final fields = find.byType(
    platform == TargetPlatform.iOS ? CupertinoTextField : TextField,
  );
  for (final (index, text) in [
    'Test Customer',
    '9000000001',
    '1 Test Street',
    'Testpur',
    '531001',
  ].indexed) {
    await tester.enterText(fields.at(index), text);
  }
  await tester.pump();
  await tester.tap(find.text('Continue to Payment'));
  await tester.pump();
}

void main() {
  setUp(() {
    Api.baseUrlOverride = 'http://api.test';
    Api.authToken = 'test-token';
    cart.clear();
    final product = Product.fromJson({
      'id': 1,
      'name': 'Jaggery',
      'gst_rate': '5.00',
      'variants': [
        {
          'id': 1,
          'pack_size_grams': 500,
          'price': '180.00',
          'is_available': true,
          'available_quantity': 20,
        },
      ],
    });
    cart.addVariant(product, product.variants.first, quantity: 2);
  });
  tearDown(() {
    cart.clear();
    Api.baseUrlOverride = null;
    Api.authToken = null;
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      '${platform.name}: a closed payment keeps the bag, and the retry pays the same order',
      (tester) async {
        _useSize(tester, platform);
        final server = _Server();
        final window = FakeCheckoutWindow.closed();
        await http.runWithClient(() async {
          await _goToPayment(tester, platform, window);
          await tester.tap(find.text('Continue to Review'));
          await tester.pump();
          await tester.tap(find.text('Pay ₹427'));
          await tester.pumpAndSettle();
          expect(
            find.textContaining('The payment was not finished.'),
            findsOneWidget,
          );
          expect(cart.items, hasLength(1));
          expect(find.text('Open order VAJ-7'), findsOneWidget);
          expect(find.text('Back'), findsNothing);
          expect(find.textContaining('Coupon'), findsNothing);

          window.ending = FakeCheckoutWindow.paid().ending;
          await tester.tap(find.text('Retry payment for VAJ-7'));
          await tester.pumpAndSettle();
          expect(find.text('Order confirmed'), findsOneWidget);
          expect(cart.items, isEmpty);
          expect(
            server.calls.where((call) => call == 'POST /api/orders/'),
            hasLength(1),
          );
          expect(window.opened, hasLength(2));
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: an order that cannot be paid can be placed again with cash',
      (tester) async {
        _useSize(tester, platform);
        final server = _Server()..refusal = 'Please place it again.';
        await http.runWithClient(() async {
          await _goToPayment(tester, platform, FakeCheckoutWindow.paid());
          await tester.tap(find.text('Continue to Review'));
          await tester.pump();
          await tester.tap(find.text('Pay ₹427'));
          await tester.pumpAndSettle();
          expect(find.text('Please place it again.'), findsOneWidget);

          await tester.tap(find.text('Cash on delivery'));
          await tester.pump();
          await tester.tap(find.text('Continue to Review'));
          await tester.pump();
          await tester.tap(find.text('Pay ₹452'));
          await tester.pumpAndSettle();
          expect(
            (server.orderBody! as Map<String, dynamic>)['payment_method'],
            'COD',
          );
          expect(
            server.calls.where((call) => call == 'POST /api/orders/'),
            hasLength(2),
          );
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: learning late that only cash works shows the choice again',
      (tester) async {
        _useSize(tester, platform);
        final answer = Completer<void>();
        final server = _Server()
          ..isOnlineAvailable = false
          ..optionsWait = answer.future;
        await http.runWithClient(() async {
          await _goToPayment(tester, platform, FakeCheckoutWindow.paid());
          await tester.tap(find.text('Continue to Review'));
          await tester.pump();
          expect(find.text('Pay ₹427'), findsOneWidget);
          answer.complete();
          await tester.pumpAndSettle();
          expect(find.text(onlineNotAvailable), findsOneWidget);
          expect(find.textContaining('Pay ₹'), findsNothing);
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: a placed online order gets no cash fee when online payment goes away',
      (tester) async {
        _useSize(tester, platform);
        final answer = Completer<void>();
        final server = _Server()..optionsWait = answer.future;
        await http.runWithClient(() async {
          await _goToPayment(tester, platform, FakeCheckoutWindow.closed());
          await tester.tap(find.text('Continue to Review'));
          await tester.pump();
          await tester.tap(find.text('Pay ₹427'));
          await tester.pumpAndSettle();
          server.isOnlineAvailable = false;
          answer.complete();
          await tester.pumpAndSettle();
          expect(find.text('Retry payment for VAJ-7'), findsOneWidget);
          expect(find.text('Order total'), findsOneWidget);
          expect(find.text('₹427'), findsOneWidget);
          expect(find.text('Cash handling fee'), findsNothing);
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: a paid order that cannot be read again is not shown as unpaid',
      (tester) async {
        _useSize(tester, platform);
        final server = _Server()..readsLeft = 1;
        await http.runWithClient(() async {
          await tester.pumpWidget(
            _host(
              platform,
              ConfirmationScreen(orderId: 7, window: FakeCheckoutWindow.paid()),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Pay now · ₹427.00'));
          await tester.pumpAndSettle();
          expect(find.text('Payment not finished'), findsNothing);
          expect(find.text('Server is down.'), findsOneWidget);
          expect(find.text('Retry'), findsOneWidget);
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: without online payment only cash on delivery can be chosen',
      (tester) async {
        _useSize(tester, platform);
        final server = _Server()
          ..isOnlineAvailable = false
          ..order = _order(due: null);
        final window = FakeCheckoutWindow.paid();
        await http.runWithClient(() async {
          await _goToPayment(tester, platform, window);
          expect(find.text(onlineNotAvailable), findsOneWidget);
          await tester.tap(find.text('Credit or debit card'));
          await tester.pump();
          await tester.tap(find.text('Continue to Review'));
          await tester.pump();
          expect(find.text('Cash handling fee'), findsOneWidget);
          await tester.tap(find.text('Pay ₹452'));
          await tester.pumpAndSettle();
          expect(
            (server.orderBody! as Map<String, dynamic>)['payment_method'],
            'COD',
          );
          expect(window.opened, isEmpty);
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: an unpaid order is not called confirmed and can be paid from its page',
      (tester) async {
        _useSize(tester, platform);
        final server = _Server();
        final window = FakeCheckoutWindow.closed('Declined.');
        await http.runWithClient(() async {
          await tester.pumpWidget(
            _host(platform, ConfirmationScreen(orderId: 7, window: window)),
          );
          await tester.pumpAndSettle();
          expect(find.text('Payment not finished'), findsOneWidget);
          expect(find.text('Order confirmed'), findsNothing);
          expect(find.text('Total paid'), findsNothing);

          await tester.tap(find.text('Pay now · ₹427.00'));
          await tester.pumpAndSettle();
          expect(
            find.text('Declined. You can pay again for the same order.'),
            findsOneWidget,
          );

          window.ending = FakeCheckoutWindow.paid().ending;
          await tester.tap(find.text('Pay now · ₹427.00'));
          await tester.pumpAndSettle();
          expect(find.text('Order confirmed'), findsOneWidget);
          // The bag was this order: left full, it would be bought twice.
          expect(cart.items, isEmpty);
          expect(tester.takeException(), isNull);
        }, () => server.client);
      },
    );

    testWidgets(
      '${platform.name}: an order found paid empties the bag it was made from',
      (tester) async {
        _useSize(tester, platform);
        final server = _Server()..order = _order(due: null);
        await http.runWithClient(() async {
          await tester.pumpWidget(
            _host(platform, const ConfirmationScreen(orderId: 7)),
          );
          await tester.pumpAndSettle();
          expect(find.text('Order confirmed'), findsOneWidget);
          expect(cart.items, isEmpty);
        }, () => server.client);
      },
    );

    testWidgets('${platform.name}: a cancelled order says so', (tester) async {
      _useSize(tester, platform);
      final server = _Server()..order = _order(status: 'CANCELLED', due: null);
      await http.runWithClient(() async {
        await tester.pumpWidget(
          _host(platform, const ConfirmationScreen(orderId: 7)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Order cancelled'), findsOneWidget);
        expect(cart.items, hasLength(1));
        expect(find.text('Order confirmed'), findsNothing);
        expect(find.textContaining('Pay now'), findsNothing);
        expect(find.text('Close'), findsOneWidget);
        // Clear of the translucent iOS bar.
        expect(
          tester.getTopLeft(find.text('Order cancelled')).dy,
          greaterThan(44),
        );
      }, () => server.client);
    });
  }
}
