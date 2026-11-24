import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/main.dart';

final demoProducts = [
  Product.fromJson({
    'id': 1,
    'name': 'Anakapalli Bellam Block',
    'subtitle': 'Fresh off the pan',
    'description': 'Single origin',
    'rating': '4.9',
    'review_count': 84,
    'use_cases': ['chai'],
    'nutrition': {'iron_mg': '11.4'},
    'is_available': true,
    'current_lot': {
      'code': 'AJ-114',
      'remaining_kg': '310.00',
      'pressed_kg': '1240.00',
      'sulphur': 'Not detected',
      'moisture_pct': '4.1',
    },
    'variants': [
      {
        'id': 1,
        'sku': 'VAJ-SUG-BLK-500',
        'pack_size_grams': 500,
        'price': '180',
        'mrp': '210',
        'form_display': 'Block',
        'is_active': true,
        'is_available': true,
        'available_quantity': 20,
        'current_lot': {
          'code': 'AJ-114',
          'remaining_kg': '310.00',
          'pressed_kg': '1240.00',
          'sulphur': 'Not detected',
          'moisture_pct': '4.1',
        },
      },
    ],
  }),
];

void main() {
  testWidgets('iOS target uses Cupertino tab grammar without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AnakapalliApp(
        platform: TargetPlatform.iOS,
        productLoader: () async => demoProducts,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoTabScaffold), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Fresh off the pan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android target uses Material navigation without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AnakapalliApp(
        platform: TargetPlatform.android,
        productLoader: () async => demoProducts,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(CupertinoTabScaffold), findsNothing);
    expect(find.text('Fresh off the pan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
