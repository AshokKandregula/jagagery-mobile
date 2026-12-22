import 'api.dart';

/// Shown when the server has no Razorpay keys; the same words as the website.
const onlineNotAvailable =
    'Online payment is not available right now. You can order with cash on delivery.';

/// Shown when money may be on its way but the server cannot say so yet.
const paymentNotConfirmed =
    'Your bank has not confirmed this payment yet. Check again in a minute before paying again.';

const _payAgain = 'You can pay again for the same order.';

/// How the payment window ended.
sealed class CheckoutResult {
  const CheckoutResult();
}

/// The customer paid, and Razorpay signed it. The server still has to agree.
class CheckoutSigned extends CheckoutResult {
  const CheckoutSigned(this.proof);
  final PaymentProof proof;
}

/// Nothing was paid. [reason] is why the last try failed, or empty.
class CheckoutClosed extends CheckoutResult {
  const CheckoutClosed(this.reason);
  final String reason;
}

/// Opens Razorpay's payment window. An interface so tests never load the plugin.
abstract interface class CheckoutWindow {
  Future<CheckoutResult> open(
    RazorpayCheckout checkout, {
    required String method,
    required String orderCode,
  });
}

/// The one way to pay for an order, used by checkout and by the order page.
/// Returns only when the order is paid, or placed with cash on delivery;
/// otherwise throws an [ApiException] with what to tell the customer.
Future<void> payForOrder(Order order, CheckoutWindow window) async {
  // Starting again is safe: the server first asks Razorpay whether an earlier
  // try went through.
  final payment = await Api.startPayment(order.id);
  if (payment.isSettled) return;
  final checkout = payment.checkout;
  if (checkout == null) throw ApiException(paymentNotConfirmed);

  final result = await window.open(
    checkout,
    method: order.paymentMethod,
    orderCode: order.code,
  );
  switch (result) {
    case CheckoutClosed(:final reason):
      final why = reason.isEmpty ? 'The payment was not finished.' : reason;
      throw ApiException('$why $_payAgain');
    case CheckoutSigned(:final proof):
      final Payment confirmed;
      try {
        confirmed = await Api.confirmPayment(payment.id, proof);
      } on ApiException {
        rethrow;
      } on Exception {
        // The connection dropped after the customer paid.
        throw ApiException(paymentNotConfirmed);
      }
      if (!confirmed.isSettled) throw ApiException(paymentNotConfirmed);
  }
}
