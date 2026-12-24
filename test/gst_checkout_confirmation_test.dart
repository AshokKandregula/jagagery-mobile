import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/screens/checkout.dart';
import 'package:jagagery_mobile/screens/confirmation.dart';

Product _product({String price = '180'}) => Product.fromJson({
  'id': 1,
  'name': 'Sugarcane Jaggery',
  'description': '',
  'gst_rate': '5.00',
  'variants': [
    {
      'id': 1,
      'sku': 'AJ-1',
      'pack_size_grams': 500,
      'price': price,
      'mrp': '200',
      'form_display': 'Block',
      'is_active': true,
      'is_available': true,
      'available_quantity': 20,
      'current_lot': null,
    },
  ],
});

Map<String, dynamic> _orderJson({String? tax}) => {
  'id': 7,
  'code': 'VAJ-24125',
  'status': 'PAID',
  'status_display': 'To pack',
  'subtotal': '360.00',
  'discount': '0.00',
  'shipping': '49.00',
  if (tax != null) 'tax': tax,
  'total': tax == null ? '409.00' : '427.00',
  'items': [
    {
      'id': 1,
      'product_name': 'Sugarcane Jaggery',
      'variant_sku': 'AJ-1',
      'quantity': 2,
      'unit_price': '180.00',
      'line_total': '360.00',
    },
  ],
};

// The scope sits above the app (not just the home route) so a route pushed
// after payment still resolves to the platform under test, as it does on a
// real device through `defaultTargetPlatform`.
Widget _host(TargetPlatform platform, Widget child) => PlatformScope(
  platform: platform,
  child: platform == TargetPlatform.iOS
      ? CupertinoApp(home: child)
      : MaterialApp(home: child),
);

