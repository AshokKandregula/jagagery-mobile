import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('our release build asks for the internet and nothing else', () {
    // Debug and profile builds have their own manifest; a release has only this
    // one and what the packages add (docs/RELEASE.md).
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync().replaceAll(RegExp('<!--.*?-->', dotAll: true), '');
    expect(
      RegExp(r'<uses-permission[^>]*>').allMatches(manifest).map((m) => m[0]),
      ['<uses-permission android:name="android.permission.INTERNET"/>'],
    );
    expect(manifest, isNot(contains('usesCleartextTraffic')));
    expect(manifest, isNot(contains('networkSecurityConfig')));
  });

  test('iOS is not told to allow plain HTTP', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, isNot(contains('NSAppTransportSecurity')));
  });

  test('iOS may ask which UPI apps are installed', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('LSApplicationQueriesSchemes'));
    for (final scheme in ['tez', 'phonepe', 'paytmmp', 'bhim', 'credpay']) {
      expect(plist, contains('<string>$scheme</string>'));
    }
  });
}
