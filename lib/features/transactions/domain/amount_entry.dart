import 'package:meta/meta.dart';

import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import 'transaction_rules.dart';

/// Touche du pavé de saisie (E09).
sealed class AmountKey {
  const AmountKey();
}

/// Chiffre de 0 à 9.
final class DigitKey extends AmountKey {
  const DigitKey(this.digit) : assert(digit >= 0 && digit <= 9);
  final int digit;
}

/// « 000 » (devises sans décimales).
final class ThousandKey extends AmountKey {
  const ThousandKey();
}

/// « , » (devises à décimales, D-26).
final class DecimalKey extends AmountKey {
  const DecimalKey();
}

/// Effacer.
final class BackspaceKey extends AmountKey {
  const BackspaceKey();
}

/// Montant en cours de frappe au pavé (E09) **[V]** : 9 chiffres au plus pour
/// les unités principales, pas de 0 ni de « 000 » en premier ; une frappe
/// interdite est ignorée.
///
/// En EUR et en USD, la touche « 000 » devient « , » et 2 chiffres au plus
/// suivent la virgule (D-26) ; une virgule tapée en premier donne « 0, ».
@immutable
final class AmountEntry {
  const AmountEntry.empty(this.currency) : _whole = '', _fraction = null;

  const AmountEntry._(this.currency, this._whole, this._fraction);

  /// Saisie préremplie avec [amount] (modification d'une transaction).
  factory AmountEntry.of(Money amount) {
    final currency = amount.currency;
    final perMajor = currency.minorPerMajor;
    final whole = amount.minor ~/ perMajor;
    final cents = amount.minor % perMajor;
    String? fraction;
    if (currency.minorDigits > 0 && cents > 0) {
      fraction = cents.toString().padLeft(currency.minorDigits, '0');
      fraction = fraction.replaceFirst(RegExp(r'0+$'), '');
    }
    return AmountEntry._(currency, whole == 0 ? '0' : '$whole', fraction);
  }

  final Currency currency;

  /// Chiffres des unités principales, sans zéro en tête (sauf « 0 » devant
  /// la virgule).
  final String _whole;

  /// Chiffres après la virgule ; `null` tant que la virgule n'est pas tapée.
  final String? _fraction;

  /// La touche spéciale du pavé pour [currency].
  bool get hasDecimalKey => currency.minorDigits > 0;

  bool get isEmpty => _whole.isEmpty && _fraction == null;

  /// Applique [key] ; renvoie la même saisie si la frappe est ignorée.
  AmountEntry press(AmountKey key) => switch (key) {
    BackspaceKey() => _backspace(),
    DigitKey(:final digit) => _append('$digit'),
    ThousandKey() => hasDecimalKey ? this : _append('000'),
    DecimalKey() => _decimal(),
  };

  AmountEntry _append(String digits) {
    final fraction = _fraction;
    if (fraction != null) {
      if (digits.length != 1 || fraction.length >= currency.minorDigits) {
        return this;
      }
      return AmountEntry._(currency, _whole, fraction + digits);
    }
    if (_whole.isEmpty && digits.startsWith('0')) return this;
    final whole = _whole + digits;
    if (whole.length > amountMaxDigits) return this;
    return AmountEntry._(currency, whole, null);
  }

  AmountEntry _decimal() {
    if (!hasDecimalKey || _fraction != null) return this;
    return AmountEntry._(currency, _whole.isEmpty ? '0' : _whole, '');
  }

  AmountEntry _backspace() {
    final fraction = _fraction;
    if (fraction != null) {
      if (fraction.isNotEmpty) {
        return AmountEntry._(
          currency,
          _whole,
          fraction.substring(0, fraction.length - 1),
        );
      }
      // « 0, » effacé redevient vide, pas « 0 ».
      return AmountEntry._(currency, _whole == '0' ? '' : _whole, null);
    }
    if (_whole.isEmpty) return this;
    return AmountEntry._(
      currency,
      _whole.substring(0, _whole.length - 1),
      null,
    );
  }

  /// Montant saisi, en unités mineures ; nul tant que rien n'est tapé.
  Money get amount {
    final perMajor = currency.minorPerMajor;
    final whole = _whole.isEmpty ? 0 : int.parse(_whole);
    final fraction = (_fraction ?? '').padRight(currency.minorDigits, '0');
    final cents = fraction.isEmpty ? 0 : int.parse(fraction);
    return Money(whole * perMajor + cents, currency);
  }

  /// Texte affiché, tel que tapé : « 25 000 », « 12,5 » ; « 0 » si vide.
  String get display {
    if (isEmpty) return '0';
    final whole = _whole.isEmpty ? '0' : groupDigits(int.parse(_whole));
    final fraction = _fraction;
    return fraction == null ? whole : '$whole$decimalSeparator$fraction';
  }

  @override
  bool operator ==(Object other) =>
      other is AmountEntry &&
      other.currency == currency &&
      other._whole == _whole &&
      other._fraction == _fraction;

  @override
  int get hashCode => Object.hash(currency, _whole, _fraction);

  @override
  String toString() => 'AmountEntry($display ${currency.code})';
}
