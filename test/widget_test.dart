// Basic smoke test for the Anakapalli mobile app.
import 'package:flutter_test/flutter_test.dart';

import 'package:jagagery_mobile/main.dart';

void main() {
  testWidgets('App builds without throwing', (WidgetTester tester) async {
    await tester.pumpWidget(const AnakapalliApp());
    expect(find.byType(AnakapalliApp), findsOneWidget);
  });
}
