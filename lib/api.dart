import 'dart:convert';
import 'dart:io' show Platform;

import 'package:http/http.dart' as http;

/// A single purchasable pack of a product.
class Variant {
  final int id;
  final String? sku;
  final int packSizeGrams;
  final String price;
  final String mrp;

  /// Null for a pack without a weight, or from an older backend.
  final String? unitPricePerKg;
  final String formDisplay;
  final bool isActive;
  final bool isAvailable;
  final int availableQuantity;
  final CurrentLot? currentLot;

  Variant.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      sku = j['sku'] as String?,
      packSizeGrams = j['pack_size_grams'] as int,
      price = j['price'] as String,
      mrp = (j['mrp'] ?? '') as String,
      unitPricePerKg = j['unit_price_per_kg'] as String?,
      formDisplay = (j['form_display'] ?? '') as String,
      isActive = (j['is_active'] ?? true) == true,
      isAvailable = (j['is_available'] ?? false) == true,
      availableQuantity = (j['available_quantity'] ?? 0) as int,
      currentLot = j['current_lot'] == null
          ? null
          : CurrentLot.fromJson(j['current_lot'] as Map<String, dynamic>);
}

class CurrentLot {
  final String code;
  final String bestBefore;
  final String pressedKg;
  final String remainingKg;
  final String sulphur;
  final String moisturePct;

  /// The API sends a sulphur result only for a lot that has a lab report.
  bool get hasLabReport => sulphur.isNotEmpty;

  CurrentLot.fromJson(Map<String, dynamic> j)
    : code = (j['code'] ?? '') as String,
      bestBefore = (j['best_before'] ?? '') as String,
      pressedKg = (j['pressed_kg'] ?? '0') as String,
      remainingKg = (j['remaining_kg'] ?? '0') as String,
      sulphur = (j['sulphur'] ?? '') as String,
      moisturePct = (j['moisture_pct'] ?? '') as String;
}

/// A sellable jaggery product with its variants nested.
class Product {
  final int id;
  final String name;
  final String description;
  final String subtitle;
  final String rating;
  final int reviewCount;
  final bool isAvailable;

  /// GST percentage as the API's decimal string (e.g. `"5.00"`). An older
  /// backend does not send it; that reads as `'0'`.
  final String gstRate;

  /// Empty when nobody has recorded it.
  final String countryOfOrigin;

  /// Set only while the certificate is valid.
  final OrganicCertificate? organicCertificate;
  final List<String> useCases;
  final Map<String, dynamic> nutrition;
  final CurrentLot? currentLot;
  final List<Variant> variants;

  Product.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      name = j['name'] as String,
      description = (j['description'] ?? '') as String,
      subtitle = (j['subtitle'] ?? '') as String,
      rating = (j['rating'] ?? '0.0') as String,
      reviewCount = (j['review_count'] ?? 0) as int,
      isAvailable = (j['is_available'] ?? false) == true,
      gstRate = (j['gst_rate'] ?? '0') as String,
      countryOfOrigin = (j['country_of_origin'] ?? '') as String,
      organicCertificate = j['organic_certificate'] == null
          ? null
          : OrganicCertificate.fromJson(
              j['organic_certificate'] as Map<String, dynamic>,
            ),
      useCases = ((j['use_cases'] ?? []) as List).cast<String>(),
      nutrition = ((j['nutrition'] ?? {}) as Map).cast<String, dynamic>(),
      currentLot = j['current_lot'] == null
          ? null
          : CurrentLot.fromJson(j['current_lot'] as Map<String, dynamic>),
      variants = ((j['variants'] ?? []) as List)
          .map((v) => Variant.fromJson(v as Map<String, dynamic>))
          .toList();

  /// The pack shown first: prefer sellable stock, then a still-active catalog pack.
  Variant? get preferredVariant {
    for (final variant in variants) {
      if (variant.isActive && variant.isAvailable) return variant;
    }
    for (final variant in variants) {
      if (variant.isActive) return variant;
    }
    return variants.isEmpty ? null : variants.first;
  }
}

/// The proof behind the word organic (`OrganicCertificate` of the contract).
class OrganicCertificate {
  final String number;
  final String certifier;
  final String validUntilOn;

  OrganicCertificate.fromJson(Map<String, dynamic> j)
    : number = j['number'] as String,
      certifier = j['certifier'] as String,
      validUntilOn = j['valid_until_on'] as String;
}

