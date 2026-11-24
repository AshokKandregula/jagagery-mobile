import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';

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

CartItem _item({String price = '180', int quantity = 1, int variantId = 1}) =>
    CartItem(
      variantId: variantId,
      name: 'J',
      sku: null,
      price: price,
      packSizeGrams: 500,
      formDisplay: 'Block',
      quantity: quantity,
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

    test('grandTotal adds shipping', () {
      expect(grandTotal([_item(price: '300')]), 349);
      expect(grandTotal([_item(price: '800')]), 800);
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

    test('re-adding a variant refreshes price, lot, and availability metadata', () {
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
