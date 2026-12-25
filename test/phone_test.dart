import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/phone.dart';

void main() {
  test('every usual way of writing a mobile number gives one form', () {
    for (final typed in [
      '9845022319',
      '98450 22319',
      '+91 98450-22319',
      '919845022319',
      '09845022319',
    ]) {
      expect(indianMobile(typed), '+919845022319', reason: typed);
    }
  });

  test('anything else is not a mobile number', () {
    for (final typed in [
      '',
      '984502231',
      '98450223199',
      '5845022319',
      '+449845022319',
      '9845022319x',
    ]) {
      expect(indianMobile(typed), isNull, reason: typed);
    }
  });
}
