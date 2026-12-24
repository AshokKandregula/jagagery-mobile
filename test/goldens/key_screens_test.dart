import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/app.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/screens/bag.dart';
import 'package:jagagery_mobile/screens/detail.dart';
import 'package:jagagery_mobile/screens/tracking.dart';

// Reference images of the key screens (Class 3 C3-12), so an agent can compare
// its own output with the agreed look. Made on Linux:
//   flutter test --update-goldens test/goldens
// Text renders as blocks in tests (the test font), so the images pin layout,
// colour and spacing, not glyphs.

final noSeller = Seller.fromJson(const {});

final product = Product.fromJson({
  'id': 9,
  'name': 'Anakapalli Bellam Block',
  'subtitle': 'Mineral-rich and slow set',
  'description': 'Pressed and packed at source.',
  'gst_rate': '5.00',
  'rating': '4.9',
  'review_count': 84,
  'use_cases': ['Chai', 'Sweets'],
  'nutrition': {'iron_mg': '11.4'},
  'is_available': true,
  'current_lot': {
    'code': 'AJ-209',
    'remaining_kg': '310.00',
    'pressed_kg': '1240.00',
    'sulphur': null,
    'moisture_pct': null,
  },
  'variants': [
    {
      'id': 1,
      'sku': 'VAJ-BLK-500',
      'pack_size_grams': 500,
      'price': '180',
      'mrp': '210',
      'form_display': 'Block',
      'is_active': true,
      'is_available': true,
      'available_quantity': 8,
      'current_lot': {
        'code': 'AJ-209',
        'remaining_kg': '180.00',
        'pressed_kg': '640.00',
        'sulphur': null,
        'moisture_pct': null,
      },
    },
    {
      'id': 2,
      'sku': 'VAJ-BLK-1000',
      'pack_size_grams': 1000,
      'price': '340',
      'mrp': '390',
      'form_display': 'Block',
      'is_active': true,
      'is_available': false,
      'available_quantity': 0,
      'current_lot': null,
    },
  ],
});

final tracking = Tracking.fromJson({
  'order': 'VAJ-20260823-1042',
  'status_display': 'Out for delivery',
  'items': [
    {
      'id': 1,
      'product_name': 'Anakapalli Bellam Block',
      'variant_sku': 'VAJ-BLK-500',
      'quantity': 1,
      'unit_price': '180.00',
      'line_total': '180.00',
      'pack_size_grams': 500,
      'lot_code': 'AJ-114',
    },
  ],
  'shipment': {
    'courier': 'Blue Dart',
    'awb': 'BD1042',
    'expected_delivery': '2026-08-24',
    'delivery_partner_name': 'Ravi',
    'delivery_partner_phone': '+910000000000',
    'events': [
      {
        'label': 'Packed at the mill',
        'detail': 'Certificate enclosed',
        'happened_at': '2026-08-23T08:00:00Z',
      },
    ],
  },
});

const phones = {
  TargetPlatform.android: Size(412, 915),
  TargetPlatform.iOS: Size(390, 844),
};

Widget host(TargetPlatform platform, Widget child) {
  final scoped = PlatformScope(platform: platform, child: child);
  return platform == TargetPlatform.iOS
      ? CupertinoApp(debugShowCheckedModeBanner: false, home: scoped)
      : MaterialApp(debugShowCheckedModeBanner: false, home: scoped);
}

Future<void> showOnPhone(
  WidgetTester tester,
  TargetPlatform platform,
  Widget app,
) async {
  tester.view.physicalSize = phones[platform]!;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  setUp(cart.clear);
  tearDown(cart.clear);

  for (final platform in phones.keys) {
    final name = platform.name;

    testWidgets('$name catalog matches its reference', (tester) async {
      await showOnPhone(
        tester,
        platform,
        AnakapalliApp(platform: platform, productLoader: () async => [product]),
      );
      await expectLater(
        find.byType(AnakapalliApp),
        matchesGoldenFile('references/$name-catalog.png'),
      );
    });

    testWidgets('$name product detail matches its reference', (tester) async {
      await showOnPhone(
        tester,
        platform,
        host(
          platform,
          ProductDetailScreen(
            productId: product.id,
            initialProduct: product,
            sellerLoader: () async => noSeller,
          ),
        ),
      );
      await expectLater(
        find.byType(ProductDetailScreen),
        matchesGoldenFile('references/$name-detail.png'),
      );
    });

    testWidgets('$name tracking matches its reference', (tester) async {
      await showOnPhone(
        tester,
        platform,
        host(
          platform,
          TrackingScreen(orderId: 1042, trackingLoader: (_) async => tracking),
        ),
      );
      await expectLater(
        find.byType(TrackingScreen),
        matchesGoldenFile('references/$name-tracking.png'),
      );
    });
  }

  for (final platform in phones.keys) {
    final name = platform.name;

    testWidgets('$name bag with one pack matches its reference', (
      tester,
    ) async {
      cart.addVariant(product, product.variants.first, quantity: 2);
      await showOnPhone(
        tester,
        platform,
        host(platform, BagScreen(offersLoader: () async => <Offer>[])),
      );
      await expectLater(
        find.byType(BagScreen),
        matchesGoldenFile('references/$name-bag.png'),
      );
    });

    testWidgets('$name empty bag matches its reference', (tester) async {
      await showOnPhone(
        tester,
        platform,
        host(platform, BagScreen(offersLoader: () async => <Offer>[])),
      );
      await expectLater(
        find.byType(BagScreen),
        matchesGoldenFile('references/$name-bag-empty.png'),
      );
    });
  }
}
