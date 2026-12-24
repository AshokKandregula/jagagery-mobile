import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/label_facts.dart';
import 'package:jagagery_mobile/screens/detail.dart';

Map<String, dynamic> pack(
  int id,
  int grams,
  String mrp,
  String perKg,
  String bestBefore,
) => {
  'id': id,
  'pack_size_grams': grams,
  'price': '100.00',
  'mrp': mrp,
  'unit_price_per_kg': perKg,
  'is_available': true,
  'available_quantity': 3,
  'current_lot': {'code': 'T-1', 'best_before': bestBefore},
};

final product = Product.fromJson({
  'id': 1,
  'name': 'Test Block',
  'gst_rate': '5.00',
  'country_of_origin': 'India',
  'organic_certificate': {
    'number': 'TEST-1',
    'certifier': 'Test Certifier',
    'valid_until_on': '2027-03-31',
  },
  'variants': [
    pack(1, 500, '110.00', '200.00', '2027-05-02'),
    pack(2, 1000, '210.00', '100.00', '2027-06-03'),
  ],
});

final bareProduct = Product.fromJson({
  'id': 2,
  'name': 'Bare Block',
  'variants': [
    {'id': 3, 'pack_size_grams': 400, 'price': '90.00', 'mrp': '95.00'},
  ],
});

final seller = Seller.fromJson({
  'packer_name': 'Test Packer',
  'packer_address': '1 Test Road',
  'customer_care_phone': '+910000000000',
  'customer_care_email': 'care@example.com',
  'fssai_licence': '',
});

Map<String, String> values(List<LabelFact> facts) => {
  for (final fact in facts) fact.label: fact.value,
};

void main() {
  test('states every fact of a complete product', () {
    expect(values(packFacts(product, product.variants.first)), {
      'Net quantity': '500 g',
      'MRP (including all taxes)': '₹110.00',
      'Unit price': '₹200.00 per kg · + 5% GST at checkout',
      'Best before (current lot)': '2027-05-02',
      'Country of origin': 'India',
      'Organic certificate':
          'Test Certifier, no. TEST-1, valid until 2027-03-31',
    });
    expect(values(shopFacts(seller)), {
      'Packed by': 'Test Packer',
      'Packer’s address': '1 Test Road',
      'Customer care': '+910000000000 · care@example.com',
      'FSSAI licence number': kNotGiven,
    });
  });

  test('keeps the row of a missing fact and names no certificate', () {
    expect(values(packFacts(bareProduct, bareProduct.variants.first)), {
      'Net quantity': '400 g',
      'MRP (including all taxes)': '₹95.00',
      'Unit price': kNotGiven,
      'Best before (current lot)': kNoLot,
      'Country of origin': kNotGiven,
    });
    expect(netQuantity(1400), '1.4 kg');
  });

  test('fetchSeller reads the shop facts and gives words on failure', () async {
    final paths = <String>[];
    await http.runWithClient(
      () async {
        final facts = await Api.fetchSeller();
        expect(facts.packerName, 'Test Packer');
        expect(facts.fssaiLicence, '');
      },
      () => MockClient((request) async {
        paths.add(request.url.path);
        return http.Response('{"packer_name": "Test Packer"}', 200);
      }),
    );
    expect(paths, ['/api/seller/']);

    final failures = <Future<http.Response> Function(http.Request)>[
      (_) async => http.Response('oops', 500),
      (_) async => http.Response('<html>', 200),
      (_) async => http.Response('[]', 200),
      (_) async => throw http.ClientException('no route'),
    ];
    for (final fail in failures) {
      await http.runWithClient(
        () => expectLater(
          Api.fetchSeller(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.message,
              'message',
              'We could not load the packer’s details.',
            ),
          ),
        ),
        () => MockClient(fail),
      );
    }
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    Future<void> open(
      WidgetTester tester,
      Future<Seller> Function() sellerLoader,
    ) async {
      // Tall enough to hold the whole page, so nothing has to be scrolled to.
      tester.view.physicalSize = const Size(412, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final screen = ProductDetailScreen(
        productId: 1,
        initialProduct: product,
        sellerLoader: sellerLoader,
      );
      await tester.pumpWidget(
        PlatformScope(
          platform: platform,
          child: platform == TargetPlatform.iOS
              ? CupertinoApp(home: screen)
              : MaterialApp(home: screen),
        ),
      );
      await tester.pump();
    }

    testWidgets('${platform.name}: the card follows the chosen pack', (
      tester,
    ) async {
      await open(tester, () async => seller);
      expect(find.text('Test Packer'), findsOneWidget);
      expect(
        find.text('₹200.00 per kg · + 5% GST at checkout'),
        findsOneWidget,
      );
      expect(find.text(kNotGiven), findsOneWidget);

      await tester.tap(find.textContaining('1000g'));
      await tester.pumpAndSettle();
      expect(find.text('1 kg'), findsOneWidget);
      expect(find.text('2027-06-03'), findsOneWidget);
      expect(
        find.text('₹100.00 per kg · + 5% GST at checkout'),
        findsOneWidget,
      );
    });

    testWidgets('${platform.name}: a failed load is not a missing fact', (
      tester,
    ) async {
      var tries = 0;
      await open(tester, () async {
        tries++;
        if (tries == 1) {
          throw ApiException('We could not load the packer’s details.');
        }
        return seller;
      });
      expect(
        find.text('We could not load the packer’s details.'),
        findsOneWidget,
      );
      expect(find.text('Packed by'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Test Packer'), findsOneWidget);
    });
  }
}