/// The shop's own facts (`Seller` of the contract). An empty text is a fact the
/// shop has not given yet.
class Seller {
  final String packerName;
  final String packerAddress;
  final String customerCarePhone;
  final String customerCareEmail;
  final String fssaiLicence;

  Seller.fromJson(Map<String, dynamic> j)
    : packerName = (j['packer_name'] ?? '') as String,
      packerAddress = (j['packer_address'] ?? '') as String,
      customerCarePhone = (j['customer_care_phone'] ?? '') as String,
      customerCareEmail = (j['customer_care_email'] ?? '') as String,
      fssaiLicence = (j['fssai_licence'] ?? '') as String;
}

/// One line on a placed order (price snapshotted server-side).
class OrderItem {
  final int id;

  /// The pack that was bought; null from an older backend.
  final int? variantId;
  final String productName;
  final String? variantSku;
  final int quantity;
  final String unitPrice;
  final String lineTotal;
  final int packSizeGrams;
  final String? lotCode;

  /// The form's code, such as `BLOCK`.
  final String form;
  final String taxRate;
  final String taxAmount;

  OrderItem.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      variantId = j['variant'] as int?,
      productName = (j['product_name'] ?? '') as String,
      variantSku = j['variant_sku'] as String?,
      quantity = j['quantity'] as int,
      unitPrice = j['unit_price'] as String,
      lineTotal = j['line_total'] as String,
      packSizeGrams = (j['pack_size_grams'] ?? 0) as int,
      lotCode = j['lot_code'] as String?,
      form = (j['form'] ?? '') as String,
      taxRate = (j['tax_rate'] ?? '0.00') as String,
      taxAmount = (j['tax_amount'] ?? '0.00') as String;
}

/// A placed order (the checkout response and the confirmation screen's data).
class Order {
  final int id;
  final String code;
  final String status;
  final String statusDisplay;
  final String subtotal;
  final String discount;
  final String shipping;

  /// GST the server charged on this order; `'0.00'` when the field is absent
  /// (orders from an older backend).
  final String tax;
  final String total;
  final List<OrderItem> items;
  final String reservedKg;

  /// `UPI`, `CARD`, `NETBANKING` or `COD`; empty from an older backend.
  final String paymentMethod;

  final String couponCode;
  final String createdAt;
  final String shipName;
  final String shipPhone;

  /// Street, city, state and pincode in one line.
  final String shipAddress;

  /// True while an online order is unpaid (the server's `payment_due_at`).
  final bool isAwaitingPayment;

  /// True for an order that will be packed: neither unpaid nor cancelled.
  bool get isConfirmed => !isAwaitingPayment && !isCancelled;
  bool get isCancelled => status == 'CANCELLED';

  Order.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      code = j['code'] as String,
      status = j['status'] as String,
      statusDisplay = (j['status_display'] ?? '') as String,
      subtotal = j['subtotal'] as String,
      discount = j['discount'] as String,
      shipping = j['shipping'] as String,
      tax = (j['tax'] ?? '0.00') as String,
      total = j['total'] as String,
      reservedKg = (j['reserved_kg'] ?? '0.00') as String,
      paymentMethod = (j['payment_method'] ?? '') as String,
      isAwaitingPayment = j['payment_due_at'] != null,
      couponCode = (j['coupon_code'] ?? '') as String,
      createdAt = (j['created_at'] ?? '') as String,
      shipName = (j['ship_name'] ?? '') as String,
      shipPhone = (j['ship_phone'] ?? '') as String,
      shipAddress =
          '${j['ship_line'] ?? ''}, ${j['ship_city'] ?? ''}, '
          '${j['ship_state'] ?? ''} ${j['ship_pincode'] ?? ''}',
      items = ((j['items'] ?? []) as List)
          .map((i) => OrderItem.fromJson(i as Map<String, dynamic>))
          .toList();
}

/// One product and pack size of a past order.
class OrderHistoryProduct {
  final String name;
  final String formDisplay;
  final int packSizeGrams;
  final int quantity;

  OrderHistoryProduct.fromJson(Map<String, dynamic> j)
    : name = j['name'] as String,
      formDisplay = j['form_display'] as String,
      packSizeGrams = j['pack_size_grams'] as int,
      quantity = j['quantity'] as int;
}

