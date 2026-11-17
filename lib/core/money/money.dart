import 'package:meta/meta.dart';

import 'currency.dart';

export 'currency.dart';

/// Montant en unités mineures dans une devise (ADR-0007).
///
/// Pour XOF, l'unité mineure est le franc ; pour EUR et USD, le centime.
/// Additionner ou comparer deux montants de devises différentes est une erreur
/// de programmation : elle lève une [CurrencyMismatchError] au lieu de
/// produire un résultat faux. Aucune conversion n'existe **[V]**.
@immutable
final class Money implements Comparable<Money> {
  /// Montant de [minor] unités mineures, signé, dans [currency].
  const Money(this.minor, this.currency);

  /// Montant nul dans [currency].
  const Money.zero(this.currency) : minor = 0;

  /// Montant signé, en unités mineures.
  final int minor;

  /// Devise du montant.
  final Currency currency;

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  bool get isPositive => minor > 0;

  /// Valeur absolue.
  Money abs() => isNegative ? -this : this;

  Money operator +(Money other) {
    _requireSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _requireSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;
  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;

  @override
  int compareTo(Money other) {
    _requireSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  /// Somme de [amounts], tous dans [currency] ; nulle si [amounts] est vide.
  static Money sum(Iterable<Money> amounts, Currency currency) =>
      amounts.fold(Money.zero(currency), (total, amount) => total + amount);

  /// Total par devise : les devises ne s'additionnent jamais entre elles.
  static Map<Currency, Money> totalsByCurrency(Iterable<Money> amounts) {
    final totals = <Currency, Money>{};
    for (final amount in amounts) {
      totals[amount.currency] =
          (totals[amount.currency] ?? Money.zero(amount.currency)) + amount;
    }
    return totals;
  }

  void _requireSameCurrency(Money other) {
    if (other.currency != currency) {
      throw CurrencyMismatchError(currency, other.currency);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => 'Money($minor ${currency.code})';
}

/// Tentative d'opération entre deux devises : erreur de programmation.
final class CurrencyMismatchError extends Error {
  CurrencyMismatchError(this.left, this.right);

  final Currency left;
  final Currency right;

  @override
  String toString() =>
      'CurrencyMismatchError: ${left.code} et ${right.code} ne se combinent '
      'pas (aucune conversion, ADR-0007)';
}
