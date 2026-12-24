import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/screens/order_details.dart';
import 'package:jagagery_mobile/screens/orders.dart';
import 'package:jagagery_mobile/theme.dart';

// Reference images of the order screens. Made on Linux:
//   flutter test --update-goldens test/goldens

const _replies = {
  '/api/order-history/': {
    'next_before': 7,
    'results': [
      {
        'id': 8,
        'code': 'VAJ-24126',
        'created_at': '2026-12-24T09:40:00Z',
        'status_display': 'Awaiting payment',
        'payment_method': 'UPI',
        'payment_state': 'AWAITING_PAYMENT',
        'payment_state_display': 'Not paid yet',
        'amount': '427.00',
        'products': [
          {
            'name': 'Anakapalli Bellam Block',
            'form_display': 'Block',
            'pack_size_grams': 500,
            'quantity': 2,
          },
        ],
      },
      {
        'id': 7,
        'code': 'VAJ-24125',
        'created_at': '2026-12-20T09:40:00Z',
        'status_display': 'Shipped',
        'payment_method': 'COD',
        'payment_state': 'DUE_ON_DELIVERY',
        'payment_state_display': 'To pay in cash on delivery',
        'amount': '414.20',
        'products': [
          {
            'name': 'Slow-set festival jaggery with a long name',
            'form_display': 'Powder',
            'pack_size_grams': 400,
            'quantity': 1,
          },
        ],
      },
    ],
  },
  '/api/orders/7/': {
    'id': 7,
    'code': 'VAJ-24125',
    'status': 'SHIPPED',
    'status_display': 'Shipped',
    'payment_method': 'COD',
    'ship_name': 'Test Customer',
    'ship_phone': '+919000000001',
    'ship_line': '1 Test Street',
    'ship_city': 'Testpur',
    'ship_pincode': '531001',
    'ship_state': 'Andhra Pradesh',
    'subtotal': '360.00',
    'discount': '36.00',
    'shipping': '49.00',
    'tax': '16.20',
    'total': '389.20',
    'coupon_code': 'HARVEST10',
    'created_at': '2026-12-20T09:40:00Z',
    'items': [
      {
        'id': 1,
        'variant': 3,
        'product_name': 'Anakapalli Bellam Block',
        'form': 'BLOCK',
        'pack_size_grams': 500,
        'lot_code': 'AJ-1',
        'quantity': 2,
        'unit_price': '180.00',
        'line_total': '360.00',
        'tax_rate': '5.00',
        'tax_amount': '16.20',
      },
    ],
  },
  '/api/orders/7/payment/': {
    'payment_state': 'DUE_ON_DELIVERY',
    'payment_state_display': 'To pay in cash on delivery',
    'amount': '414.20',
    'handling_fee': '25.00',
    'paid_at': null,
    'reference': '',
    'refunds': <Object>[],
  },
  '/api/orders/7/cancellation/': {
    'can_cancel': false,
    'reasons': <Object>[],
    'refund_amount': '0.00',
    'refund_state': null,
    'refund_state_display': '',
    'cancelled_at': null,
    'cancelled_text': '',
  },
  '/api/orders/7/tracking/': {
    'order': 'VAJ-24125',
    'status_display': 'Shipped',
    'shipment': {
      'courier': 'Test Courier',
      'awb': 'TC-42',
      'status_display': 'In transit',
      'expected_delivery': '2026-12-27',
      'events': [
        {
          'label': 'Left the mill',
          'detail': 'Anakapalli',
          'happened_at': '2026-12-21T04:30:00Z',
        },
      ],
    },
  },
};

/// An unpaid order: it can be paid, switched to cash or cancelled.
final Map<String, Object> _unpaid = {
  '/api/orders/8/': {
    ..._replies['/api/orders/7/']!,
    'id': 8,
    'code': 'VAJ-24126',
    'status': 'PENDING',
    'status_display': 'Awaiting payment',
    'payment_method': 'UPI',
  },
  '/api/orders/8/payment/': {
    ..._replies['/api/orders/7/payment/']!,
    'payment_state': 'AWAITING_PAYMENT',
    'payment_state_display': 'Not paid yet',
    'amount': '389.20',
    'handling_fee': '0.00',
    'cash_on_delivery_amount': '414.20',
  },
  '/api/orders/8/tracking/': {
    'order': 'VAJ-24126',
    'status_display': 'Awaiting payment',
    'shipment': null,
  },
  '/api/orders/8/cancellation/': {
    ..._replies['/api/orders/7/cancellation/']!,
    'can_cancel': true,
    'reasons': [
      {'code': 'CHANGED_MIND', 'label': 'I changed my mind'},
      {'code': 'ORDERED_BY_MISTAKE', 'label': 'I ordered by mistake'},
      {
        'code': 'WRONG_DETAILS',
        'label': 'The address or phone number is wrong',
      },
      {'code': 'TOO_SLOW', 'label': 'It takes too long'},
      {'code': 'OTHER', 'label': 'Another reason'},
    ],
  },
};

// Tall enough to show a whole screen without scrolling.
const _phones = {
  TargetPlatform.android: Size(412, 1500),
  TargetPlatform.iOS: Size(390, 1500),
};

void main() {
  setUp(() {
    Api.baseUrlOverride = 'http://api.test';
    Api.authToken = 'test-token';
  });
  tearDown(() {
    Api.baseUrlOverride = null;
    Api.authToken = null;
  });

  for (final MapEntry(key: platform, value: size) in _phones.entries) {
    for (final (name, screen) in [
      ('orders', const OrdersScreen()),
      ('order-details', const OrderDetailsScreen(orderId: 7)),
      ('order-cancel', const OrderDetailsScreen(orderId: 8)),
    ]) {
      testWidgets('${platform.name} $name matches its reference', (
        tester,
      ) async {
        tester.view.physicalSize = name == 'order-cancel'
            ? Size(size.width, 2300)
            : size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final scoped = PlatformScope(platform: platform, child: screen);
        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              platform == TargetPlatform.iOS
                  ? CupertinoApp(
                      debugShowCheckedModeBanner: false,
                      theme: const CupertinoThemeData(primaryColor: kJaggery),
                      home: scoped,
                    )
                  : MaterialApp(
                      debugShowCheckedModeBanner: false,
                      theme: ThemeData(
                        colorScheme: ColorScheme.fromSeed(seedColor: kJaggery),
                      ),
                      home: scoped,
                    ),
            );
            await tester.pumpAndSettle();
            if (name == 'order-cancel') {
              await tester.tap(find.text('Cancel order'));
              await tester.pumpAndSettle();
              await tester.tap(find.text('It takes too long'));
              await tester.pumpAndSettle();
            }
          },
          () => MockClient(
            (request) async => http.Response(
              jsonEncode(
                _replies[request.url.path] ?? _unpaid[request.url.path],
              ),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byWidget(screen),
          matchesGoldenFile('references/${platform.name}-$name.png'),
        );
      });
    }
  }
}
