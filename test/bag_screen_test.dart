import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/cart.dart';
import 'package:jagagery_mobile/screens/bag.dart';

Product _product({String? gstRate, String price = '180'}) => Product.fromJson({
  'id': 1,
  'name': 'Sugarcane Jaggery',
  'description': '',
  if (gstRate != null) 'gst_rate': gstRate,
  'variants': [
    {
      'id': 1,
      'sku': 'AJ-1',
      'pack_size_grams': 500,
      'price': price,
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

  testWidgets('shows the GST estimate and adds it to the total and button', (
    tester,
  ) async {
    final p = _product(gstRate: '5.00');
    cart.addVariant(p, p.variants.first, quantity: 2);

    await tester.pumpWidget(const MaterialApp(home: BagScreen()));

    // 360 subtotal + 49 shipping + 18 GST = 427.
    expect(find.text('GST (estimated)'), findsOneWidget);
    expect(find.text('₹18'), findsOneWidget);
    expect(find.text('₹427'), findsOneWidget);
    expect(find.text('Checkout · ₹427'), findsOneWidget);

    final shippingY = tester.getTopLeft(find.text('Shipping')).dy;
    final gstY = tester.getTopLeft(find.text('GST (estimated)')).dy;
    final totalY = tester.getTopLeft(find.text('Total')).dy;
    expect(gstY, greaterThan(shippingY));
    expect(gstY, lessThan(totalY));

    await tester.tap(find.byTooltip('Increase Sugarcane Jaggery'));
    await tester.pump();

    // 540 + 49 + 27 = 616: the row and both totals follow the quantity.
    expect(find.text('₹27'), findsOneWidget);
    expect(find.text('₹616'), findsOneWidget);
    expect(find.text('Checkout · ₹616'), findsOneWidget);
  });

  testWidgets('an item without a rate still shows the GST row as ₹0', (
    tester,
  ) async {
    final p = _product();
    cart.addVariant(p, p.variants.first);

    await tester.pumpWidget(const MaterialApp(home: BagScreen()));

    expect(find.text('GST (estimated)'), findsOneWidget);
    expect(find.text('₹0'), findsOneWidget);
    expect(find.text('₹229'), findsOneWidget);
  });

  testWidgets('shows paise when the GST estimate is not a whole rupee', (
    tester,
  ) async {
    final p = _product(gstRate: '5.00', price: '189');
    cart.addVariant(p, p.variants.first);

    await tester.pumpWidget(const MaterialApp(home: BagScreen()));

    // 189 subtotal + 49 shipping + 9.45 GST = 247.45: rows add up to the total.
    expect(find.text('₹189'), findsOneWidget);
    expect(find.text('₹49'), findsOneWidget);
    expect(find.text('₹9.45'), findsOneWidget);
    expect(find.text('₹247.45'), findsOneWidget);
    expect(find.text('Checkout · ₹247.45'), findsOneWidget);
  });

  testWidgets('the empty bag has no GST row', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BagScreen()));
    expect(find.text('GST (estimated)'), findsNothing);
  });
}
