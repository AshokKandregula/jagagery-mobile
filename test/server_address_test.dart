import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/app.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'the first screen says that the app has no address: $platform',
      (tester) async {
        await tester.pumpWidget(
          AnakapalliApp(
            platform: platform,
            productLoader: () async => throw ApiException(noShopAddress),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(noShopAddress), findsOneWidget);
      },
    );
  }

  String address(
    String built, {
    bool isRelease = true,
    bool isAndroid = true,
  }) => serverAddress(built: built, isRelease: isRelease, isAndroid: isAndroid);

  test('a build talks to the address it was made with', () {
    for (final isRelease in [true, false]) {
      expect(
        address('https://shop.example.com', isRelease: isRelease),
        'https://shop.example.com',
      );
    }
    expect(address('https://shop.example.com/'), 'https://shop.example.com');
    expect(
      address('https://shop.example.com:8443'),
      'https://shop.example.com:8443',
    );
    expect(address('https://Shop.example.com:443'), 'https://shop.example.com');
  });

  test('a release build without a safe address reaches nobody', () {
    for (final built in [
      '',
      'http://shop.example.com',
      'shop.example.com',
      'https://',
      'https://shop.example.com/api',
      'https://shop.example.com?x=1',
      'https://shop.example.com#x',
      'https://name@shop.example.com',
      'https://shop example.com',
    ]) {
      expect(
        () => address(built),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            noShopAddress,
          ),
        ),
        reason: 'built with "$built"',
      );
    }
  });

  test('a debug build may use plain HTTP, and finds the PC by itself', () {
    expect(
      address('http://192.168.1.20:8000', isRelease: false),
      'http://192.168.1.20:8000',
    );
    expect(address('', isRelease: false), 'http://10.0.2.2:8000');
    expect(
      address('', isRelease: false, isAndroid: false),
      'http://localhost:8000',
    );
  });

  test('a mistyped address is refused in a debug build too', () {
    expect(
      () => address('shop.example.com', isRelease: false),
      throwsA(isA<ApiException>()),
    );
  });
}
