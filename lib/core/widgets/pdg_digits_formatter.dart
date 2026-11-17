import 'package:flutter/services.dart';

import '../money/amount_format.dart';

/// Saisie d'un montant entier : chiffres seulement, [maxDigits] au plus (9,
/// §7.8 règle 2), sans zéro initial, groupés par milliers avec U+202F pendant
/// la frappe (« 25 000 »). Le curseur reste en fin de saisie.
class PdgDigitsFormatter extends TextInputFormatter {
  const PdgDigitsFormatter({this.maxDigits = 9});

  final int maxDigits;

  /// Valeur d'un texte saisi avec ce formateur ; `null` s'il est vide.
  static int? parse(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }

  /// Texte affiché pour [value] (`null` : champ vide).
  static String format(int? value) => value == null ? '' : groupDigits(value);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > maxDigits) return oldValue;
    final text = digits.isEmpty ? '' : groupDigits(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
