import 'package:meta/meta.dart';

import 'money.dart';

/// Signe à afficher devant un montant (§7.9 de la spécification).
enum AmountSign {
  /// Valeur absolue, sans signe : montants des budgets, des tuiles, des toasts.
  none,

  /// « − » seulement si le montant est négatif : solde.
  negativeOnly,

  /// « + » ou « − » selon le signe ; rien pour zéro : transactions (le signe
  /// vient du type, l'appelant passe une dépense en négatif).
  always,
}

/// Montant formaté, en deux parties : les composants affichent le suffixe plus
/// petit et en gris (`PdgAmountDisplay`).
@immutable
final class FormattedAmount {
  const FormattedAmount(this.number, this.suffix);

  /// Chiffres et signe : « −8 200 », « +25 000 », « 1 234,50 ».
  final String number;

  /// Suffixe de devise : « FCFA ».
  final String suffix;

  /// Texte complet, pour les toasts et les phrases : « 8 200 FCFA ».
  ///
  /// Une espace insécable relie le nombre au suffixe pour qu'un retour à la
  /// ligne ne les sépare jamais.
  String get text => '$number$nbsp$suffix';

  @override
  bool operator ==(Object other) =>
      other is FormattedAmount &&
      other.number == number &&
      other.suffix == suffix;

  @override
  int get hashCode => Object.hash(number, suffix);

  @override
  String toString() => text;
}

/// Séparateur des milliers : espace fine insécable U+202F.
const thousandsSeparator = '\u202F';

/// Signe moins typographique U+2212.
const minusSign = '\u2212';

/// Espace insécable U+00A0, entre le nombre et le suffixe.
const nbsp = '\u00A0';

/// Séparateur décimal français.
const decimalSeparator = ',';

/// Formate [amount] : milliers séparés par U+202F, décimales de la devise
/// (aucune pour le franc CFA, deux pour EUR et USD), signe selon [sign].
FormattedAmount formatAmount(
  Money amount, {
  AmountSign sign = AmountSign.none,
}) {
  final prefix = switch (sign) {
    AmountSign.none => '',
    AmountSign.negativeOnly => amount.isNegative ? minusSign : '',
    AmountSign.always =>
      amount.isNegative ? minusSign : (amount.isPositive ? '+' : ''),
  };
  return FormattedAmount(
    '$prefix${_magnitude(amount)}',
    amount.currency.suffix,
  );
}

/// Groupe les chiffres d'un entier positif ou nul par milliers : « 25 000 ».
String groupDigits(int value) {
  if (value < 0) {
    throw ArgumentError.value(value, 'value', 'doit être positif ou nul');
  }
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(thousandsSeparator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String _magnitude(Money amount) {
  final minor = amount.minor.abs();
  final digits = amount.currency.minorDigits;
  if (digits == 0) return groupDigits(minor);
  final perMajor = amount.currency.minorPerMajor;
  final fraction = (minor % perMajor).toString().padLeft(digits, '0');
  return '${groupDigits(minor ~/ perMajor)}$decimalSeparator$fraction';
}
