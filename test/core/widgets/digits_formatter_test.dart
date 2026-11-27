import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/widgets/pdg_digits_formatter.dart';

String type(PdgDigitsFormatter f, String old, String next) => f
    .formatEditUpdate(TextEditingValue(text: old), TextEditingValue(text: next))
    .text;

void main() {
  const nnbsp = ' ';

  group('sans décimales (XOF)', () {
    const f = PdgDigitsFormatter();
    test('groupe, ignore la virgule et les zéros initiaux', () {
      expect(type(f, '', '0025000'), '25${nnbsp}000');
      expect(type(f, '', '12,5'), '125');
      expect(PdgDigitsFormatter.parseMinor('25 000', decimalDigits: 0), 25000);
    });
  });

  group('deux décimales (EUR, USD : D-37)', () {
    const f = PdgDigitsFormatter(decimalDigits: 2);
    test('virgule ou point, deux chiffres au plus', () {
      expect(type(f, '', '1250,5'), '1${nnbsp}250,5');
      expect(type(f, '', '12.75'), '12,75');
      expect(type(f, '12,75', '12,755'), '12,75');
      expect(type(f, '', ','), '0,');
    });

    test('montant en unités mineures', () {
      expect(
        PdgDigitsFormatter.parseMinor('1 250,5', decimalDigits: 2),
        125050,
      );
      expect(PdgDigitsFormatter.parseMinor('12', decimalDigits: 2), 1200);
      expect(PdgDigitsFormatter.parseMinor('0,07', decimalDigits: 2), 7);
      expect(PdgDigitsFormatter.parseMinor('', decimalDigits: 2), isNull);
    });

    test('9 chiffres au plus avant la virgule', () {
      expect(type(f, '123', '1234567890'), '123');
    });
  });
}
