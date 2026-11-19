import 'package:flutter/services.dart';

import '../money/amount_format.dart';

/// Saisie d'un montant : chiffres seulement, [maxDigits] au plus pour la
/// partie entière (9, §7.8 règle 2), sans zéro initial, groupés par milliers
/// avec U+202F pendant la frappe (« 25 000 »). Le curseur reste en fin de
/// saisie.
///
/// Avec [decimalDigits] (EUR, USD : 2, D-26 et D-37), une virgule (ou un
/// point, changé en virgule) puis [decimalDigits] chiffres au plus :
/// « 1 250,5 ».
class PdgDigitsFormatter extends TextInputFormatter {
  const PdgDigitsFormatter({this.maxDigits = 9, this.decimalDigits = 0});

  final int maxDigits;
  final int decimalDigits;

  /// Partie entière d'un texte saisi avec ce formateur ; `null` s'il est
  /// vide.
  static int? parse(String text) {
    final digits = text.split(',').first.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }

  /// Montant en unités mineures d'un texte saisi avec [decimalDigits]
  /// décimales (« 12,5 » → 1250 pour 2) ; `null` s'il est vide.
  static int? parseMinor(String text, {required int decimalDigits}) {
    final parts = text.split(',');
    final whole = parts.first.replaceAll(RegExp(r'\D'), '');
    final fraction = parts.length > 1
        ? parts[1].replaceAll(RegExp(r'\D'), '')
        : '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    var factor = 1;
    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }
    final cents = decimalDigits == 0
        ? 0
        : int.parse(fraction.padRight(decimalDigits, '0'));
    return (whole.isEmpty ? 0 : int.parse(whole)) * factor + cents;
  }

  /// Texte affiché pour [value] (`null` : champ vide).
  static String format(int? value) => value == null ? '' : groupDigits(value);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll('.', ',');
    final comma = decimalDigits > 0 ? raw.indexOf(',') : -1;
    var digits = (comma < 0 ? raw : raw.substring(0, comma)).replaceAll(
      RegExp(r'\D'),
      '',
    );
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > maxDigits) return oldValue;
    var text = digits.isEmpty ? '' : groupDigits(int.parse(digits));
    if (comma >= 0) {
      final fraction = raw.substring(comma + 1).replaceAll(RegExp(r'\D'), '');
      if (fraction.length > decimalDigits) return oldValue;
      text = '${text.isEmpty ? '0' : text},$fraction';
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
