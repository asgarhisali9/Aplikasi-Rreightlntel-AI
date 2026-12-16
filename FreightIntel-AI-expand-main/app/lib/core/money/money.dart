import 'package:decimal/decimal.dart';

class Money {
  final Decimal _rupiah;

  const Money._(this._rupiah);

  factory Money.rupiah(Decimal value) => Money._(value);

  factory Money.rupiahInt(int value) => Money._(Decimal.fromInt(value));

  factory Money.juta(Decimal value) =>
      Money._(value * Decimal.fromInt(1000000));

  factory Money.jutaInt(int value) => Money.juta(Decimal.fromInt(value));

  factory Money.fromForeignThousands(Decimal foreign, Decimal exchangeRate) =>
      Money.rupiah(foreign * Decimal.fromInt(1000) * exchangeRate);

  factory Money.fromForeign(Decimal foreign, Decimal exchangeRate) =>
      Money.rupiah(foreign * exchangeRate);

  Decimal get rupiah => _rupiah;

  Decimal get juta => _rupiah.shift(-6);

  int get jutaRounded => juta.toBigInt().toInt();

  Money operator +(Money other) => Money.rupiah(_rupiah + other._rupiah);

  Money operator -(Money other) => Money.rupiah(_rupiah - other._rupiah);

  String formatJuta({int decimals = 0}) {
    final text = juta.toStringAsFixed(decimals);
    return 'Rp ${text.replaceAll('.', ',')} jt';
  }
}
