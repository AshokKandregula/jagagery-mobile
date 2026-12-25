/// The server's own words for a number it refuses.
const phoneMessage = 'Enter a 10-digit Indian mobile number.';

final _indianMobile = RegExp(r'^(?:\+91|91|0)?([6-9][0-9]{9})$');

/// `+91` and ten digits, however the number was typed; null when it is no
/// Indian mobile number.
String? indianMobile(String typed) {
  final digits = _indianMobile
      .firstMatch(typed.replaceAll(RegExp(r'[\s-]'), ''))
      ?.group(1);
  return digits == null ? null : '+91$digits';
}
