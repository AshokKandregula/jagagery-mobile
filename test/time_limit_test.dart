import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/api.dart';

const _address = Address(
  name: 'A',
  phone: '1',
  line: 'l',
  city: 'c',
  pincode: '531001',
  state: 's',
);

void main() {
  setUp(() => Api.baseUrlOverride = 'http://api.test');
  tearDown(() => Api.baseUrlOverride = null);

  final calls = <String, Future<Object?> Function()>{
    'the catalog': Api.fetchProducts,
    'a product': () => Api.fetchProduct(1),
    'offers': Api.fetchOffers,
    'asking for a code': () => Api.requestOtp('1'),
    'signing in': () => Api.verifyOtp(
      '1',
      '123456',
      consentFulfilment: true,
      consentMarketing: false,
    ),
    'placing an order': () =>
        Api.createOrder(items: const [], address: _address),
    'an order': () => Api.fetchOrder(1),
    'tracking': () => Api.fetchTracking(1),
    'a certificate': () => Api.fetchCertificate('AJ-1'),
    'payment options': Api.isOnlinePaymentAvailable,
    'starting a payment': () => Api.startPayment(1),
    'confirming a payment': () => Api.confirmPayment(
      1,
      const PaymentProof(paymentId: 'pay_1', signature: 's'),
    ),
  };

  for (final MapEntry(key: name, value: call) in calls.entries) {
    testWidgets('$name gives up after 30 seconds, in words', (tester) async {
      Object? error;
      final silent = MockClient((_) => Completer<http.Response>().future);
      http.runWithClient(() {
        unawaited(call().then((_) {}, onError: (Object e) => error = e));
      }, () => silent);

      await tester.pump(const Duration(seconds: 29));
      expect(error, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(error, isA<ConnectionException>());
      expect(
        '$error',
        contains(switch (name) {
          'placing an order' => 'your order may already be placed',
          'signing in' => 'if the code no longer works, ask for a new one',
          _ => 'could not reach the shop',
        }),
      );
    });

    test('$name tells a lost connection in words', () async {
      final broken = MockClient(
        (_) async => throw http.ClientException('SocketException uri=http://x'),
      );
      await expectLater(
        http.runWithClient(call, () => broken),
        throwsA(isA<ConnectionException>()),
      );
    });
  }
}
