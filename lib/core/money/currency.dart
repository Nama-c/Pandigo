import 'package:meta/meta.dart';

/// Devise prise en charge par Pandigo (ADR-0007, D-15).
///
/// Le registre est en code, pas en base : ajouter une devise n'exige aucune
/// migration. Les libellés longs (« Franc CFA (BCEAO) ») sont des textes de
/// l'interface et vivent dans les fichiers ARB.
@immutable
final class Currency {
  const Currency._(this.code, this.minorDigits, this.suffix);

  /// Franc CFA (BCEAO), devise par défaut **[V]**.
  static const xof = Currency._('XOF', 0, 'FCFA');

  /// Franc CFA (BEAC).
  static const xaf = Currency._('XAF', 0, 'FCFA');

  /// Euro.
  static const eur = Currency._('EUR', 2, '€');

  /// Dollar américain.
  static const usd = Currency._('USD', 2, r'$');

  /// Devises de la V1, dans l'ordre de la configuration (E03).
  static const values = [xof, xaf, eur, usd];

  /// Devise principale tant que l'utilisateur n'en a pas choisi une autre.
  static const defaultCurrency = xof;

  /// Code ISO 4217, stocké sur chaque ligne en base.
  final String code;

  /// Nombre de décimales : 0 pour le franc CFA, 2 pour l'euro et le dollar.
  final int minorDigits;

  /// Suffixe affiché après un montant.
  ///
  /// « FCFA » vient du prototype. « € » et « $ » sont une proposition : le
  /// prototype n'affiche que « FCFA » (I-9).
  final String suffix;

  /// Nombre d'unités mineures dans une unité principale (1 ou 100).
  int get minorPerMajor {
    var result = 1;
    for (var i = 0; i < minorDigits; i++) {
      result *= 10;
    }
    return result;
  }

  /// La devise de code [code], ou `null` si Pandigo ne la connaît pas.
  static Currency? tryParse(String code) {
    for (final currency in values) {
      if (currency.code == code) return currency;
    }
    return null;
  }

  /// La devise de code [code] ; lève une [ArgumentError] si elle est inconnue.
  static Currency fromCode(String code) =>
      tryParse(code) ??
      (throw ArgumentError.value(code, 'code', 'devise inconnue'));

  @override
  String toString() => code;
}
