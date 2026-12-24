import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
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

    void fail(String message) {
      if (!result.isCompleted) result.completeError(ApiException(message));
    }

    // On Android the plugin replays an answer that arrived while the app was
    // closed, as soon as anyone listens. This listener takes it, so that it
    // cannot end this payment; the server learns of that one by itself.
    Razorpay().on('earlier payment', (_) {});

    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse response,
    ) {
      final paymentId = response.paymentId;
      final signature = response.signature;
      if (paymentId == null || signature == null) {
        return fail(paymentNotConfirmed);
      }
      end(
        CheckoutSigned(
          PaymentProof(paymentId: paymentId, signature: signature),
        ),
      );
    });
    // 'error' is what the plugin emits for an answer it does not know.
    for (final event in [Razorpay.EVENT_PAYMENT_ERROR, 'error']) {
      razorpay.on(event, (PaymentFailureResponse response) {
        end(CheckoutClosed(failureReason(response.code, response.message)));
      });
    }
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse _) {
      end(const CheckoutClosed(''));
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
          // No email, and the phone only when the server hands it over (DPDP,
          // least data). Razorpay's docs say it opens on this method only when
          // both are given, else on its first screen.
          'prefill': {
            'method': method.toLowerCase(),
            if (checkout.contact case final contact?) 'contact': contact,
          },
        }),
        (error, _) => fail(
          error is PlatformException || error is MissingPluginException
              ? 'The payment window could not open. Check your connection and try again.'
              : paymentNotConfirmed,
        ),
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
