import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/amount_format.dart';
import 'package:pandigo/core/money/money.dart';

void main() {
  group('registre des devises (D-15)', () {
    test('XOF, XAF, EUR, USD dans l\'ordre de la configuration', () {
      expect(Currency.values.map((c) => c.code), ['XOF', 'XAF', 'EUR', 'USD']);
      expect(Currency.defaultCurrency, Currency.xof);
    });

    test('0 décimale pour le franc CFA, 2 pour l\'euro et le dollar', () {
      expect(Currency.xof.minorDigits, 0);
      expect(Currency.xaf.minorDigits, 0);
      expect(Currency.eur.minorDigits, 2);
      expect(Currency.usd.minorDigits, 2);
      expect(Currency.xof.minorPerMajor, 1);
      expect(Currency.eur.minorPerMajor, 100);
    });

    test('lecture d\'un code', () {
      expect(Currency.fromCode('EUR'), Currency.eur);
      expect(Currency.tryParse('GBP'), isNull);
      expect(Currency.tryParse('xof'), isNull);
      expect(() => Currency.fromCode('GBP'), throwsArgumentError);
    });
  });

  group('Money', () {
    const a = Money(8200, Currency.xof);
    const b = Money(1800, Currency.xof);

    test('opérations dans une même devise', () {
      expect(a + b, const Money(10000, Currency.xof));
      expect(b - a, const Money(-6400, Currency.xof));
      expect(-a, const Money(-8200, Currency.xof));
      expect((b - a).abs(), const Money(6400, Currency.xof));
      expect(a > b, isTrue);
      expect(b <= a, isTrue);
      expect(const Money.zero(Currency.eur).isZero, isTrue);
    });

    test('le mélange de devises est refusé (ADR-0007)', () {
      const eur = Money(500, Currency.eur);
      const xaf = Money(500, Currency.xaf);
      expect(() => a + eur, throwsA(isA<CurrencyMismatchError>()));
      expect(() => a - xaf, throwsA(isA<CurrencyMismatchError>()));
      expect(() => a < eur, throwsA(isA<CurrencyMismatchError>()));
      expect(
        () => Money.sum([a, eur], Currency.xof),
        throwsA(isA<CurrencyMismatchError>()),
      );
    });

    test('égalité : même montant et même devise', () {
      expect(
        const Money(500, Currency.xof),
        isNot(const Money(500, Currency.xaf)),
      );
      final amount = Money(int.parse('500'), Currency.xof);
      expect(amount, const Money(500, Currency.xof));
      expect(amount.hashCode, const Money(500, Currency.xof).hashCode);
    });

    test('sommes', () {
      expect(Money.sum([a, b, -b], Currency.xof), a);
      expect(Money.sum([], Currency.usd), const Money.zero(Currency.usd));
    });

    test('les totaux sont groupés par devise, jamais additionnés', () {
      final totals = Money.totalsByCurrency(const [
        Money(1000, Currency.xof),
        Money(250, Currency.eur),
        Money(-400, Currency.xof),
        Money(50, Currency.eur),
      ]);
      expect(totals, {
        Currency.xof: const Money(600, Currency.xof),
        Currency.eur: const Money(300, Currency.eur),
      });
    });
  });

  group('formatage des montants (§7.9)', () {
    String number(int minor, [Currency c = Currency.xof, AmountSign? sign]) =>
        formatAmount(Money(minor, c), sign: sign ?? AmountSign.none).number;

    test('milliers séparés par U+202F, sans décimales en franc CFA', () {
      expect(number(0), '0');
      expect(number(999), '999');
      expect(number(1000), '1\u202F000');
      expect(number(8200), '8\u202F200');
      expect(number(123456789), '123\u202F456\u202F789');
      expect(number(-8200), '8\u202F200');
    });

    test('deux décimales et virgule en euro et en dollar', () {
      expect(number(0, Currency.eur), '0,00');
      expect(number(5, Currency.eur), '0,05');
      expect(number(123450, Currency.usd), '1\u202F234,50');
      expect(number(-199, Currency.eur), '1,99');
    });

    test('signes : moins typographique U+2212, « + » pour les revenus', () {
      expect(
        number(-8200, Currency.xof, AmountSign.always),
        '\u22128\u202F200',
      );
      expect(number(25000, Currency.xof, AmountSign.always), '+25\u202F000');
      expect(number(0, Currency.xof, AmountSign.always), '0');
      expect(number(-500, Currency.xof, AmountSign.negativeOnly), '\u2212500');
      expect(number(500, Currency.xof, AmountSign.negativeOnly), '500');
      expect(number(-500, Currency.xof, AmountSign.none), '500');
    });

    test('jamais le trait d\'union ASCII comme signe moins', () {
      final text = formatAmount(
        const Money(-1, Currency.xof),
        sign: AmountSign.always,
      ).text;
      expect(text.contains('-'), isFalse);
    });

    test('suffixe séparé, texte complet avec espace insécable', () {
      final amount = formatAmount(const Money(10000, Currency.xof));
      expect(amount.suffix, 'FCFA');
      expect(amount.text, '10\u202F000\u00A0FCFA');
      expect(formatAmount(const Money(1, Currency.xaf)).suffix, 'FCFA');
      expect(formatAmount(const Money(1, Currency.eur)).suffix, '€');
      expect(formatAmount(const Money(1, Currency.usd)).suffix, r'$');
    });

    test('groupDigits', () {
      expect(groupDigits(25000), '25\u202F000');
      expect(groupDigits(100000), '100\u202F000');
      expect(() => groupDigits(-1), throwsArgumentError);
    });
  });
}
