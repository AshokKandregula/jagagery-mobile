import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';

void main() {
  test(
    'Product parses allocation-owned variant availability and a nullable lot',
    () {
      final product = Product.fromJson({
        'id': 1,
        'name': 'Catalog Preview',
        'description': 'Published without stock.',
        'is_available': false,
        'current_lot': null,
        'variants': [
          {
            'id': 10,
            'sku': 'VAJ-PRE-250',
            'pack_size_grams': 250,
            'price': '95.00',
            'mrp': '110.00',
            'form_display': 'Block',
            'is_active': true,
            'is_available': false,
            'available_quantity': 0,
            'current_lot': null,
          },
        ],
      });

      expect(product.isAvailable, isFalse);
      expect(product.currentLot, isNull);
      expect(product.variants.single.isActive, isTrue);
      expect(product.variants.single.isAvailable, isFalse);
      expect(product.variants.single.availableQuantity, 0);
      expect(product.variants.single.currentLot, isNull);
    },
  );

  test('Order parses items and totals', () {
    final order = Order.fromJson({
      'id': 7,
      'code': 'VAJ-24125',
      'status': 'PENDING',
      'status_display': 'To pack',
      'subtotal': '500.00',
      'discount': '0.00',
      'shipping': '49.00',
      'total': '549.00',
      'items': [
        {
          'id': 1,
          'product_name': 'Jaggery',
          'variant_sku': 'AJ-1',
          'quantity': 2,
          'unit_price': '250.00',
          'line_total': '500.00',
        },
      ],
    });
    expect(order.code, 'VAJ-24125');
    expect(order.items.single.productName, 'Jaggery');
    expect(order.total, '549.00');
  });

  test('Tracking handles a null shipment gracefully', () {
    final t = Tracking.fromJson({
      'order': 'VAJ-24125',
      'status': 'PENDING',
      'status_display': 'To pack',
      'shipment': null,
    });
    expect(t.courier, isNull);
    expect(t.events, isEmpty);
  });

  test('Tracking reads courier + events when shipped', () {
    final t = Tracking.fromJson({
      'order': 'VAJ-24125',
      'status_display': 'Shipped',
      'shipment': {
        'courier': 'Delhivery',
        'awb': 'DL123',
        'expected_delivery': '2026-08-25',
        'events': [
          {
            'id': 1,
            'label': 'Picked up',
            'detail': 'Anakapalli hub',
            'happened_at': '2026-08-23T10:00:00Z',
          },
        ],
      },
    });
    expect(t.courier, 'Delhivery');
    expect(t.events.single.label, 'Picked up');
  });
}
