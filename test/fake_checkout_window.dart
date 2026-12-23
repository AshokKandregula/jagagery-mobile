import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/payments.dart';

/// Stands in for Razorpay's window: records how it was opened and ends the way
/// the test says. No test reaches Razorpay.
class FakeCheckoutWindow implements CheckoutWindow {
  FakeCheckoutWindow.paid()
    : ending = const CheckoutSigned(
        PaymentProof(paymentId: 'pay_1', signature: 'signed'),
      );
  FakeCheckoutWindow.closed([String reason = ''])
    : ending = CheckoutClosed(reason);

  CheckoutResult ending;
  final List<({RazorpayCheckout checkout, String method, String orderCode})>
  opened = [];

  @override
  Future<CheckoutResult> open(
    RazorpayCheckout checkout, {
    required String method,
    required String orderCode,
  }) async {
    opened.add((checkout: checkout, method: method, orderCode: orderCode));
    return ending;
  }
}