/// One past order in the list. [amount] is what the customer pays, the cash on
/// delivery fee included.
class OrderHistoryRow {
  final int id;
  final String code;
  final String createdAt;
  final String statusDisplay;
  final String paymentStateDisplay;
  final String amount;
  final List<OrderHistoryProduct> products;

  /// True only while the server takes a payment for this order.
  final bool canPayNow;

  OrderHistoryRow.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      code = j['code'] as String,
      createdAt = j['created_at'] as String,
      statusDisplay = j['status_display'] as String,
      paymentStateDisplay = j['payment_state_display'] as String,
      canPayNow = j['payment_state'] == _awaitingPayment,
      amount = j['amount'] as String,
      products = (j['products'] as List)
          .map((p) => OrderHistoryProduct.fromJson(p as Map<String, dynamic>))
          .toList();
}

/// `PaymentStateEnum` of the contract: the one state in which Pay now is offered.
const _awaitingPayment = 'AWAITING_PAYMENT';

/// A page of past orders; [nextBefore] asks for the older ones.
class OrderHistoryPage {
  final List<OrderHistoryRow> results;
  final int? nextBefore;

  OrderHistoryPage.fromJson(Map<String, dynamic> j)
    : results = (j['results'] as List)
          .map((row) => OrderHistoryRow.fromJson(row as Map<String, dynamic>))
          .toList(),
      nextBefore = j['next_before'] as int?;
}

/// Money going back to the customer.
class OrderRefund {
  final String amount;
  final String statusDisplay;

  OrderRefund.fromJson(Map<String, dynamic> j)
    : amount = j['amount'] as String,
      statusDisplay = j['status_display'] as String;
}

/// How one order is paid. [amount] is the order total plus [handlingFee].
class OrderPayment {
  final String stateDisplay;
  final String amount;
  final String handlingFee;
  final String? paidAt;
  final String reference;
  final List<OrderRefund> refunds;

  /// True only while the server takes a payment for this order.
  final bool canPayNow;

  /// What it costs in cash, the fee included; null when it cannot be switched.
  final String? cashOnDeliveryAmount;

  OrderPayment.fromJson(Map<String, dynamic> j)
    : stateDisplay = j['payment_state_display'] as String,
      canPayNow = j['payment_state'] == _awaitingPayment,
      amount = j['amount'] as String,
      handlingFee = j['handling_fee'] as String,
      paidAt = j['paid_at'] as String?,
      reference = j['reference'] as String,
      cashOnDeliveryAmount = j['cash_on_delivery_amount'] as String?,
      refunds = (j['refunds'] as List)
          .map((r) => OrderRefund.fromJson(r as Map<String, dynamic>))
          .toList();
}

/// Whether an order can be cancelled, and what happened if it was.
class OrderCancellation {
  final bool canCancel;
  final List<({String code, String label})> reasons;

  /// Before a cancel what would go back; after it all that goes back.
  final String refundAmount;
  final bool hasNothingToRefund;
  final String refundStateDisplay;
  final String? cancelledAt;
  final String cancelledText;

  OrderCancellation.fromJson(Map<String, dynamic> j)
    : canCancel = j['can_cancel'] as bool,
      reasons = [
        for (final reason in j['reasons'] as List)
          (code: reason['code'] as String, label: reason['label'] as String),
      ],
      refundAmount = j['refund_amount'] as String,
      hasNothingToRefund = j['refund_state'] == 'NOTHING_TO_REFUND',
      refundStateDisplay = j['refund_state_display'] as String,
      cancelledAt = j['cancelled_at'] as String?,
      cancelledText = j['cancelled_text'] as String;
}

/// What Razorpay's window needs, as the server prepared it. The amount is the
/// server's, in whole paise, and is only passed on.
class RazorpayCheckout {
  final String keyId;
  final String razorpayOrderId;
  final int amountPaise;
  final String currency;

  /// The phone number to fill in; null unless the shop allows sending it.
  final String? contact;

  RazorpayCheckout.fromJson(Map<String, dynamic> j)
    : keyId = j['key_id'] as String,
      razorpayOrderId = j['razorpay_order_id'] as String,
      amountPaise = j['amount_paise'] as int,
      currency = j['currency'] as String,
      contact = j['contact'] as String?;
}

/// `PaymentStatusEnum` of the contract; [unknown] is a status newer than this app.
enum PaymentStatus {
  pending('PENDING'),
  paid('PAID'),
  failed('FAILED'),
  unknown('');

  const PaymentStatus(this.code);
  final String code;

