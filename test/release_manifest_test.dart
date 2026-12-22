import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the release build may use the internet', () {
    // Debug and profile builds have their own manifest; a release has only this.
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(
      manifest.replaceAll(RegExp('<!--.*?-->', dotAll: true), ''),
      contains('<uses-permission android:name="android.permission.INTERNET"/>'),
    );
  });

  test('iOS may ask which UPI apps are installed', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('LSApplicationQueriesSchemes'));
    for (final scheme in ['tez', 'phonepe', 'paytmmp', 'bhim', 'credpay']) {
      expect(plist, contains('<string>$scheme</string>'));
    }
  });
}
