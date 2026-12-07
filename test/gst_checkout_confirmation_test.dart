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

Product _product() => Product.fromJson({
  'id': 1,
  'name': 'Sugarcane Jaggery',
  'description': '',
  'gst_rate': '5.00',
  'variants': [
    {
      'id': 1,
      'sku': 'AJ-1',
      'pack_size_grams': 500,
      'price': '180',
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

Widget _host(TargetPlatform platform, Widget child) {
  if (platform == TargetPlatform.iOS) {
    return CupertinoApp(
      home: PlatformScope(platform: platform, child: child),
    );
  }
  return MaterialApp(
    home: PlatformScope(platform: platform, child: child),
  );
}

void _useSize(WidgetTester tester, TargetPlatform platform) {
  tester.view.physicalSize = platform == TargetPlatform.iOS
      ? const Size(390, 844)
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
  final client = MockClient(
    (request) async => http.Response(
      jsonEncode(order),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ),
  );
  await http.runWithClient(() async {
    await tester.pumpWidget(
      _host(platform, const ConfirmationScreen(orderId: 7)),
    );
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
      '${platform.name} checkout review shows the GST estimate and pays it',
      (tester) async {
        _useSize(tester, platform);
        Api.authToken = 'test-token';
        final p = _product();
        cart.addVariant(p, p.variants.first, quantity: 2);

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
        await tester.tap(find.text('Continue to Review'));
        await tester.pump();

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
