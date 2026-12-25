import 'package:flutter_test/flutter_test.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/order_facts.dart';

void main() {
  test('a moment is shown in Indian time, whatever the phone is set to', () {
    expect(formatTime('2026-12-24T09:40:00Z'), '24 Dec 2026, 3:10 pm');
    expect(formatTime('2026-12-24T18:30:00Z'), '25 Dec 2026, 12:00 am');
    expect(
      formatTime('2026-12-24T12:05:59.123456+05:30'),
      '24 Dec 2026, 12:05 pm',
    );
  });

  test('a plain date is shown as that date', () {
    expect(formatDay('2027-01-02'), '2 Jan 2027');
  });

  test('text that is no date is shown as it came', () {
    expect(formatTime('soon'), 'soon');
    expect(formatDay(''), '');
  });

  test('the steps say how far an order is', () {
    List<OrderStepState> states(String status) =>
        orderSteps(status).map((step) => step.state).toList();
    expect(orderSteps('PENDING').map((step) => step.label), [
      'Placed',
      'Packed',
      'Shipped',
      'Delivered',
    ]);
    expect(states('PENDING'), [
      OrderStepState.current,
      OrderStepState.next,
      OrderStepState.next,
      OrderStepState.next,
    ]);
    expect(states('DELIVERED'), [
      OrderStepState.done,
      OrderStepState.done,
      OrderStepState.done,
      OrderStepState.current,
    ]);
  });

  test('a cancelled order or an unknown status has no steps', () {
    expect(orderSteps('CANCELLED'), isEmpty);
    expect(orderSteps('TELEPORTED'), isEmpty);
  });

  test('forms, payment methods and products are put into words', () {
    expect(formName('POWDER'), 'Powder');
    expect(formName(''), '');
    expect(paymentMethodName('NETBANKING'), 'Net banking');
    expect(paymentMethodName('COD'), 'Cash on delivery');
    expect(paymentMethodName('WALLET'), 'WALLET');
    final product = OrderHistoryProduct.fromJson({
      'name': 'Classic Jaggery',
      'form': 'BLOCK',
      'form_display': 'Block',
      'pack_size_grams': 500,
      'quantity': 2,
    });
    expect(productLine(product), 'Classic Jaggery · Block 500g\u00a0×\u00a02');
  });

  test('only an amount above zero is worth a row', () {
    expect(isAboveZero('25.00'), isTrue);
    expect(isAboveZero('0.05'), isTrue);
    expect(isAboveZero('0.00'), isFalse);
    expect(isAboveZero(''), isFalse);
  });
}
