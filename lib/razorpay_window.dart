import 'dart:async';
import 'dart:convert';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'api.dart';
import 'payments.dart';

/// Razorpay's own payment window, through its Flutter plugin.
class RazorpayWindow implements CheckoutWindow {
  const RazorpayWindow();

  @override
  Future<CheckoutResult> open(
    RazorpayCheckout checkout, {
    required String method,
    required String orderCode,
  }) async {
    final result = Completer<CheckoutResult>();
    void end(CheckoutResult how) {
      if (!result.isCompleted) result.complete(how);
    }

    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse response,
    ) {
      final paymentId = response.paymentId;
      final signature = response.signature;
      // The plugin can replay an answer that belongs to an earlier order.
      if (response.orderId != checkout.razorpayOrderId) return;
      if (paymentId == null || signature == null) return;
      end(
        CheckoutSigned(
          PaymentProof(paymentId: paymentId, signature: signature),
        ),
      );
    });
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (
      PaymentFailureResponse response,
    ) {
      end(CheckoutClosed(failureReason(response.code, response.message)));
    });

    try {
      // The plugin's open() returns before it has finished, so its errors
      // arrive only in the zone.
      runZonedGuarded(
        () => razorpay.open({
          'key': checkout.keyId,
          'order_id': checkout.razorpayOrderId,
          'amount': checkout.amountPaise,
          'currency': checkout.currency,
          'name': 'Verified Anakapalli Jaggery',
          'description': 'Order $orderCode',
          // Only the method: the customer types their own phone number (DPDP).
          'prefill': {'method': method.toLowerCase()},
        }),
        (_, _) {
          if (result.isCompleted) return;
          result.completeError(
            ApiException('The payment window could not open. Try again.'),
          );
        },
      );
      return await result.future;
    } finally {
      razorpay.clear();
    }
  }
}

/// Why a payment failed, in words fit to show; empty when the customer closed
/// the window or Razorpay gives no usable reason.
String failureReason(int? code, String? message) {
  if (code == Razorpay.PAYMENT_CANCELLED || message == null) return '';
  if (message == 'undefined') return '';
  if (!message.startsWith('{')) return message;
  try {
    final body = jsonDecode(message);
    final error = body is Map ? body['error'] : null;
    final description = error is Map ? error['description'] : null;
    return description is String && description != 'undefined'
        ? description
        : '';
  } on FormatException {
    return '';
  }
}