  static PaymentStatus fromCode(String code) =>
      values.firstWhere((status) => status.code == code, orElse: () => unknown);
}

/// What an order owes. [checkout] is set while it can be paid online now.
class Payment {
  final int id;
  final bool isCashOnDelivery;
  final PaymentStatus status;
  final RazorpayCheckout? checkout;

  Payment.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      isCashOnDelivery = j['provider'] == 'COD',
      status = PaymentStatus.fromCode(j['status'] as String),
      checkout = j['checkout'] == null
          ? null
          : RazorpayCheckout.fromJson(j['checkout'] as Map<String, dynamic>);

  /// Nothing left for the customer to do: paid, or cash on delivery.
  bool get isSettled => isCashOnDelivery || status == PaymentStatus.paid;
}

/// Razorpay's signed answer, checked by the server.
class PaymentProof {
  const PaymentProof({required this.paymentId, required this.signature});
  final String paymentId;
  final String signature;

  Map<String, dynamic> toJson() => {
    'razorpay_payment_id': paymentId,
    'razorpay_signature': signature,
  };
}

/// One stop in a parcel's journey.
class TrackingEvent {
  final String label;
  final String detail;
  final String happenedAt;

  TrackingEvent.fromJson(Map<String, dynamic> j)
    : label = (j['label'] ?? '') as String,
      detail = (j['detail'] ?? '') as String,
      happenedAt = (j['happened_at'] ?? '') as String;
}

/// Order status + parcel + timeline (customer tracking endpoint).
class Tracking {
  final String order;
  final String statusDisplay;
  final String? courier;
  final String? awb;
  final String? shipmentStatus;
  final String? expectedDelivery;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;
  final List<OrderItem> items;
  final List<TrackingEvent> events;

  Tracking.fromJson(Map<String, dynamic> j)
    : order = (j['order'] ?? '') as String,
      statusDisplay = (j['status_display'] ?? '') as String,
      courier = j['shipment']?['courier'] as String?,
      awb = j['shipment']?['awb'] as String?,
      shipmentStatus = j['shipment']?['status_display'] as String?,
      expectedDelivery = j['shipment']?['expected_delivery'] as String?,
      deliveryPartnerName = j['shipment']?['delivery_partner_name'] as String?,
      deliveryPartnerPhone =
          j['shipment']?['delivery_partner_phone'] as String?,
      items = ((j['items'] ?? []) as List)
          .map((i) => OrderItem.fromJson(i as Map<String, dynamic>))
          .toList(),
      events = ((j['shipment']?['events'] ?? []) as List)
          .map((e) => TrackingEvent.fromJson(e as Map<String, dynamic>))
          .toList();
}

class Certificate {
  final String lot;
  final String pressedOn;
  final String bestBefore;
  final String mill;
  final String farms;
  final String sulphur;
  final String moisturePct;
  final String lab;
  final String reportDate;
  final String fssaiLicence;
  final List<TrackingEvent> productionLog;

  Certificate.fromJson(Map<String, dynamic> j)
    : lot = (j['lot'] ?? '') as String,
      pressedOn = (j['pressed_on'] ?? '') as String,
      bestBefore = (j['best_before'] ?? '') as String,
      mill = (j['mill'] ?? '') as String,
      farms = (j['farms'] ?? '') as String,
      sulphur = (j['sulphur'] ?? '') as String,
      moisturePct = (j['moisture_pct'] ?? '').toString(),
      lab = (j['lab'] ?? '') as String,
      reportDate = (j['report_date'] ?? '') as String,
      fssaiLicence = (j['fssai_licence'] ?? '') as String,
      productionLog = ((j['production_log'] ?? []) as List)
          .map(
            (step) => TrackingEvent.fromJson({
              'label': step['label'],
              'detail': step['detail'],
              'happened_at': step['happened_on'],
            }),
          )
          .toList();
}

/// Where the delivery goes (posted at checkout).
class Address {
  final String name, phone, line, city, pincode, state;
  const Address({
    required this.name,
    required this.phone,
    required this.line,
    required this.city,
    required this.pincode,
    required this.state,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'line': line,
    'city': city,
    'pincode': pincode,
    'state': state,
  };
}

/// A discount code staff chose to advertise (public `GET /api/offers/`).
/// Display only: whether it applies, and for how much, is decided by the server
/// at checkout.
class Offer {
  final String code;
  final int? percentOff;
  final String? amountOff;
  final String minSubtotal;

