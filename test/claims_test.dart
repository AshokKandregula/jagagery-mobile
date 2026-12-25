import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/app.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/screens/account_revamp.dart';
import 'package:jagagery_mobile/screens/confirmation.dart';
import 'package:jagagery_mobile/screens/detail.dart';

// No screen may claim what the shop's data does not back: no review feature
// exists, and lab facts and licences belong to a lot's report.

const _testedLot = {
  'code': 'AJ-114',
  'remaining_kg': '310.00',
  'pressed_kg': '1240.00',
  'sulphur': 'Not detected',
  'moisture_pct': '4.1',
};
final _untestedLot = {..._testedLot, 'sulphur': null, 'moisture_pct': null};

const _reviewCases = {
  'a sample rating': {'rating': '4.9', 'review_count': 84},
  'no reviews': {'rating': '0.0', 'review_count': 0},
};

Product _product({
  Map<String, dynamic> lot = _testedLot,
  Map<String, dynamic> reviews = const {'rating': '4.9', 'review_count': 84},
  List<String> useCases = const [],
}) => Product.fromJson({
  'id': 2,
  'name': 'Bellam Block',
  'subtitle': 'Set in wooden moulds',
  'description': 'A block of jaggery.',
  ...reviews,
  'use_cases': useCases,
  'is_available': true,
  'current_lot': lot,
  'variants': [
    {
      'id': 3,
      'sku': 'BLK-500',
      'pack_size_grams': 500,
      'price': '180.00',
      'mrp': '210.00',
      'form_display': 'Block',
      'is_active': true,
      'is_available': true,
      'available_quantity': 12,
      'current_lot': lot,
    },
    {
      'id': 4,
      'sku': 'BLK-1000',
      'pack_size_grams': 1000,
      'price': '340.00',
      'mrp': '390.00',
      'form_display': 'Block',
      'is_active': true,
      'is_available': true,
      'available_quantity': 12,
      'current_lot': lot,
    },
  ],
});

const _order = {
  'id': 7,
  'code': 'VAJ-0007',
  'status': 'PAID',
  'subtotal': '180.00',
  'discount': '0.00',
  'shipping': '49.00',
  'tax': '9.00',
  'total': '238.00',
  'items': [
    {
      'id': 1,
      'product_name': 'Bellam Block',
      'quantity': 1,
      'unit_price': '180.00',
      'line_total': '180.00',
      'lot_code': 'AJ-114',
    },
  ],
};

const _certificate = {
  'lot': 'AJ-114',
  'mill': 'Test Mill',
  'farms': 'Test Farm',
  'sulphur': 'Not detected',
  // The certificate endpoint sends a number, not text.
  'moisture_pct': 4.1,
  'lab': 'Test Lab',
  'fssai_licence': '11111111111111',
  'production_log': <Object>[],
};

