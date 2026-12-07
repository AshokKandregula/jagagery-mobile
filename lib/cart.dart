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

double subtotal(List<CartItem> items) =>
    items.fold(0, (sum, i) => sum + double.parse(i.price) * i.quantity);

int itemCount(List<CartItem> items) => items.fold(0, (n, i) => n + i.quantity);

double shippingFor(double sub) =>
    (sub >= kFreeShipThreshold || sub == 0) ? 0 : kShippingFlat;

/// GST preview from the rates remembered on the bag items. It ignores coupons
/// and is never sent to the API: the server works out the real tax at checkout.
double estimatedTax(List<CartItem> items) => items.fold(
  0,
  (sum, i) =>
      sum +
      double.parse(i.price) *
          i.quantity *
          (double.tryParse(i.gstRate ?? '0') ?? 0) /
          100,
);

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