  Offer.fromJson(Map<String, dynamic> j)
    : code = j['code'] as String,
      percentOff = j['percent_off'] as int?,
      amountOff = j['amount_off'] as String?,
      minSubtotal = (j['min_subtotal'] ?? '0') as String;

  /// "10% off orders over ₹500" / "₹50 off". Amounts arrive as decimal strings
  /// (₹) and are only formatted here, never used to work out a total.
  String get label {
    String rupees(String value) =>
        '₹${(double.tryParse(value) ?? 0).toStringAsFixed(0)}';
    final gives = (percentOff ?? 0) > 0
        ? '$percentOff% off'
        : amountOff != null
        ? '${rupees(amountOff!)} off'
        : 'Discount';
    final hasMinimum = (double.tryParse(minSubtotal) ?? 0) > 0;
    return hasMinimum ? '$gives orders over ${rupees(minSubtotal)}' : gives;
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// The shop could not be reached: whether the request arrived is unknown.
class ConnectionException extends ApiException {
  ConnectionException([
    super.message =
        'We could not reach the shop. Check your connection and try again.',
  ]);
}

/// The customer is signed out, or their sign-in is no longer valid.
class SignedOutException extends ApiException {
  SignedOutException() : super('Please sign in to see your orders.');
}

/// The server will never take a payment for this order: it has to be placed
/// again.
class OrderNotPayableException extends ApiException {
  OrderNotPayableException(super.message);
}

/// No code was sent: a limit was reached.
class SignInLimitException extends ApiException {
  SignInLimitException(super.message, {required this.retryAfter});
  final Duration retryAfter;
}

class Api {
  /// The customer's auth token once signed in (phone-OTP). Held for the session.
  static String? authToken;

  /// The phone number that signed in, to show whose session it is.
  static String? signedInPhone;
  static String? baseUrlOverride;
  static bool get isSignedIn => authToken != null;

  /// Changes with every sign-out, so a screen can tell that what it holds was
  /// loaded for someone who has left.
  static int signOutCount = 0;

  /// Forgets the session on this phone only.
  static void forgetSession() {
    authToken = null;
    signedInPhone = null;
    signOutCount++;
  }

  /// Base URL differs per platform: the Android emulator reaches the host machine
  /// at 10.0.2.2; the iOS simulator can use localhost directly.
  static String get baseUrl {
    if (baseUrlOverride != null) return baseUrlOverride!;
    if (Platform.isAndroid) return 'http://10.0.2.2:8000';
    return 'http://localhost:8000';
  }

  /// A phone coming back from a UPI app may hold a dead connection.
  static const _patience = Duration(seconds: 30);

  /// For a server that does not say when another code can be asked for.
  static const _resendWait = Duration(seconds: 30);

  static Map<String, String> _headers() => {
    'Content-Type': 'application/json',
    if (authToken != null) 'Authorization': 'Token $authToken',
  };

  /// Sends a request; a lost connection becomes words instead of an address.
  static Future<http.Response> _reach(Future<http.Response> request) async {
    try {
      return await request;
    } on ApiException {
      rethrow;
    } on Exception {
      throw ConnectionException();
    }
  }

  static String _detail(http.Response res, String fallback) {
    try {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return (data['detail'] as String?) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  /// Reads something of the signed-in customer; a rejected sign-in is forgotten.
  static Future<Map<String, dynamic>> _readOwn(
    String path,
    String fallback,
  ) async {
    final res = await _reach(
      http
          .get(Uri.parse('$baseUrl$path'), headers: _headers())
          .timeout(_patience),
    );
    if (res.statusCode == 401) {
      forgetSession();
      throw SignedOutException();
    }
    if (res.statusCode != 200) throw ApiException(_detail(res, fallback));
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  /// Changes something of the signed-in customer.
  static Future<void> _changeOwn(
    String path,
    Map<String, String> body,
    String fallback,
  ) async {
    final res = await _reach(
      http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _headers(),
            body: jsonEncode(body),
          )
          .timeout(_patience),
    );
    if (res.statusCode == 401) {
      forgetSession();
      throw SignedOutException();
    }
    if (res.statusCode != 200) throw ApiException(_detail(res, fallback));
  }

  static Future<List<Product>> fetchProducts({String? form}) async {
    final query = form != null && form.isNotEmpty ? '?form=$form' : '';
    final res = await http.get(Uri.parse('$baseUrl/api/products/$query'));
    if (res.statusCode != 200) {
      throw ApiException('Catalog request failed: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as List;
    return data
        .map((p) => Product.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  static Future<Product> fetchProduct(int id) async {
    final res = await http.get(Uri.parse('$baseUrl/api/products/$id/'));
    if (res.statusCode != 200) {
      throw ApiException('Product not found (${res.statusCode}).');
    }
    return Product.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// `GET /api/seller/`: the shop's own facts. Public.
  static Future<Seller> fetchSeller() async {
    const words = 'We could not load the packer’s details.';
    final http.Response res;
    try {
      res = await _reach(
        http.get(Uri.parse('$baseUrl/api/seller/')).timeout(_patience),
      );
    } on ConnectionException {
      throw ConnectionException(words);
    }
    if (res.statusCode != 200) throw ApiException(words);
    final Object? body;
    try {
      body = jsonDecode(res.body);
    } on FormatException {
      throw ApiException(words);
    }
    if (body is! Map<String, dynamic>) throw ApiException(words);
    return Seller.fromJson(body);
  }

  /// Advertised discount codes. Public: no auth header is sent.
  static Future<List<Offer>> fetchOffers() async {
    final res = await http.get(Uri.parse('$baseUrl/api/offers/'));
    if (res.statusCode != 200) {
      throw ApiException('Offers request failed: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as List;
    return data.map((o) => Offer.fromJson(o as Map<String, dynamic>)).toList();
  }

  // --- Customer auth (phone OTP) --------------------------------------------
  /// Sends a code; returns the wait before another one can be asked for.
  static Future<Duration> requestOtp(String phone) async {
    final res = await _reach(
      http
          .post(
            Uri.parse('$baseUrl/api/auth/otp/request/'),
            headers: _headers(),
            body: jsonEncode({'phone': phone}),
          )
          .timeout(_patience),
    );
    if (res.statusCode == 429) {
      throw SignInLimitException(
        _detail(res, 'Could not send the code. Please try again later.'),
        retryAfter: _retryAfter(res),
      );
    }
    if (res.statusCode != 201) {
      throw ApiException(_detail(res, 'Could not send the code.'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final wait = data['resend_in'] as int?;
    return wait == null ? _resendWait : Duration(seconds: wait);
  }

  /// A proxy in front of the shop can answer 429 too, without our JSON.
  static Duration _retryAfter(http.Response res) {
    try {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return Duration(seconds: data['retry_after'] as int);
    } catch (_) {
      return _resendWait;
    }
  }

  /// Forgets the session here in every case, and ends it on the server. Throws
  /// when the server did not confirm that.
  static Future<void> signOut() async {
    final headers = _headers();
    forgetSession();
    final res = await _reach(
      http
          .post(Uri.parse('$baseUrl/api/auth/sign-out/'), headers: headers)
          .timeout(_patience),
    );
    // 401: the session had already ended.
    if (res.statusCode != 204 && res.statusCode != 401) {
      throw ApiException(_detail(res, 'Could not sign out.'));
    }
  }

  /// Verifies the code + DPDP consents, stores the returned token, returns it.
  static Future<String> verifyOtp(
    String phone,
    String code, {
    required bool consentFulfilment,
    required bool consentMarketing,
  }) async {
    final res = await _reach(
      http
          .post(
            Uri.parse('$baseUrl/api/auth/otp/verify/'),
            headers: _headers(),
            body: jsonEncode({
              'phone': phone,
              'code': code,
              'consent_fulfilment': consentFulfilment,
              'consent_marketing': consentMarketing,
            }),
          )
          .timeout(_patience),
    );
    if (res.statusCode != 200) {
      throw ApiException(_detail(res, 'That code did not work.'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final token = data['token'] as String;
    authToken = token;
    signedInPhone = phone;
    return token;
  }

  // --- Checkout + read ------------------------------------------------------
  static Future<Order> createOrder({
    required List<Map<String, dynamic>> items,
    required Address address,
    String? coupon,
    String paymentMethod = 'UPI',
  }) async {
    final http.Response res;
    try {
      res = await _reach(
        http.post(
          Uri.parse('$baseUrl/api/orders/'),
          headers: _headers(),
          body: jsonEncode({
            'items': items,
            'address': address.toJson(),
            if (coupon != null && coupon.isNotEmpty) 'coupon': coupon,
            'payment_method': paymentMethod,
          }),
        ),
      );
    } on ConnectionException {
      // Trying again could place a second order.
      throw ConnectionException(
        'We did not hear back, so your order may already be placed. Ask the mill before ordering again.',
      );
    }
    if (res.statusCode == 401) {
      throw ApiException('Please sign in to place your order.');
    }
    if (res.statusCode != 201) {
      throw ApiException(_detail(res, 'Checkout failed.'));
    }
    return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<Order> fetchOrder(int id) async {
    return Order.fromJson(
      await _readOwn('/api/orders/$id/', 'Could not load the order.'),
    );
  }

  /// `GET /api/order-history/`: your own orders, newest first. [before]
  /// continues from the last page's `nextBefore`.
  static Future<OrderHistoryPage> fetchOrderHistory({int? before}) async {
    final query = before == null ? '' : '?before=$before';
    return OrderHistoryPage.fromJson(
      await _readOwn(
        '/api/order-history/$query',
        'Could not load your orders.',
      ),
    );
  }

  /// `GET /api/orders/{id}/payment/`: its fee, its state and its refunds.
  static Future<OrderPayment> fetchOrderPayment(int orderId) async {
    return OrderPayment.fromJson(
      await _readOwn(
        '/api/orders/$orderId/payment/',
        'Could not load how this order is paid.',
      ),
    );
  }

  /// `GET /api/orders/{id}/cancellation/`: may it be cancelled, or how it was.
  static Future<OrderCancellation> fetchCancellation(int orderId) async {
    return OrderCancellation.fromJson(
      await _readOwn(
        '/api/orders/$orderId/cancellation/',
        'Could not load whether this order can be cancelled.',
      ),
    );
  }

  /// `POST /api/orders/{id}/cancellation/`: cancel the whole order. Sending it
  /// again changes nothing and refunds nothing twice.
  static Future<void> cancelOrder(int orderId, String reason) => _changeOwn(
    '/api/orders/$orderId/cancellation/',
    {'reason': reason},
    'Could not cancel this order.',
  );

  /// `POST /api/orders/{id}/cash-on-delivery/`: pay an unpaid order in cash.
  static Future<void> switchToCash(int orderId) => _changeOwn(
    '/api/orders/$orderId/cash-on-delivery/',
    const {},
    'Could not change how this order is paid.',
  );

  static Future<Tracking> fetchTracking(int orderId) async {
    return Tracking.fromJson(
      await _readOwn(
        '/api/orders/$orderId/tracking/',
        'Could not load tracking.',
      ),
    );
  }

  static Future<Certificate> fetchCertificate(String lot) async {
    final res = await _reach(
      http.get(
        Uri.parse(
          '$baseUrl/api/batches/${Uri.encodeComponent(lot)}/certificate/',
        ),
      ),
    );
    if (res.statusCode != 200) {
      throw ApiException(_detail(res, 'Certificate is not ready yet.'));
    }
    return Certificate.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// `GET /api/payments/options/`: whether online payment works at all.
  static Future<bool> isOnlinePaymentAvailable() async {
    final res = await http.get(Uri.parse('$baseUrl/api/payments/options/'));
    if (res.statusCode != 200) {
      throw ApiException('Payment options failed: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['is_online_available'] as bool;
  }

  /// `POST /api/payments/`: start paying, or pay again for the same order.
  static Future<Payment> startPayment(int orderId) async {
    final res = await _reach(
      http
          .post(
            Uri.parse('$baseUrl/api/payments/'),
            headers: _headers(),
            body: jsonEncode({'order': orderId}),
          )
          .timeout(_patience),
    );
    if (res.statusCode == 400) {
      throw OrderNotPayableException(
        _detail(res, 'This order cannot be paid. Please place it again.'),
      );
    }
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiException(
        _detail(res, 'Order saved, but payment could not start.'),
      );
    }
    return Payment.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// `POST /api/payments/{id}/confirm/`: hand in Razorpay's proof.
  static Future<Payment> confirmPayment(int id, PaymentProof proof) async {
    final res = await _reach(
      http
          .post(
            Uri.parse('$baseUrl/api/payments/$id/confirm/'),
            headers: _headers(),
            body: jsonEncode(proof.toJson()),
          )
          .timeout(_patience),
    );
    if (res.statusCode != 200) {
      throw ApiException(_detail(res, 'Payment confirmation is pending.'));
    }
    return Payment.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }
}
