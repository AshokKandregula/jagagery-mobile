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
import 'package:jagagery_mobile/screens/account.dart';
import 'package:jagagery_mobile/screens/order_details.dart';
import 'package:jagagery_mobile/screens/orders.dart';

import 'fake_checkout_window.dart';

Map<String, dynamic> _row(int id, {Map<String, dynamic> over = const {}}) => {
  'id': id,
  'code': 'VAJ-$id',
  'created_at': '2026-12-24T09:40:00Z',
  'status': 'SHIPPED',
  'status_display': 'Shipped',
  'payment_method': 'UPI',
  'payment_due_at': null,
  'payment_state': 'PAID',
  'payment_state_display': 'Paid',
  'amount': '427.00',
  'products': [
    {
      'name': 'Bellam Block',
      'form': 'BLOCK',
      'form_display': 'Block',
      'pack_size_grams': 500,
      'quantity': 2,
    },
  ],
  ...over,
};
final _unpaidRow = _row(
  8,
  over: {
    'status': 'PENDING',
    'status_display': 'Awaiting payment',
    'payment_due_at': '2026-12-24T10:25:00Z',
    'payment_state': 'AWAITING_PAYMENT',
    'payment_state_display': 'Not paid yet',
  },
);

Map<String, dynamic> _order({Map<String, dynamic> over = const {}}) => {
  'id': 7,
  'code': 'VAJ-7',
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
  'created_at': '2026-12-24T09:40:00Z',
  'payment_due_at': null,
  'items': [
    {
      'id': 1,
      'variant': 3,
      'product_name': 'Bellam Block',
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
  ...over,
};
const _cash = {
  'payment_state': 'DUE_ON_DELIVERY',
  'payment_state_display': 'To pay in cash on delivery',
  'amount': '414.20',
  'handling_fee': '25.00',
  'paid_at': null,
  'reference': '',
  'refunds': <Object>[],
};
const _online = {
  'payment_state': 'PAID',
  'payment_state_display': 'Paid',
  'amount': '389.20',
  'handling_fee': '0.00',
  'paid_at': '2026-12-24T09:42:00Z',
  'reference': 'pay_1',
  'refunds': [
    {
      'amount': '100.00',
      'status': 'SENT_BACK',
      'status_display': 'Sent back',
      'created_at': '2026-12-26T04:30:00Z',
    },
  ],
};
const _tooLate = {
  'can_cancel': false,
  'reasons': <Object>[],
  'refund_amount': '0.00',
  'refund_state': null,
  'refund_state_display': '',
  'cancelled_at': null,
  'cancelled_text': '',
};
final _canCancel = {
  ..._tooLate,
  'can_cancel': true,
  'refund_amount': '389.20',
  'reasons': [
    {'code': 'CHANGED_MIND', 'label': 'I changed my mind'},
    {'code': 'OTHER', 'label': 'Another reason'},
  ],
};
final _wasCancelled = {
  ..._tooLate,
  'refund_amount': '389.20',
  'refund_state': 'ON_ITS_WAY',
  'refund_state_display': 'On its way',
  'cancelled_at': '2026-12-24T19:40:00Z',
  'cancelled_text': 'Cancelled by you',
};
const _shipment = {
  'courier': 'Test Courier',
  'awb': 'TC-42',
  'status': 'IN_TRANSIT',
  'status_display': 'In transit',
  'expected_delivery': '2026-12-27',
  'events': [
    {
      'label': 'Left the mill',
      'detail': 'Anakapalli',
      'happened_at': '2026-12-25T04:30:00Z',
    },
  ],
};
const _certificate = {
  'lot': 'AJ-1',
  'pressed_on': '2026-12-01',
  'best_before': '2027-06-01',
  'mill': 'Test Mill',
  'farms': 'Test farms',
  'sulphur': 'Not detected',
  'moisture_pct': '6.5',
  'lab': 'Test Lab',
};

/// A payment window that stays open until the test closes it.
class _OpenWindow implements CheckoutWindow {
  final _result = Completer<CheckoutResult>();
  void close() => _result.complete(const CheckoutClosed(''));

  @override
  Future<CheckoutResult> open(
    RazorpayCheckout checkout, {
    required String method,
    required String orderCode,
  }) => _result.future;
}

typedef _Reply = (int, Object);

/// Answers by path and query; replies of a list are used in turn, the last stays.
class _Server {
  _Server(this.replies);
  final Map<String, List<_Reply>> replies;
  final List<String> calls = [];
  final List<String> bodies = [];

  http.Client get client => MockClient((request) async {
    final query = request.url.hasQuery ? '?${request.url.query}' : '';
    final path = '${request.url.path}$query';
    calls.add('${request.method} $path');
    if (request.method == 'POST') bodies.add(request.body);
    final waiting = replies['${request.method} $path'] ?? replies[path];
    if (waiting == null) return http.Response('{"detail": "No $path"}', 501);
    final (status, body) = waiting.length > 1
        ? waiting.removeAt(0)
        : waiting.first;
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

_Reply _page(List<Object> rows, [int? next]) =>
    (200, {'results': rows, 'next_before': next});

_Server _detailServer({
  Map<String, dynamic>? order,
  Object payment = _cash,
  Object? shipment = _shipment,
}) => _Server({
  '/api/orders/7/': [(200, order ?? _order())],
  '/api/orders/7/payment/': [(200, payment)],
  '/api/orders/7/tracking/': [
    (
      200,
      {'order': 'VAJ-7', 'status_display': 'Shipped', 'shipment': shipment},
    ),
  ],
  '/api/orders/7/cancellation/': [(200, _tooLate)],
  '/api/batches/AJ-1/certificate/': [
    (404, {'detail': 'This lot has no cleared certificate.'}),
    (200, _certificate),
  ],
});

Future<void> _show(
  WidgetTester tester,
  TargetPlatform platform,
  Widget screen,
) async {
  tester.view.physicalSize = platform == TargetPlatform.iOS
      ? const Size(390, 844)
      : const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    PlatformScope(
      platform: platform,
      child: platform == TargetPlatform.iOS
          ? CupertinoApp(home: screen)
          : MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );

void main() {
  setUp(() {
    Api.baseUrlOverride = 'http://api.test';
    Api.authToken = 'test-token';
    cart.clear();
  });
  tearDown(() {
    cart.clear();
    Api.baseUrlOverride = null;
    Api.authToken = null;
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    final name = platform.name;

    testWidgets('$name: the account leads to the orders', (tester) async {
      final server = _Server({
        '/api/order-history/': [
          _page([_row(7)]),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const AccountScreen());
        await _tap(tester, find.text('Your orders'));
        expect(find.text('VAJ-7'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: a row shows date, products, amount and status', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          _page([_row(7)]),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        for (final text in [
          'VAJ-7',
          '24 Dec 2026, 3:10 pm',
          'Bellam Block · Block 500g\u00a0×\u00a02',
          '₹427.00',
          'Shipped',
          'Paid',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.textContaining('Pay now'), findsNothing);
        expect(find.text('Show older orders'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: older orders follow, also after a failed try', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          _page([_unpaidRow], 8),
        ],
        '/api/order-history/?before=8': [
          (500, {'detail': 'Server is down.'}),
          _page([_row(7)]),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        await _tap(tester, find.text('Show older orders'));
        expect(find.text('Server is down.'), findsOneWidget);
        expect(find.text('VAJ-8'), findsOneWidget);
        await _tap(tester, find.text('Show older orders'));
        expect(find.text('Server is down.'), findsNothing);
        expect(find.text('VAJ-8'), findsOneWidget);
        expect(find.text('VAJ-7'), findsOneWidget);
        expect(find.text('Show older orders'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: an unpaid order is paid from the list', (tester) async {
      final window = FakeCheckoutWindow.closed('Declined.');
      final server = _Server({
        '/api/order-history/': [
          _page([_unpaidRow]),
        ],
        '/api/payments/': [
          (
            201,
            {
              'id': 3,
              'provider': 'RAZORPAY',
              'status': 'PENDING',
              'checkout': {
                'key_id': 'test-key-id',
                'razorpay_order_id': 'order_1',
                'amount_paise': 42700,
                'currency': 'INR',
              },
            },
          ),
        ],
        '/api/payments/3/confirm/': [
          (200, {'id': 3, 'provider': 'RAZORPAY', 'status': 'PAID'}),
        ],
        '/api/orders/8/': [
          (
            200,
            _order(over: {'id': 8, 'code': 'VAJ-8', 'payment_method': 'UPI'}),
          ),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, OrdersScreen(window: window));
        expect(find.text('Not paid yet'), findsOneWidget);
        await _tap(tester, find.text('Pay now · ₹427.00'));
        expect(find.textContaining('Declined.'), findsOneWidget);
        window.ending = FakeCheckoutWindow.paid().ending;
        await _tap(tester, find.text('Pay now · ₹427.00'));
        expect(find.text('Order confirmed'), findsOneWidget);
        expect(window.opened.last.method, 'UPI');

        // Going back must not offer to pay the same order again.
        server.replies['/api/order-history/?before=9'] = [
          _page([_row(8)]),
        ];
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('Your orders'), findsOneWidget);
        expect(find.textContaining('Pay now'), findsNothing);
      }, () => server.client);
    });

    testWidgets(
      '$name: money a bank holds after a try is not asked for again',
      (tester) async {
        final held = {
          ..._unpaidRow,
          'payment_state': 'CHECKING_PAYMENT',
          'payment_state_display': 'Your payment is being checked',
        };
        final server = _Server({
          '/api/order-history/': [
            _page([_unpaidRow, _row(7)]),
          ],
          '/api/order-history/?before=9': [
            _page([held, _row(7)]),
          ],
          '/api/orders/8/': [
            (200, _order(over: {'id': 8, 'payment_method': 'UPI'})),
          ],
          '/api/payments/': [
            (200, {'id': 3, 'provider': 'RAZORPAY', 'status': 'PENDING'}),
          ],
        });
        await http.runWithClient(() async {
          await _show(tester, platform, const OrdersScreen());
          await _tap(tester, find.text('Pay now · ₹427.00'));
          expect(
            find.textContaining('Your bank has not confirmed'),
            findsOneWidget,
          );
          expect(find.text('Your payment is being checked'), findsOneWidget);
          expect(find.textContaining('Pay now'), findsNothing);
          expect(find.text('VAJ-7'), findsOneWidget);
        }, () => server.client);
      },
    );

    testWidgets('$name: details stop offering payment when it is too late', (
      tester,
    ) async {
      final server = _detailServer();
      server.replies['/api/orders/7/payment/'] = [
        (
          200,
          {
            ..._online,
            'payment_state': 'AWAITING_PAYMENT',
            'payment_state_display': 'Not paid yet',
          },
        ),
        (
          200,
          {
            ..._online,
            'payment_state': 'PAYMENT_EXPIRED',
            'payment_state_display': 'The time to pay has passed',
          },
        ),
      ];
      server.replies['/api/payments/'] = [
        (400, {'detail': 'This order can no longer be paid.'}),
      ];
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _tap(tester, find.textContaining('Pay now'));
        expect(find.text('This order can no longer be paid.'), findsOneWidget);
        expect(find.textContaining('Pay now'), findsNothing);
        await _scrollTo(tester, 'The time to pay has passed');
      }, () => server.client);
    });

    testWidgets('$name: cancelling wants a reason and shows the refund', (
      tester,
    ) async {
      final placed = _order(
        over: {'status': 'PENDING', 'status_display': 'To pack'},
      );
      final server = _detailServer(payment: _online, shipment: null);
      server.replies.addAll({
        '/api/orders/7/': [
          (200, placed),
          (
            200,
            {...placed, 'status': 'CANCELLED', 'status_display': 'Cancelled'},
          ),
        ],
        '/api/orders/7/cancellation/': [
          (200, _canCancel),
          (200, _wasCancelled),
        ],
        'POST /api/orders/7/cancellation/': [(200, _wasCancelled)],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _scrollTo(tester, 'Cancel order');
        await _tap(tester, find.text('Cancel order'));
        expect(
          find.text('₹389.20 goes back to the way you paid.'),
          findsOneWidget,
        );
        await _tap(tester, find.text('Yes, cancel the order'));
        expect(server.bodies, isEmpty, reason: 'no reason was chosen yet');
        await _tap(tester, find.text('Another reason'));
        await _tap(tester, find.text('Yes, cancel the order'));
        expect(server.bodies, ['{"reason":"OTHER"}']);
        expect(
          find.text('Cancelled by you on 25 Dec 2026, 1:10 am.'),
          findsOneWidget,
        );
        expect(find.text('Refund: ₹389.20 · On its way'), findsOneWidget);
        expect(find.text('Cancel this order'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: a refused cancel says why and how to get help', (
      tester,
    ) async {
      final server = _detailServer(payment: _online);
      server.replies.addAll({
        '/api/orders/7/': [
          (200, _order(over: {'status': 'PENDING'})),
          (200, _order(over: {'status': 'PACKED', 'status_display': 'Packed'})),
        ],
        '/api/orders/7/cancellation/': [
          (200, {..._canCancel, 'refund_amount': '0.00'}),
          (200, _tooLate),
        ],
        'POST /api/orders/7/cancellation/': [
          (400, {'detail': 'This order is packed.'}),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _scrollTo(tester, 'Cancel order');
        await _tap(tester, find.text('Cancel order'));
        expect(find.text('There is nothing to refund.'), findsOneWidget);
        await _tap(tester, find.text('Keep the order'));
        await _tap(tester, find.text('Cancel order'));
        await _tap(tester, find.text('I changed my mind'));
        await _tap(tester, find.text('Yes, cancel the order'));
        expect(find.text('This order is packed.'), findsOneWidget);
        await _scrollTo(tester, 'Need to cancel?');
        expect(
          find.textContaining('give your order number VAJ-7'),
          findsOneWidget,
        );
        expect(find.text('Cancel order'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: a cancel whose answer was lost shows no failure', (
      tester,
    ) async {
      final server = _detailServer(payment: _online);
      server.replies.addAll({
        '/api/orders/7/': [
          (200, _order(over: {'status': 'PENDING'})),
          (200, _order(over: {'status': 'CANCELLED'})),
        ],
        '/api/orders/7/cancellation/': [
          (200, _canCancel),
          (200, _wasCancelled),
        ],
        'POST /api/orders/7/cancellation/': [
          (504, {'detail': 'We could not reach the shop.'}),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _scrollTo(tester, 'Cancel order');
        await _tap(tester, find.text('Cancel order'));
        await _tap(tester, find.text('Another reason'));
        await _tap(tester, find.text('Yes, cancel the order'));
        expect(find.text('Refund: ₹389.20 · On its way'), findsOneWidget);
        expect(find.text('We could not reach the shop.'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: signing in again takes the old message away', (
      tester,
    ) async {
      final server = _detailServer(payment: _online);
      final refused = (401, {'detail': 'Invalid token.'});
      server.replies.addAll({
        '/api/orders/7/': [
          (200, _order(over: {'status': 'PENDING'})),
          refused,
          (200, _order(over: {'status': 'PENDING'})),
        ],
        '/api/orders/7/cancellation/': [(200, _canCancel)],
        'POST /api/orders/7/cancellation/': [refused],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _scrollTo(tester, 'Cancel order');
        await _tap(tester, find.text('Cancel order'));
        await _tap(tester, find.text('Another reason'));
        await _tap(tester, find.text('Yes, cancel the order'));
        await _tap(tester, find.text('Sign in with phone'));
        Api.authToken = 'test-token';
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('VAJ-7'), findsOneWidget);
        expect(find.textContaining('Please sign in'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: a payment locks the switch to cash and the cancel', (
      tester,
    ) async {
      final server = _detailServer(
        payment: {
          ..._online,
          'payment_state': 'AWAITING_PAYMENT',
          'payment_state_display': 'Not paid yet',
          'cash_on_delivery_amount': '414.20',
        },
      );
      final window = _OpenWindow();
      server.replies.addAll({
        '/api/orders/7/cancellation/': [(200, _canCancel)],
        '/api/payments/': [
          (
            200,
            {
              'id': 3,
              'provider': 'RAZORPAY',
              'status': 'PENDING',
              'checkout': {
                'key_id': 'test-key-id',
                'razorpay_order_id': 'order_1',
                'amount_paise': 38920,
                'currency': 'INR',
              },
            },
          ),
        ],
      });
      await http.runWithClient(() async {
        await _show(
          tester,
          platform,
          OrderDetailsScreen(orderId: 7, window: window),
        );
        await _tap(tester, find.textContaining('Pay now'));
        await _tap(tester, find.textContaining('Pay cash on delivery'));
        await _scrollTo(tester, 'Cancel order');
        await _tap(tester, find.text('Cancel order'));
        expect(find.text('Yes, cancel the order'), findsNothing);
        expect(
          server.calls.where((call) => call.contains('cash-on-delivery')),
          isEmpty,
        );
        window.close();
        await tester.pumpAndSettle();
      }, () => server.client);
    });

    testWidgets('$name: a cancelled order is never shown as live', (
      tester,
    ) async {
      final server = _detailServer(payment: _online);
      server.replies.addAll({
        '/api/orders/7/': [
          (200, _order(over: {'status': 'PENDING'})),
          (500, {'detail': 'Server is down.'}),
        ],
        '/api/orders/7/cancellation/': [(200, _canCancel)],
        'POST /api/orders/7/cancellation/': [(200, _wasCancelled)],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _scrollTo(tester, 'Cancel order');
        await _tap(tester, find.text('Cancel order'));
        await _tap(tester, find.text('Another reason'));
        await _tap(tester, find.text('Yes, cancel the order'));
        expect(find.text('Server is down.'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('Cancel this order'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: an unpaid order becomes cash on delivery', (
      tester,
    ) async {
      final server = _detailServer();
      final online = _order(
        over: {'status': 'PENDING', 'payment_method': 'UPI'},
      );
      server.replies.addAll({
        '/api/orders/7/': [(200, online), (200, online), (200, _order())],

        '/api/orders/7/payment/': [
          (
            200,
            {
              ..._online,
              'payment_state': 'AWAITING_PAYMENT',
              'payment_state_display': 'Not paid yet',
              'cash_on_delivery_amount': '414.20',
            },
          ),
          (200, _cash),
        ],
        '/api/orders/7/cash-on-delivery/': [
          (400, {'detail': 'Try again in a minute.'}),
          (200, _cash),
        ],
      });
      // The first try is refused and the order is read again, still unpaid.
      server.replies['/api/orders/7/payment/']!.insert(
        0,
        server.replies['/api/orders/7/payment/']!.first,
      );
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        final inCash = find.text('Pay cash on delivery instead · ₹414.20');
        await _tap(tester, inCash);
        expect(find.text('Try again in a minute.'), findsOneWidget);
        await _tap(tester, inCash);
        expect(find.text('Try again in a minute.'), findsNothing);
        expect(find.textContaining('Pay now'), findsNothing);
        await _scrollTo(tester, 'To pay in cash on delivery');
      }, () => server.client);
    });

    testWidgets('$name: a payment being checked cannot be paid again', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          _page([
            {
              ..._unpaidRow,
              'payment_state': 'CHECKING_PAYMENT',
              'payment_state_display': 'Your payment is being checked',
            },
          ]),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        expect(find.text('Your payment is being checked'), findsOneWidget);
        expect(find.textContaining('Pay now'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: no orders, a failed load and its retry', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          (500, {'detail': 'Server is down.'}),
          _page([]),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        expect(find.text('Server is down.'), findsOneWidget);
        expect(find.text('No orders yet.'), findsNothing);
        await _tap(tester, find.text('Try again'));
        expect(find.text('No orders yet.'), findsOneWidget);
        expect(
          find.text('Choose your jaggery in the Shop tab.'),
          findsOneWidget,
        );
      }, () => server.client);
    });

    testWidgets('$name: a lost sign-in leads to the sign-in form', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          (401, {'detail': 'Invalid token.'}),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        expect(find.text('Sign in to see your orders.'), findsOneWidget);
        await _tap(tester, find.text('Sign in with phone'));
        expect(find.text('Password-free sign in'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: another customer never sees the orders before', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          _page([_unpaidRow], 8),
          (500, {'detail': 'Server is down.'}),
        ],
        '/api/order-history/?before=8': [
          (401, {'detail': 'Invalid token.'}),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        await _tap(tester, find.text('Show older orders'));
        expect(find.text('Sign in to see your orders.'), findsOneWidget);
        await _tap(tester, find.text('Sign in with phone'));
        Api.authToken = 'another-customer';
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('Server is down.'), findsOneWidget);
        expect(find.text('VAJ-8'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: a sign-in changed in the details empties the list', (
      tester,
    ) async {
      final refused = [
        (401, {'detail': 'Invalid token.'}),
      ];
      final server = _Server({
        '/api/order-history/': [
          _page([_row(7)]),
          (500, {'detail': 'Server is down.'}),
        ],
        '/api/orders/7/': refused,
        '/api/orders/7/payment/': refused,
        '/api/orders/7/tracking/': refused,
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        await _tap(tester, find.text('See details'));
        expect(find.text('Sign in to see your orders.'), findsOneWidget);
        Api.authToken = 'another-customer';
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('VAJ-7'), findsNothing);
        expect(find.text('Server is down.'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: a paid order is never called failed', (tester) async {
      final server = _Server({
        '/api/order-history/': [
          _page([_unpaidRow]),
        ],
        '/api/order-history/?before=9': [
          (200, {'results': 'nonsense'}),
        ],
        '/api/orders/8/': [
          (200, _order(over: {'id': 8, 'payment_method': 'UPI'})),
        ],
        '/api/payments/': [
          (200, {'id': 3, 'provider': 'RAZORPAY', 'status': 'PAID'}),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        await _tap(tester, find.text('Pay now · ₹427.00'));
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('VAJ-8'), findsOneWidget);
        expect(find.textContaining('could not start'), findsNothing);
        expect(tester.takeException(), isNull);
      }, () => server.client);
    });

    testWidgets('$name: a payment refused for the sign-in asks for a new one', (
      tester,
    ) async {
      final refused = [
        (401, {'detail': 'Invalid token.'}),
      ];
      final server = _Server({
        '/api/order-history/': [
          _page([_unpaidRow]),
        ],
        '/api/orders/8/': refused,
        '/api/order-history/?before=9': refused,
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        await _tap(tester, find.text('Pay now · ₹427.00'));
        expect(find.text('Sign in to see your orders.'), findsOneWidget);
        expect(find.text('VAJ-8'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: the list is current after looking at the details', (
      tester,
    ) async {
      final server = _detailServer();
      server.replies['/api/order-history/'] = [
        _page([
          {..._unpaidRow, 'id': 7, 'code': 'VAJ-7'},
        ]),
      ];
      server.replies['/api/order-history/?before=8'] = [
        _page([_row(7)]),
      ];
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        expect(find.text('Not paid yet'), findsOneWidget);
        await _tap(tester, find.text('See details'));
        expect(find.text('Order details'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('Not paid yet'), findsNothing);
        expect(find.text('Paid'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: an answer nobody can read is a failed load', (
      tester,
    ) async {
      final server = _Server({
        '/api/order-history/': [
          (200, {'results': 'nonsense'}),
        ],
      });
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        expect(find.text('Could not load your orders.'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: signed out, nothing is asked of the server', (
      tester,
    ) async {
      Api.authToken = null;
      final server = _Server({});
      await http.runWithClient(() async {
        await _show(tester, platform, const OrdersScreen());
        expect(find.text('Sign in to see your orders.'), findsOneWidget);
        await _show(
          tester,
          platform,
          const OrderDetailsScreen(key: ValueKey('details'), orderId: 7),
        );
        expect(find.text('Sign in to see your orders.'), findsOneWidget);
        expect(server.calls, isEmpty);
      }, () => server.client);
    });

    testWidgets('$name: the details show every fact of a cash order', (
      tester,
    ) async {
      final server = _detailServer();
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        for (final text in [
          'Placed 24 Dec 2026, 3:10 pm',
          'Delivered',
          'Bellam Block',
          'Block 500g · 2 × ₹180.00',
          'GST 5.00%: ₹16.20',
          'Lot AJ-1',
          'Discount (HARVEST10)',
          '−₹36.00',
          'Cash on delivery fee',
          '₹25.00',
          '₹414.20',
          'Cash on delivery',
          'To pay in cash on delivery',
          'Test Customer',
          '+919000000001',
          '1 Test Street, Testpur, Andhra Pradesh 531001',
          'Test Courier',
          'TC-42',
          'In transit',
          '27 Dec 2026',
          'Left the mill',
          '25 Dec 2026, 10:00 am',
        ]) {
          await _scrollTo(tester, text);
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.textContaining('Pay now'), findsNothing);
        expect(find.text('Reference'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: an online payment shows reference and refund', (
      tester,
    ) async {
      final server = _detailServer(
        order: _order(
          over: {
            'payment_method': 'UPI',
            'discount': '0.00',
            'coupon_code': '',
          },
        ),
        payment: _online,
        shipment: null,
      );
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        for (final text in [
          '24 Dec 2026, 3:12 pm',
          'pay_1',
          '₹100.00 · Sent back',
          'Not shipped yet. Tracking begins after packing.',
        ]) {
          await _scrollTo(tester, text);
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.textContaining('Discount'), findsNothing);
        expect(find.text('Cash on delivery fee'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: the certificate opens, or says why it cannot', (
      tester,
    ) async {
      final server = _detailServer();
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _tap(tester, find.text('See certificate'));
        expect(
          find.text('This lot has no cleared certificate.'),
          findsOneWidget,
        );
        await _tap(tester, find.text('See certificate'));
        expect(find.text('Test Mill'), findsOneWidget);
        expect(find.text('6.5%'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: the certificate leaves out what its report lacks', (
      tester,
    ) async {
      final server = _detailServer();
      server.replies['/api/batches/AJ-1/certificate/'] = [
        (200, {..._certificate, 'farms': '', 'moisture_pct': '', 'lab': ''}),
      ];
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _tap(tester, find.text('See certificate'));
        expect(find.text('Test Mill'), findsOneWidget);
        for (final label in ['Farms', 'Moisture', '%', 'Lab']) {
          expect(find.text(label), findsNothing);
        }
      }, () => server.client);
    });

    testWidgets('$name: a cancelled order has no steps and no payment', (
      tester,
    ) async {
      final server = _detailServer(
        order: _order(
          over: {'status': 'CANCELLED', 'status_display': 'Cancelled'},
        ),
        payment: {
          ..._cash,
          'payment_state': 'NOT_PAID',
          'payment_state_display': 'Not paid',
        },
      );
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        expect(find.text('This order was cancelled.'), findsOneWidget);
        expect(find.text('Packed'), findsNothing);
        expect(find.textContaining('Pay now'), findsNothing);
      }, () => server.client);
    });

    testWidgets('$name: one failed part is a failed load, with a retry', (
      tester,
    ) async {
      final server = _detailServer();
      server.replies['/api/orders/7/payment/'] = [
        (500, {'detail': 'Server is down.'}),
        (200, _cash),
      ];
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        expect(find.text('Server is down.'), findsOneWidget);
        expect(find.text('Test Customer'), findsNothing);
        await _tap(tester, find.text('Try again'));
        expect(find.text('Placed 24 Dec 2026, 3:10 pm'), findsOneWidget);
      }, () => server.client);
    });

    testWidgets('$name: an unpaid order can be paid from its details', (
      tester,
    ) async {
      final server = _detailServer(
        payment: {
          ..._online,
          'payment_state': 'AWAITING_PAYMENT',
          'payment_state_display': 'Not paid yet',
        },
      );
      server.replies['/api/payments/'] = [
        (200, {'id': 3, 'provider': 'RAZORPAY', 'status': 'PAID'}),
      ];
      await http.runWithClient(() async {
        await _show(tester, platform, const OrderDetailsScreen(orderId: 7));
        await _tap(tester, find.text('Pay now · ₹389.20'));
        expect(find.text('Order confirmed'), findsOneWidget);

        server.replies['/api/orders/7/payment/'] = [(200, _online)];
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('Order details'), findsOneWidget);
        expect(find.textContaining('Pay now'), findsNothing);
      }, () => server.client);
    });
  }
}
