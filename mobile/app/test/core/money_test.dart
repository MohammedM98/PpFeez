import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/core/money.dart';

void main() {
  test('formatAmount groups thousands and keeps exact cents', () {
    expect(formatAmount(125000, 'usd'), '1,250.00 USD');
    expect(formatAmount(-1684100, 'USD'), '-16,841.00 USD');
    expect(formatAmount(5, 'USD'), '0.05 USD');
    expect(formatAmount(1234567, 'JPY'), '1,234,567 JPY');
    expect(formatAmount(0, 'EUR'), '0.00 EUR');
  });

  test('formatPlain is exact for Excel cells', () {
    expect(formatPlain(18857, 'USD'), '188.57');
    expect(formatPlain(-5, 'USD'), '-0.05');
    expect(formatPlain(505000, 'USD'), '5050.00');
    expect(formatPlain(-300, 'JPY'), '-300');
  });

  test('formatBps', () {
    expect(formatBps(300), '3.00%');
    expect(formatBps(2500), '25.00%');
    expect(formatBps(5), '0.05%');
  });

  test('percentOf rounds half away from zero', () {
    expect(percentOf(9500, 2500), 2375); // spec example: 95.00 × 25% = 23.75
    expect(percentOf(50, 300), 2); // 1.5 → 2
    expect(percentOf(-50, 300), -2);
    expect(percentOf(49, 300), 1); // 1.47 → 1
  });

  test('commission on the summed amount matches the owner workbook', () {
    // Σ E of completed rows = 18,229.41 at 3% → Excel shows 546.88, net 17,682.53.
    final commission = percentOf(1822941, 300);
    expect(commission, 54688);
    expect(1822941 - commission, 1768253);
  });
}
