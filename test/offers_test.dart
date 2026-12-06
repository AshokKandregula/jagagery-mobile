import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/offers.dart';
import 'package:jagagery_mobile/screens/bag.dart';

Offer _offer({
  String code = 'HARVEST10',
  int? percentOff = 10,
  String? amountOff,
  String minSubtotal = '500.00',
}) => Offer.fromJson({
  'code': code,
  'percent_off': percentOff,
  'amount_off': amountOff,
  'min_subtotal': minSubtotal,
});

Product _product() => Product.fromJson({
  'id': 1,
  'name': 'Sugarcane Jaggery',
  'description': '',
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

void main() {
  group('Offer', () {
    test('parses the public offer shape', () {
      final offer = _offer();
      expect(offer.code, 'HARVEST10');
      expect(offer.percentOff, 10);
      expect(offer.amountOff, isNull);
      expect(offer.minSubtotal, '500.00');
    });

    test('describes a percentage offer with a minimum', () {
      expect(_offer().label, '10% off orders over ₹500');
    });

    test('describes a flat offer with a minimum', () {
      final offer = _offer(
        percentOff: null,
        amountOff: '50.00',
        minSubtotal: '799.00',
      );
      expect(offer.label, '₹50 off orders over ₹799');
    });

    test('leaves out the minimum when there is none', () {
      expect(_offer(minSubtotal: '0.00').label, '10% off');
    });
  });

  group('OffersPanel', () {
    testWidgets('lists each advertised code with what it gives', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OffersPanel(
              loader: () async => [
                _offer(),
                _offer(
                  code: 'FLAT50',
                  percentOff: null,
                  amountOff: '50.00',
                  minSubtotal: '799.00',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('HARVEST10'), findsOneWidget);
      expect(find.text('10% off orders over ₹500'), findsOneWidget);
      expect(find.text('FLAT50'), findsOneWidget);
    });

    testWidgets('shows nothing when there are no offers', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: OffersPanel(loader: () async => <Offer>[])),
        ),
      );
      await tester.pump();

      expect(find.text('OFFERS'), findsNothing);
    });

    testWidgets('shows nothing when offers cannot be loaded', (tester) async {
      // Offers are a nice-to-have: a failure must never break the bag.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OffersPanel(
              loader: () async => throw ApiException('offline'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('OFFERS'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('BagScreen', () {
    setUp(() => cart.clear());
    tearDown(() => cart.clear());

    testWidgets('shows advertised offers above the bag lines', (tester) async {
      final p = _product();
      cart.addVariant(p, p.variants.first);

      await tester.pumpWidget(
        MaterialApp(home: BagScreen(offersLoader: () async => [_offer()])),
      );
      await tester.pump();

      expect(find.text('HARVEST10'), findsOneWidget);
      expect(find.text('Sugarcane Jaggery'), findsOneWidget);
    });
  });
}