/// Tall enough to build the whole of a scrolling screen.
Future<void> _show(
  WidgetTester tester,
  TargetPlatform platform,
  Widget app,
) async {
  tester.view.physicalSize = platform == TargetPlatform.iOS
      ? const Size(390, 2400)
      : const Size(412, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Widget _host(TargetPlatform platform, Widget child) => PlatformScope(
  platform: platform,
  child: platform == TargetPlatform.iOS
      ? CupertinoApp(home: child)
      : MaterialApp(home: child),
);

Future<void> _showHome(
  WidgetTester tester,
  TargetPlatform platform,
  Product product, {
  String fssaiLicence = '',
}) => _show(
  tester,
  platform,
  AnakapalliApp(
    platform: platform,
    productLoader: () async => [product],
    fssaiLicence: fssaiLicence,
  ),
);

Future<void> _showDetail(
  WidgetTester tester,
  TargetPlatform platform,
  Product product,
) => _show(
  tester,
  platform,
  _host(
    platform,
    ProductDetailScreen(productId: product.id, initialProduct: product),
  ),
);

/// Opens a paid order whose lot answers the certificate request with
/// [certificate], or with the server's 404 when there is none.
Future<void> _showConfirmation(
  WidgetTester tester,
  TargetPlatform platform,
  Map<String, dynamic>? certificate,
) {
  http.Response json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  final client = MockClient((request) async {
    if (!request.url.path.endsWith('/certificate/')) return json(_order, 200);
    return certificate == null
        ? json({'detail': 'This lot has no cleared certificate.'}, 404)
        : json(certificate, 200);
  });
  return http.runWithClient(
    () => _show(
      tester,
      platform,
      _host(platform, const ConfirmationScreen(orderId: 7)),
    ),
    () => client,
  );
}

Finder _text(String pattern) =>
    find.textContaining(RegExp(pattern, caseSensitive: false));

void main() {
  setUp(cart.clear);

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    final name = platform.name;

    for (final MapEntry(key: label, value: reviews) in _reviewCases.entries) {
      testWidgets('$name catalog shows no rating for $label', (tester) async {
        await _showHome(tester, platform, _product(reviews: reviews));

        expect(find.text('Bellam Block'), findsOneWidget);
        expect(_text('★'), findsNothing);
      });

      testWidgets('$name product page shows no rating for $label', (
        tester,
      ) async {
        await _showDetail(tester, platform, _product(reviews: reviews));

        expect(find.text('Bellam Block'), findsOneWidget);
        expect(_text('★|review'), findsNothing);
      });
    }

    testWidgets('$name product page invents no uses for a product', (
      tester,
    ) async {
      await _showDetail(tester, platform, _product());

      expect(find.text('Choose a pack'), findsOneWidget);
      expect(_text('good for|chai|cooking|daily use'), findsNothing);
    });

    testWidgets('$name product page shows the uses a product has', (
      tester,
    ) async {
      await _showDetail(tester, platform, _product(useCases: ['Sweets']));

      expect(find.text('Good for'), findsOneWidget);
      expect(find.text('Sweets'), findsOneWidget);
    });

    testWidgets('$name account promises no certificate', (tester) async {
      Api.authToken = 'test-token';
      addTearDown(() => Api.authToken = null);
      await _show(tester, platform, _host(platform, const AccountScreen()));

      expect(find.text('You are signed in'), findsOneWidget);
      expect(_text('certificate'), findsNothing);
    });

    testWidgets('$name catalog makes no lab or testing claim', (tester) async {
      await _showHome(tester, platform, _product(lot: _untestedLot));

      expect(_text('Lot AJ-114 is open'), findsOneWidget);
      expect(_text(r'\blab\b|tested'), findsNothing);
      expect(find.byIcon(Icons.verified_outlined), findsNothing);
    });

    testWidgets('$name catalog of a build without the setting mentions no '
        'licence', (tester) async {
      await _show(
        tester,
        platform,
        AnakapalliApp(
          platform: platform,
          productLoader: () async => [_product()],
        ),
      );

      expect(
        find.text('Pressed in Anakapalli · Packed at source'),
        findsOneWidget,
      );
      expect(_text('fssai'), findsNothing);
    });

    for (final MapEntry(key: label, value: licence) in {
      'not set': '',
      'only spaces': '  ',
    }.entries) {
      testWidgets('$name catalog mentions no licence when it is $label', (
        tester,
      ) async {
        await _showHome(tester, platform, _product(), fssaiLicence: licence);

        expect(
          find.text('Pressed in Anakapalli · Packed at source'),
          findsOneWidget,
        );
        expect(_text('fssai'), findsNothing);
      });
    }

    testWidgets('$name catalog shows the licence when it is set', (
      tester,
    ) async {
      await _showHome(
        tester,
        platform,
        _product(),
        fssaiLicence: ' 22222222222222 ',
      );

      expect(_text(r'FSSAI licence 22222222222222$'), findsOneWidget);
    });

    testWidgets('$name product page shows lab results of a lot with a report', (
      tester,
    ) async {
      await _showDetail(tester, platform, _product());

      expect(find.text('Not detected'), findsOneWidget);
      expect(find.text('4.1%'), findsOneWidget);
      expect(find.byIcon(Icons.science_outlined), findsOneWidget);
    });

    testWidgets('$name product page shows no lab sign without a report', (
      tester,
    ) async {
      await _showDetail(tester, platform, _product(lot: _untestedLot));

      expect(find.text('1240.00 kg'), findsOneWidget);
      expect(_text('sulphur|moisture'), findsNothing);
      expect(find.byIcon(Icons.science_outlined), findsNothing);
    });

    testWidgets('$name confirmation shows the certificate of a tested lot', (
      tester,
    ) async {
      await _showConfirmation(tester, platform, _certificate);

      expect(find.text('Test Lab'), findsOneWidget);
      expect(find.text('4.1%'), findsOneWidget);
      expect(find.text('11111111111111'), findsOneWidget);
    });

    testWidgets('$name confirmation leaves out what a report does not have', (
      tester,
    ) async {
      await _showConfirmation(tester, platform, {
        ..._certificate,
        'fssai_licence': '',
        'moisture_pct': null,
        'mill': '',
        'farms': '',
      });

      expect(find.text('Test Lab'), findsOneWidget);
      expect(_text(r'fssai|moisture|%|\bmill$|farms'), findsNothing);
    });

    testWidgets('$name confirmation promises no certificate without a report', (
      tester,
    ) async {
      await _showConfirmation(tester, platform, null);

      expect(
        find.text(
          'A certificate shows here only if this lot has a cleared lab report.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.verified_outlined), findsNothing);
    });
  }
}
