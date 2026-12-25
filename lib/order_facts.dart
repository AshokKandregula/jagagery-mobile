// How the facts of an order are put into words. The web shop's
// src/orders/orderFacts.ts says the same; change both together.
import 'api.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _indiaOffset = Duration(hours: 5, minutes: 30);
const _steps = {
  'PENDING': 'Placed',
  'PACKED': 'Packed',
  'SHIPPED': 'Shipped',
  'DELIVERED': 'Delivered',
};
const _paymentMethods = {
  'UPI': 'UPI',
  'CARD': 'Card',
  'NETBANKING': 'Net banking',
  'COD': 'Cash on delivery',
};

/// Where a step stands on the way from placed to delivered.
enum OrderStepState { done, current, next }

String _dayOf(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// `2026-12-24` as `24 Dec 2026`.
String formatDay(String day) {
  final date = DateTime.tryParse(day);
  return date == null ? day : _dayOf(date);
}

/// A moment in Indian time, as `24 Dec 2026, 3:10 pm`. India has no summer time.
String formatTime(String moment) {
  final date = DateTime.tryParse(moment)?.toUtc().add(_indiaOffset);
  if (date == null) return moment;
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '${_dayOf(date)}, $hour:$minute ${date.hour < 12 ? 'am' : 'pm'}';
}

/// From placed to delivered; empty for a cancelled order.
List<({String label, OrderStepState state})> orderSteps(String status) {
  final reached = _steps.keys.toList().indexOf(status);
  if (reached < 0) return const [];
  return [
    for (final (index, label) in _steps.values.indexed)
      (
        label: label,
        state: switch (index.compareTo(reached)) {
          0 => OrderStepState.current,
          < 0 => OrderStepState.done,
          _ => OrderStepState.next,
        },
      ),
  ];
}

/// `BLOCK` as `Block`: an order line carries only the code.
String formName(String code) =>
    code.isEmpty ? code : code[0] + code.substring(1).toLowerCase();

/// `NETBANKING` as `Net banking`; an unknown code as it is.
String paymentMethodName(String code) => _paymentMethods[code] ?? code;

/// What was bought, in one line. No-break spaces keep size and quantity together.
String productLine(OrderHistoryProduct product) =>
    '${product.name} · ${product.formDisplay} '
    '${product.packSizeGrams}g\u00a0×\u00a0${product.quantity}';

/// Whether an amount such as `25.00` is more than nothing.
bool isAboveZero(String amount) => amount.contains(RegExp('[1-9]'));
