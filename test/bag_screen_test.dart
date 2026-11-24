import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/screens/bag.dart';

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
  setUp(() => cart.clear());
  tearDown(() => cart.clear());

  testWidgets('empty bag shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BagScreen()));
    expect(find.text('Your bag is empty.'), findsOneWidget);
  });

  testWidgets('lists a seeded item and increments quantity', (tester) async {
    final p = _product();
    cart.addVariant(p, p.variants.first);

    await tester.pumpWidget(const MaterialApp(home: BagScreen()));

    expect(find.text('Sugarcane Jaggery'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase Sugarcane Jaggery'));
    await tester.pump();

    expect(find.text('2'), findsOneWidget);
    // Under ₹799 → ₹49 shipping shown; total 360 + 49 = 409.
    expect(find.text('₹409'), findsOneWidget);
  });
}
