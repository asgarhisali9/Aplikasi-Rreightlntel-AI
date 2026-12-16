import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freightintel/core/money/money.dart';

void main() {
  test('Money menjaga konversi juta dan rupiah menggunakan Decimal', () {
    final money = Money.juta(Decimal.parse('158.5'));

    expect(money.rupiah.toString(), '158500000');
    expect(money.formatJuta(decimals: 1), 'Rp 158,5 jt');
  });
}
