import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/label_facts.dart';
import 'package:jagagery_mobile/main.dart';
import 'package:jagagery_mobile/screens/detail.dart';
import 'package:jagagery_mobile/screens/tracking.dart';

final noSeller = Seller.fromJson(const {});

final product = Product.fromJson({
  'id': 9,
  'name': 'Anakapalli Bellam Block',
  'subtitle': 'Mineral-rich and slow set',
  'description': 'Pressed and packed at source.',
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
      'is_available': false,
      'available_quantity': 0,
      'current_lot': null,
    },
    {
      'id': 2,
      'sku': 'VAJ-BLK-1000',
      'pack_size_grams': 1000,
      'price': '340',
      'mrp': '390',
      'form_display': 'Block',
      'is_active': true,
      'is_available': true,
      'available_quantity': 12,
      'current_lot': {
        'code': 'AJ-209',
        'remaining_kg': '180.00',
        'pressed_kg': '640.00',
        'sulphur': null,
        'moisture_pct': null,
      },
    },
  ],
});

final outOfStockProduct = Product.fromJson({
  'id': 10,
  'name': 'Published Catalog Preview',
  'description': 'Visible before stock arrives.',
  'is_available': false,
  'current_lot': null,
  'variants': [
    {
      'id': 10,
      'sku': 'VAJ-PRE-250',
      'pack_size_grams': 250,
      'price': '95',
      'mrp': '110',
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
    'delivery_partner_phone': '+919876543210',
    'events': [
      {
        'label': 'Packed at the mill',
        'detail': 'Certificate enclosed',
        'happened_at': '2026-08-23T08:00:00Z',
      },
    ],
  },
});

Product productWithGst(String? gstRate) => Product.fromJson({
  'id': 11,
  'name': 'Palm Jaggery Powder',
  'description': 'Sieved fine.',
  if (gstRate != null) 'gst_rate': gstRate,
  'is_available': true,
  'current_lot': null,
  'variants': [
    {
      'id': 21,
      'sku': 'VAJ-PWD-500',
      'pack_size_grams': 500,
      'price': '180',
      'mrp': '210',
      'form_display': 'Powder',
      'is_active': true,
      'is_available': true,
      'available_quantity': 5,
      'current_lot': null,
    },
    {
      'id': 22,
      'sku': 'VAJ-PWD-1000',
      'pack_size_grams': 1000,
      'price': '340',
      'mrp': '390',
      'form_display': 'Powder',
      'is_active': true,
      'is_available': true,
      'available_quantity': 5,
      'current_lot': null,
    },
  ],
});

Widget host(TargetPlatform platform, Widget child) {
  if (platform == TargetPlatform.iOS) {
    return CupertinoApp(
      home: PlatformScope(platform: platform, child: child),
    );
  }
  return MaterialApp(
    home: PlatformScope(platform: platform, child: child),
  );
}

void useReferenceSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  test('gstCaption prints the rate without trailing zeros', () {
    expect(gstCaption('5.00'), '+ 5% GST at checkout');
    expect(gstCaption('12'), '+ 12% GST at checkout');
    expect(gstCaption('2.50'), '+ 2.5% GST at checkout');
    expect(gstCaption('0.00'), 'No GST');
    expect(gstCaption('0'), 'No GST');
    expect(gstCaption(''), 'No GST');
    expect(gstCaption('0.001'), 'No GST');
    expect(gstCaption('-5'), 'No GST');
    expect(gstCaption('NaN'), 'No GST');
    expect(gstCaption('Infinity'), 'No GST');
  });

  testWidgets('iOS tabs keep Cupertino navigation on bag and account', (
    tester,
  ) async {
    useReferenceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      AnakapalliApp(
        platform: TargetPlatform.iOS,
        productLoader: () async => [product],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bag'));
    await tester.pumpAndSettle();
    expect(find.text('Your bag is empty.'), findsOneWidget);
    expect(find.byType(Scaffold), findsNothing);

    await tester.tap(find.text('You'));
    await tester.pumpAndSettle();
    expect(find.text('Password-free sign in'), findsOneWidget);
    expect(find.byType(CupertinoTextField), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android tabs retain Material navigation and account controls', (
    tester,
  ) async {
    useReferenceSize(tester, const Size(412, 915));
    await tester.pumpWidget(
      AnakapalliApp(
        platform: TargetPlatform.android,
        productLoader: () async => [product],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('You'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    expect(find.byType(CupertinoTextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('published out-of-stock products remain visible in the catalog', (
    tester,
  ) async {
    useReferenceSize(tester, const Size(412, 915));
    await tester.pumpWidget(
      AnakapalliApp(
        platform: TargetPlatform.android,
        productLoader: () async => [outOfStockProduct],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Published Catalog Preview'), findsOneWidget);
    expect(find.text('OUT OF STOCK'), findsOneWidget);
    expect(find.textContaining('AJ-114'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('${platform.name} detail exposes pack, nutrition and lot proof', (
      tester,
    ) async {
      useReferenceSize(
        tester,
        platform == TargetPlatform.iOS
            ? const Size(390, 844)
            : const Size(412, 915),
      );
      await tester.pumpWidget(
        host(
          platform,
          ProductDetailScreen(
            productId: product.id,
            initialProduct: product,
            sellerLoader: () async => noSeller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proof for this lot'), findsOneWidget);
      expect(find.text('Lot AJ-209'), findsOneWidget);
      expect(find.text('Add to bag'), findsOneWidget);
      if (platform == TargetPlatform.iOS) {
        expect(
          find.byType(CupertinoSlidingSegmentedControl<int>),
          findsOneWidget,
        );
        expect(find.byType(ChoiceChip), findsNothing);
      } else {
        expect(find.byType(ChoiceChip), findsNWidgets(2));
      }

      await tester.tap(find.textContaining('500g').first);
      await tester.pump();
      final addButton = tester.widget<AdaptivePrimaryButton>(
        find.byType(AdaptivePrimaryButton).last,
      );
      expect(addButton.onPressed, isNull);
      expect(find.text('This pack is currently out of stock.'), findsOneWidget);
      expect(
        find.text(
          'Provenance appears after this pack is allocated to current, sellable stock.',
        ),
        findsOneWidget,
      );
      expect(find.text('Lot AJ-209'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '${platform.name} detail shows the GST caption under the price',
      (tester) async {
        useReferenceSize(
          tester,
          platform == TargetPlatform.iOS
              ? const Size(390, 844)
              : const Size(412, 915),
        );
        final taxed = productWithGst('5.00');
        await tester.pumpWidget(
          host(
            platform,
            ProductDetailScreen(
              productId: taxed.id,
              initialProduct: taxed,
              sellerLoader: () async => noSeller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('+ 5% GST at checkout'), findsOneWidget);
        expect(find.text('No GST'), findsNothing);
        expect(
          tester.getTopLeft(find.text('+ 5% GST at checkout')).dy,
          greaterThan(tester.getTopLeft(find.text('₹180 · 500g')).dy),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '${platform.name} detail says No GST for a zero or missing rate',
      (tester) async {
        useReferenceSize(
          tester,
          platform == TargetPlatform.iOS
              ? const Size(390, 844)
              : const Size(412, 915),
        );
        final untaxed = productWithGst(null);
        await tester.pumpWidget(
          host(
            platform,
            ProductDetailScreen(
              productId: untaxed.id,
              initialProduct: untaxed,
              sellerLoader: () async => noSeller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No GST'), findsOneWidget);
        expect(find.textContaining('GST at checkout'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('${platform.name} tracking renders parcel map and timeline', (
      tester,
    ) async {
      useReferenceSize(
        tester,
        platform == TargetPlatform.iOS
            ? const Size(390, 844)
            : const Size(412, 915),
      );
      await tester.pumpWidget(
        host(
          platform,
          TrackingScreen(orderId: 1042, trackingLoader: (_) async => tracking),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Out for delivery'), findsOneWidget);
      expect(find.text('Anakapalli → you'), findsOneWidget);
      expect(find.text('Packed at the mill'), findsOneWidget);
      expect(find.text('Lot AJ-114'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
