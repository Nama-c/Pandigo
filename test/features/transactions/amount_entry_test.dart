import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/features/transactions/domain/amount_entry.dart';

AmountEntry type(Currency currency, String keys) {
  var entry = AmountEntry.empty(currency);
  for (final k in keys.split(' ')) {
    entry = entry.press(switch (k) {
      '000' => const ThousandKey(),
      ',' => const DecimalKey(),
      '<' => const BackspaceKey(),
      _ => DigitKey(int.parse(k)),
    });
  }
  return entry;
}

void main() {
  group('franc CFA', () {
    test('vide : « 0 », montant nul', () {
      const entry = AmountEntry.empty(Currency.xof);
      expect(entry.isEmpty, isTrue);
      expect(entry.display, '0');
      expect(entry.amount, const Money(0, Currency.xof));
      expect(entry.hasDecimalKey, isFalse);
    });

    test('chiffres et « 000 » groupés par U+202F', () {
      final entry = type(Currency.xof, '3 5 000');
      expect(entry.display, '35 000');
      expect(entry.amount, const Money(35000, Currency.xof));
    });

    test('pas de 0 ni de « 000 » en premier', () {
      expect(type(Currency.xof, '0').isEmpty, isTrue);
      expect(type(Currency.xof, '000').isEmpty, isTrue);
      expect(type(Currency.xof, '0 7').display, '7');
    });

    test('9 chiffres au plus : la frappe suivante est ignorée', () {
      final nine = type(Currency.xof, '1 2 3 4 5 6 7 8 9');
      expect(nine.press(const DigitKey(1)), nine);
      expect(type(Currency.xof, '1 2 3 4 5 6 7 000').display, '1 234 567');
      expect(
        type(Currency.xof, '1 2 3 4 5 6 7 000').press(const ThousandKey()),
        type(Currency.xof, '1 2 3 4 5 6 7 000'),
      );
    });

    test('la virgule est ignorée', () {
      expect(type(Currency.xof, '5 ,').display, '5');
    });

    test('effacer', () {
      expect(type(Currency.xof, '5 000 <').display, '500');
      expect(type(Currency.xof, '<').isEmpty, isTrue);
    });
  });

  group('euro (D-26)', () {
    test('virgule et 2 décimales au plus', () {
      final entry = type(Currency.eur, '1 2 , 5 0 7');
      expect(entry.display, '12,50');
      expect(entry.amount, const Money(1250, Currency.eur));
      expect(entry.hasDecimalKey, isTrue);
    });

    test('« 000 » est ignorée, une seule virgule', () {
      expect(type(Currency.eur, '1 000').display, '1');
      expect(type(Currency.eur, '1 , , 5').display, '1,5');
      expect(
        type(Currency.eur, '1 , 5').amount,
        const Money(150, Currency.eur),
      );
    });

    test('virgule en premier : « 0, »', () {
      final entry = type(Currency.eur, ', 5');
      expect(entry.display, '0,5');
      expect(entry.amount, const Money(50, Currency.eur));
      expect(type(Currency.eur, ', <').isEmpty, isTrue);
    });

    test('effacer la virgule', () {
      expect(type(Currency.eur, '1 2 , <').display, '12');
      expect(type(Currency.eur, '1 2 , 5 <').display, '12,');
    });

    test('9 chiffres avant la virgule', () {
      final nine = type(Currency.usd, '9 9 9 9 9 9 9 9 9');
      expect(nine.press(const DigitKey(9)), nine);
      expect(
        nine.press(const DecimalKey()).press(const DigitKey(9)).display,
        '999 999 999,9',
      );
    });
  });

  test('préremplie depuis un montant', () {
    expect(AmountEntry.of(const Money(3500, Currency.xof)).display, '3 500');
    expect(AmountEntry.of(const Money(1250, Currency.eur)).display, '12,5');
    expect(AmountEntry.of(const Money(1205, Currency.eur)).display, '12,05');
    expect(AmountEntry.of(const Money(1200, Currency.eur)).display, '12');
    expect(AmountEntry.of(const Money(50, Currency.eur)).display, '0,5');
    expect(
      AmountEntry.of(const Money(1250, Currency.eur)).press(const DigitKey(3)),
      type(Currency.eur, '1 2 , 5 3'),
    );
  });
}
