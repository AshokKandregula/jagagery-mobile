import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'api.dart';

/// One line in the bag. `price` stays a String (the API's Decimal); we parse it in
/// cartMath so parsing lives in exactly one place.
class CartItem {
  final int variantId;
  final String name;
  final String? sku;
  final String price;
  final int packSizeGrams;
  final String formDisplay;
  final String? lotCode;
  final int? availableQuantity;

  /// The product's GST percentage when the item was added (the API's decimal
  /// string). Null means unknown and counts as 0 in [estimatedTax].
  final String? gstRate;
  int quantity;

  CartItem({
    required this.variantId,
    required this.name,
    required this.sku,
    required this.price,
    required this.packSizeGrams,
    required this.formDisplay,
    this.lotCode,
    this.availableQuantity,
    this.gstRate,
    this.quantity = 1,
  });

  Map<String, dynamic> toOrderLine() => {
    'variant': variantId,
    'quantity': quantity,
  };
}

// Free shipping over ₹799, else flat ₹49 — mirrors the backend orders.models. The server
// still recomputes all money on checkout; these are a preview only.
const double kFreeShipThreshold = 799;
const double kShippingFlat = 49;

// Mirrors the backend's payments.models: the server adds it to a cash order.
const double kCodHandlingFee = 25;

double subtotal(List<CartItem> items) =>
    items.fold(0, (sum, i) => sum + double.parse(i.price) * i.quantity);

int itemCount(List<CartItem> items) => items.fold(0, (n, i) => n + i.quantity);

double shippingFor(double sub) =>
    (sub >= kFreeShipThreshold || sub == 0) ? 0 : kShippingFlat;

double codFeeFor(String paymentMethod) =>
    paymentMethod == 'COD' ? kCodHandlingFee : 0;

/// A GST rate string as a percentage with 2 decimals. Anything that cannot be a
/// rate (missing, unreadable, NaN, infinite, negative) counts as 0, so a bad
/// value can never produce a nonsense preview.
double gstRateValue(String? rate) {
  final value = double.tryParse(rate ?? '');
  if (value == null || !value.isFinite || value < 0) return 0;
  final hundredths = value * 100;
  return hundredths.isFinite ? hundredths.round() / 100 : 0;
}

/// GST preview from the rates remembered on the bag items. It ignores coupons
/// and is never sent to the API: the server works out the real tax at checkout.
///
/// Worked out in whole paise, each line rounded half-up before summing, the
/// way the server rounds each order line — so the preview matches it to the
/// paisa instead of drifting on values like 2.175.
double estimatedTax(List<CartItem> items) {
  var paise = 0;
  for (final item in items) {
    final pricePaise = (double.parse(item.price) * 100).round();
    final rateHundredths = (gstRateValue(item.gstRate) * 100).round();
    paise += (pricePaise * item.quantity * rateHundredths + 5000) ~/ 10000;
  }
  return paise / 100;
}

/// A preview amount for display, rounded to the paisa: whole rupees print
/// without decimals ("427"), anything else with exactly two ("247.45"), so
/// the rows of a summary add up to its total.
String formatRupees(double amount) {
  final paise = (amount * 100).round();
  if (paise % 100 == 0) return '${paise ~/ 100}';
  return (paise / 100).toStringAsFixed(2);
}

double grandTotal(List<CartItem> items) {
  final sub = subtotal(items);
  return sub + shippingFor(sub) + estimatedTax(items);
}

/// The bag. A [ChangeNotifier] so screens rebuild via [ListenableBuilder] when it changes.
/// A single shared instance ([cart]) stands in for the whole app's bag this session.
class CartModel extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => itemCount(_items);
  double get subtotalValue => subtotal(_items);

  void addVariant(Product product, Variant v, {int quantity = 1}) {
    if (!v.isActive || !v.isAvailable || v.availableQuantity <= 0) return;
    final existingIndex = _items.indexWhere((item) => item.variantId == v.id);
    if (existingIndex != -1) {
      final existing = _items[existingIndex];
      _items[existingIndex] = CartItem(
        variantId: v.id,
        name: product.name,
        sku: v.sku,
        price: v.price,
        packSizeGrams: v.packSizeGrams,
        formDisplay: v.formDisplay,
        lotCode: v.currentLot?.code,
        availableQuantity: v.availableQuantity,
        gstRate: product.gstRate,
        quantity: math.min(existing.quantity + quantity, v.availableQuantity),
      );
    } else {
      _items.add(
        CartItem(
          variantId: v.id,
          name: product.name,
          sku: v.sku,
          price: v.price,
          packSizeGrams: v.packSizeGrams,
          formDisplay: v.formDisplay,
          lotCode: v.currentLot?.code,
          availableQuantity: v.availableQuantity,
          gstRate: product.gstRate,
          quantity: math.min(quantity, v.availableQuantity),
        ),
      );
    }
    notifyListeners();
  }

  void setQuantity(int variantId, int quantity) {
    if (quantity <= 0) {
      _items.removeWhere((i) => i.variantId == variantId);
    } else {
      final item = _items.firstWhere((i) => i.variantId == variantId);
      item.quantity = item.availableQuantity == null
          ? quantity
          : math.min(quantity, item.availableQuantity!);
    }
    notifyListeners();
  }

  void remove(int variantId) {
    _items.removeWhere((i) => i.variantId == variantId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

/// The one shared bag for the running app.
final CartModel cart = CartModel();
