import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';

Product _product({String? gstRate}) => Product.fromJson({
  'id': 1,
  'name': 'Sugarcane Jaggery',
  'description': '',
  if (gstRate != null) 'gst_rate': gstRate,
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
    {
      'id': 2,
      'sku': 'AJ-2',
      'pack_size_grams': 250,
      'price': '90',
      'mrp': '110',
      'form_display': 'Cubes',
      'is_active': true,
      'is_available': true,
      'available_quantity': 20,
      'current_lot': null,
    },
  ],
});

CartItem _item({
  String price = '180',
  int quantity = 1,
  int variantId = 1,
  String? gstRate,
}) => CartItem(
  variantId: variantId,
  name: 'J',
  sku: null,
  price: price,
  packSizeGrams: 500,
  formDisplay: 'Block',
  quantity: quantity,
  gstRate: gstRate,
);

void main() {
  group('cart math', () {
    test('subtotal sums price × quantity', () {
      expect(
        subtotal([
          _item(price: '180', quantity: 2),
          _item(price: '90', variantId: 2),
        ]),
        450,
      );
    });

    test('itemCount sums quantities', () {
      expect(
        itemCount([_item(quantity: 2), _item(variantId: 2, quantity: 3)]),
        5,
      );
    });

    test('shipping: free at/over 799, flat 49 under, free when empty', () {
      expect(shippingFor(0), 0);
      expect(shippingFor(500), 49);
      expect(shippingFor(799), 0);
      expect(shippingFor(1200), 0);
    });

    test('only cash on delivery has a handling fee', () {
      expect(codFeeFor('COD'), 25);
      for (final method in ['UPI', 'CARD', 'NETBANKING', '']) {
        expect(codFeeFor(method), 0, reason: method);
      }
    });

    test('grandTotal adds shipping', () {
      expect(grandTotal([_item(price: '300')]), 349);
      expect(grandTotal([_item(price: '800')]), 800);
    });

    test('estimatedTax sums price × quantity × rate ÷ 100 across rates', () {
      expect(
        estimatedTax([
          _item(price: '180', quantity: 2, gstRate: '5.00'),
          _item(price: '90', variantId: 2, gstRate: '12'),
          _item(price: '100', variantId: 3, gstRate: '0.00'),
        ]),
        closeTo(18 + 10.8, 1e-9),
      );
    });

    test('estimatedTax treats a missing or unreadable rate as 0', () {
      expect(estimatedTax([_item(price: '180', quantity: 2)]), 0);
      expect(estimatedTax([_item(price: '180', gstRate: 'n/a')]), 0);
    });

    test('formatRupees hides paise only when there are none', () {
      expect(formatRupees(427), '427');
      expect(formatRupees(247.45), '247.45');
      expect(formatRupees(9.5), '9.50');
      expect(formatRupees(0.005), '0.01');
      expect(formatRupees(0.004), '0');
      expect(formatRupees(0), '0');
      expect(formatRupees(-0.001), '0');
      // 189 + 49 + 9.45 carries binary noise; it must still print to the paisa.
      expect(formatRupees(189 + 49 + 9.45), '247.45');
    });

    test('gstRateValue reads a rate and rounds it to 2 decimals', () {
      expect(gstRateValue('5.00'), 5);
      expect(gstRateValue('2.5'), 2.5);
      expect(gstRateValue('12.345'), 12.35);
      expect(gstRateValue('0.001'), 0);
    });

    test(
      'gstRateValue treats missing, unreadable or impossible rates as 0',
      () {
        expect(gstRateValue(null), 0);
        expect(gstRateValue(''), 0);
        expect(gstRateValue('n/a'), 0);
        expect(gstRateValue('NaN'), 0);
        expect(gstRateValue('Infinity'), 0);
        expect(gstRateValue('-Infinity'), 0);
        expect(gstRateValue('1e400'), 0);
        expect(gstRateValue('-5'), 0);
      },
    );

    test('estimatedTax ignores impossible rates', () {
      for (final rate in ['NaN', 'Infinity', '-5', '0.001']) {
        expect(estimatedTax([_item(price: '180', gstRate: rate)]), 0);
      }
    });

    test('estimatedTax keeps the paise', () {
      expect(
        estimatedTax([_item(price: '189', gstRate: '5.00')]),
        closeTo(9.45, 1e-9),
      );
    });

    test('estimatedTax rounds each line half-up to the paisa', () {
      // 14.50 × 3 × 5% = 2.175 → 2.18, as the server charges.
      expect(
        estimatedTax([_item(price: '14.50', quantity: 3, gstRate: '5')]),
        2.18,
      );
      // 10.10 × 5% = 0.505 → 0.51.
      expect(estimatedTax([_item(price: '10.10', gstRate: '5.00')]), 0.51);
      // 0.50 × 5% = 0.025 → 0.03.
      expect(estimatedTax([_item(price: '0.50', gstRate: '5.00')]), 0.03);
    });

    test('estimatedTax sums the per-line rounded values', () {
      // 2.18 + 0.51 + 0.03; rounding the unrounded sum (2.705) would not
      // match the server's per-line figures in general.
      expect(
        estimatedTax([
          _item(price: '14.50', quantity: 3, gstRate: '5'),
          _item(price: '10.10', variantId: 2, gstRate: '5'),
          _item(price: '0.50', variantId: 3, gstRate: '5'),
        ]),
        2.72,
      );
      // Two lines of 0.50 at 5% are 0.03 each, not round(0.05) together.
      expect(
        estimatedTax([
          _item(price: '0.50', gstRate: '5'),
          _item(price: '0.50', variantId: 2, gstRate: '5'),
        ]),
        0.06,
      );
    });

    test('estimatedTax of an empty bag is 0', () {
      expect(estimatedTax([]), 0);
    });

    test('grandTotal includes the estimated tax', () {
      // 360 + 49 shipping + 18 GST.
      expect(
        grandTotal([_item(price: '180', quantity: 2, gstRate: '5.00')]),
        427,
      );
      // Free shipping is still decided on the pre-tax subtotal.
      expect(grandTotal([_item(price: '790', gstRate: '5')]), 790 + 49 + 39.5);
    });
  });

  group('CartModel', () {
    setUp(() => cart.clear());

    test('adding the same variant merges quantity', () {
      final p = _product();
      cart.addVariant(p, p.variants[0]);
      cart.addVariant(p, p.variants[0], quantity: 2);
      expect(cart.count, 3);
      expect(cart.items.length, 1);
      expect(cart.subtotalValue, 540);
    });

    test('caps cart quantity at the API-reported available quantity', () {
      final p = _product();
      cart.addVariant(p, p.variants[0], quantity: 25);
      expect(cart.items.single.quantity, 20);

      cart.setQuantity(1, 99);
      expect(cart.items.single.quantity, 20);
    });

    test(
      're-adding a variant refreshes price, lot, and availability metadata',
      () {
        final initial = _product();
        cart.addVariant(initial, initial.variants[0], quantity: 4);
        final refreshed = Product.fromJson({
          'id': 1,
          'name': 'Fresh Sugarcane Jaggery',
          'description': '',
          'variants': [
            {
              'id': 1,
              'sku': 'AJ-1',
              'pack_size_grams': 500,
              'price': '190',
              'mrp': '210',
              'form_display': 'Block',
              'is_active': true,
              'is_available': true,
              'available_quantity': 3,
              'current_lot': {'code': 'LOT-NEW'},
            },
          ],
        });

        cart.addVariant(refreshed, refreshed.variants[0]);

        expect(cart.items.single.name, 'Fresh Sugarcane Jaggery');
        expect(cart.items.single.price, '190');
        expect(cart.items.single.lotCode, 'LOT-NEW');
        expect(cart.items.single.availableQuantity, 3);
        expect(cart.items.single.quantity, 3);
      },
    );

    test('addVariant stores the product GST rate on the bag item', () {
      final p = _product(gstRate: '5.00');
      cart.addVariant(p, p.variants[0]);
      expect(cart.items.single.gstRate, '5.00');
    });

    test('re-adding a variant keeps the bag item on the current GST rate', () {
      final before = _product(gstRate: '5.00');
      cart.addVariant(before, before.variants[0]);
      final after = _product(gstRate: '12.00');
      cart.addVariant(after, after.variants[0]);
      expect(cart.items.single.gstRate, '12.00');
      expect(cart.items.single.quantity, 2);
    });

    test('a product without a rate is stored as rate 0', () {
      final p = _product();
      cart.addVariant(p, p.variants[0]);
      expect(cart.items.single.gstRate, '0');
      expect(estimatedTax(cart.items), 0);
    });

    test('setQuantity to 0 removes the line', () {
      final p = _product();
      cart.addVariant(p, p.variants[0]);
      cart.setQuantity(1, 0);
      expect(cart.items, isEmpty);
    });

    test('notifies listeners on change', () {
      var notified = 0;
      void listener() => notified++;
      cart.addListener(listener);
      final p = _product();
      cart.addVariant(p, p.variants[0]);
      cart.removeListener(listener);
      expect(notified, greaterThan(0));
    });
  });
}