void _useSize(WidgetTester tester, TargetPlatform platform, {Size? iosSize}) {
  tester.view.physicalSize = platform == TargetPlatform.iOS
      ? iosSize ?? const Size(390, 844)
      : const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Renders the confirmation screen against a fake HTTP client that answers the
/// order request with [order]; no network or backend is involved.
Future<void> _pumpConfirmation(
  WidgetTester tester,
  TargetPlatform platform,
  Map<String, dynamic> order,
) async {
  final client = MockClient((request) async => _json(order, 200));
  await http.runWithClient(() async {
    await tester.pumpWidget(
      _host(platform, const ConfirmationScreen(orderId: 7)),
    );
    await tester.pumpAndSettle();
  }, () => client);
}

/// Signs in with a throwaway token, fills the address and walks the checkout
/// to its review stage.
Future<void> _goToReview(
  WidgetTester tester,
  TargetPlatform platform, {
  bool cashOnDelivery = false,
}) async {
  Api.authToken = 'test-token';
  await tester.pumpWidget(_host(platform, const CheckoutScreen()));

  final fields = find.byType(
    platform == TargetPlatform.iOS ? CupertinoTextField : TextField,
  );
  await tester.enterText(fields.at(0), 'Lakshmi');
  await tester.enterText(fields.at(1), '9876543210');
  await tester.enterText(fields.at(2), '1 Mill Road');
  await tester.enterText(fields.at(3), 'Anakapalli');
  await tester.enterText(fields.at(4), '531001');
  await tester.pump();
  await tester.tap(find.text('Continue to Payment'));
  await tester.pump();
  if (cashOnDelivery) {
    await tester.tap(find.text('Cash on delivery'));
    await tester.pump();
  }
  await tester.tap(find.text('Continue to Review'));
  await tester.pump();
}

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

// The test font draws every glyph as a 17px square on iOS, so a seven-character
// amount next to "Estimated total" needs more than a 390pt screen there. Rows
// with paise are checked on the 430pt iPhone size instead.
const _wideIos = Size(430, 932);

/// Walks to the review, taps Pay, and lets the order be created with the
/// given server [figures] while the payment call fails: the retry state.
Future<void> _failPayment(
  WidgetTester tester,
  TargetPlatform platform,
  Map<String, String> figures, {
  bool cashOnDelivery = false,
}) async {
  final client = MockClient((request) async {
    if (request.url.path == '/api/orders/') {
      return _json({..._orderJson(), 'status': 'PENDING', ...figures}, 201);
    }
    return _json({'detail': 'Payment could not start.'}, 503);
  });
  await http.runWithClient(() async {
    await _goToReview(tester, platform, cashOnDelivery: cashOnDelivery);
    await tester.tap(find.text(cashOnDelivery ? 'Pay ₹452' : 'Pay ₹427'));
    await tester.pumpAndSettle();
  }, () => client);
}

void main() {
  setUp(() {
    cart.clear();
    Api.baseUrlOverride = 'http://api.test';
  });
  tearDown(() {
    cart.clear();
    Api.authToken = null;
    Api.baseUrlOverride = null;
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      '${platform.name} checkout review shows the GST estimate in the totals and Pay label',
      (tester) async {
        _useSize(tester, platform);
        final p = _product();
        cart.addVariant(p, p.variants.first, quantity: 2);

        await _goToReview(tester, platform);

        // 360 subtotal + 49 shipping + 18 GST = 427.
        expect(find.text('GST (estimated)'), findsOneWidget);
        expect(find.text('₹18'), findsOneWidget);
        expect(find.text('₹427'), findsOneWidget);
        expect(find.text('Pay ₹427'), findsOneWidget);

        final shippingY = tester.getTopLeft(find.text('Shipping')).dy;
        final gstY = tester.getTopLeft(find.text('GST (estimated)')).dy;
        final totalY = tester.getTopLeft(find.text('Estimated total')).dy;
        expect(gstY, greaterThan(shippingY));
        expect(gstY, lessThan(totalY));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} cash on delivery adds its fee as a line, to the total and to the button',
      (tester) async {
        _useSize(tester, platform);
        final p = _product();
        cart.addVariant(p, p.variants.first, quantity: 2);

        await _goToReview(tester, platform, cashOnDelivery: true);

        // 360 subtotal + 49 shipping + 18 GST + 25 fee = 452.
        expect(find.text('Cash handling fee'), findsOneWidget);
        expect(find.text('₹25'), findsOneWidget);
        expect(find.text('₹452'), findsOneWidget);
        expect(find.text('Pay ₹452'), findsOneWidget);
        expect(find.textContaining('427'), findsNothing);
        final feeY = tester.getTopLeft(find.text('Cash handling fee')).dy;
        final totalY = tester.getTopLeft(find.text('Estimated total')).dy;
        expect(feeY, lessThan(totalY));

        await tester.tap(find.text('Back'));
        await tester.pump();
        await tester.tap(find.text('Credit or debit card'));
        await tester.pump();
        await tester.tap(find.text('Continue to Review'));
        await tester.pump();

        expect(find.text('Cash handling fee'), findsNothing);
        expect(find.text('₹427'), findsOneWidget);
        expect(find.text('Pay ₹427'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} a placed cash order keeps the fee on top of the server total',
      (tester) async {
        _useSize(tester, platform);
        final p = _product();
        cart.addVariant(p, p.variants.first, quantity: 2);

        await _failPayment(tester, platform, {
          'payment_method': 'COD',
          'subtotal': '360.00',
          'discount': '36.00',
          'shipping': '49.00',
          'tax': '16.20',
          'total': '389.20',
        }, cashOnDelivery: true);

        expect(find.text('Retry payment for VAJ-24125'), findsOneWidget);
        expect(find.text('Cash handling fee'), findsOneWidget);
        expect(find.text('₹25'), findsOneWidget);
        expect(find.text('₹414.20'), findsOneWidget);
        expect(find.text('₹389.20'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} checkout review shows paise when the estimate has them',
      (tester) async {
        _useSize(tester, platform, iosSize: _wideIos);
        final p = _product(price: '189');
        cart.addVariant(p, p.variants.first);

        await _goToReview(tester, platform);

        // 189 subtotal + 49 shipping + 9.45 GST = 247.45.
        expect(find.text('₹189'), findsOneWidget);
        expect(find.text('₹9.45'), findsOneWidget);
        expect(find.text('₹247.45'), findsOneWidget);
        expect(find.text('Pay ₹247.45'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} review shows only the server figures after a failed payment',
      (tester) async {
        _useSize(tester, platform);
        final p = _product();
        cart.addVariant(p, p.variants.first, quantity: 2);

        await _failPayment(tester, platform, {
          'subtotal': '360.00',
          'discount': '36.00',
          'shipping': '49.00',
          'tax': '16.20',
          'total': '389.20',
        });

        // The order exists now, so every row is what the server charged and
        // the rows add up: 360 − 36 + 49 + 16.20 = 389.20.
        expect(find.text('Retry payment for VAJ-24125'), findsOneWidget);
        expect(find.text('₹360'), findsOneWidget);
        expect(find.text('Discount'), findsOneWidget);
        expect(find.text('−₹36'), findsOneWidget);
        expect(find.text('₹49'), findsOneWidget);
        expect(find.text('GST'), findsOneWidget);
        expect(find.text('₹16.20'), findsOneWidget);
        expect(find.text('Order total'), findsOneWidget);
        expect(find.text('₹389.20'), findsOneWidget);
        expect(find.text('GST (estimated)'), findsNothing);
        expect(find.text('Estimated total'), findsNothing);
        expect(find.text('₹18'), findsNothing);
        expect(find.text('₹427'), findsNothing);

        final labels = [
          'Subtotal',
          'Discount',
          'Shipping',
          'GST',
          'Order total',
        ];
        final ys = [
          for (final label in labels) tester.getTopLeft(find.text(label)).dy,
        ];
        expect(ys, orderedEquals([...ys]..sort()));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} retry review has no Discount row without a discount and prints whole rupees plainly',
      (tester) async {
        _useSize(tester, platform);
        final p = _product();
        cart.addVariant(p, p.variants.first, quantity: 2);

        // Shipping differs from the bag preview (₹49) to show the row is the
        // server's, not the bag's.
        await _failPayment(tester, platform, {
          'subtotal': '360.00',
          'discount': '0.00',
          'shipping': '0.00',
          'tax': '18.00',
          'total': '378.00',
        });

        expect(find.text('Retry payment for VAJ-24125'), findsOneWidget);
        expect(find.text('Discount'), findsNothing);
        expect(find.text('₹360'), findsOneWidget);
        expect(find.text('Free'), findsOneWidget);
        expect(find.text('₹49'), findsNothing);
        expect(find.text('GST'), findsOneWidget);
        expect(find.text('₹18'), findsOneWidget);
        expect(find.text('₹18.00'), findsNothing);
        expect(find.text('₹378'), findsOneWidget);
        expect(find.text('GST (estimated)'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} Pay sends only items, address, coupon and payment method',
      (tester) async {
        _useSize(tester, platform, iosSize: _wideIos);
        final p = _product(price: '189');
        cart.addVariant(p, p.variants.first, quantity: 2);
        final orderBodies = <Object?>[];
        final client = MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/payments/options/') {
            return _json({'is_online_available': true}, 200);
          }
          if (request.method == 'POST' && path == '/api/orders/') {
            orderBodies.add(jsonDecode(request.body));
            return _json(_orderJson(tax: '18.00'), 201);
          }
          if (path == '/api/payments/') {
            return _json({
              'id': 3,
              'provider': 'RAZORPAY',
              'status': 'PAID',
              'checkout': null,
            }, 201);
          }
          return _json(_orderJson(tax: '18.00'), 200);
        });

        await http.runWithClient(() async {
          await _goToReview(tester, platform);
          await tester.enterText(
            find
                .byType(
                  platform == TargetPlatform.iOS
                      ? CupertinoTextField
                      : TextField,
                )
                .last,
            'WELCOME',
          );
          await tester.tap(find.textContaining('Pay ₹'));
          await tester.pumpAndSettle();
        }, () => client);

        // Exactly the pre-GST payload: no tax, rate, price or total goes out.
        expect(orderBodies, [
          {
            'items': [
              {'variant': 1, 'quantity': 2},
            ],
            'address': {
              'name': 'Lakshmi',
              'phone': '9876543210',
              'line': '1 Mill Road',
              'city': 'Anakapalli',
              'pincode': '531001',
              'state': 'Andhra Pradesh',
            },
            'coupon': 'WELCOME',
            'payment_method': 'UPI',
          },
        ]);
        expect(find.text('Order confirmed'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('${platform.name} confirmation shows the server GST amount', (
      tester,
    ) async {
      _useSize(tester, platform);
      await _pumpConfirmation(tester, platform, _orderJson(tax: '18.00'));

      expect(find.text('GST'), findsOneWidget);
      expect(find.text('₹18.00'), findsOneWidget);
      expect(find.text('₹427.00'), findsOneWidget);

      final shippingY = tester.getTopLeft(find.text('Shipping')).dy;
      final gstY = tester.getTopLeft(find.text('GST')).dy;
      final totalY = tester.getTopLeft(find.text('Total paid')).dy;
      expect(gstY, greaterThan(shippingY));
      expect(gstY, lessThan(totalY));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '${platform.name} confirmation shows ₹0.00 GST when the order has no tax',
      (tester) async {
        _useSize(tester, platform);
        await _pumpConfirmation(tester, platform, _orderJson());

        expect(find.text('GST'), findsOneWidget);
        expect(find.text('₹0.00'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
