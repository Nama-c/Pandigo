import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_name.dart';
import 'import_table.dart';

/// Lecture d'une date : JJ/MM/AAAA, JJ-MM-AAAA, JJ.MM.AAAA (année sur 2 ou
/// 4 chiffres), AAAA-MM-JJ, éventuellement suivie d'une heure ; ou numéro
/// de série d'une date Excel (jours depuis le 30 décembre 1899).
CivilDate? parseImportDate(ImportCell cell) {
  switch (cell) {
    case NumberCell(:final value):
      if (value < 1 || value > 2958465) return null;
      final date = DateTime.utc(
        1899,
        12,
        30,
      ).add(Duration(days: value.floor()));
      return CivilDate(date.year, date.month, date.day);
    case TextCell(:final text):
      final t = text.trim();
      final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(t);
      if (iso != null) {
        return _date(
          int.parse(iso[1]!),
          int.parse(iso[2]!),
          int.parse(iso[3]!),
        );
      }
      final dmy = RegExp(
        r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2}|\d{4})\b',
      ).firstMatch(t);
      if (dmy == null) return null;
      var year = int.parse(dmy[3]!);
      if (dmy[3]!.length == 2) year += 2000;
      return _date(year, int.parse(dmy[2]!), int.parse(dmy[1]!));
  }
}

CivilDate? _date(int year, int month, int day) {
  try {
    return CivilDate(year, month, day);
  } on ArgumentError {
    return null;
  }
}

/// Lecture d'une heure HH:MM (ou HH:MM:SS, ou la partie heure d'une date) ;
/// fraction de jour pour une cellule Excel.
CivilTime? parseImportTime(ImportCell cell) {
  switch (cell) {
    case NumberCell(:final value):
      final minutes = ((value - value.floor()) * 24 * 60).round();
      if (minutes <= 0 || minutes >= 24 * 60) return null;
      return CivilTime(minutes ~/ 60, minutes % 60);
    case TextCell(:final text):
      final match = RegExp(r'(\d{1,2})[:hH](\d{2})').firstMatch(text);
      if (match == null) return null;
      final hour = int.parse(match[1]!);
      final minute = int.parse(match[2]!);
      if (hour > 23 || minute > 59) return null;
      return CivilTime(hour, minute);
  }
}

/// Montant lu, signé, en unités mineures de [currency] ; `null` s'il est
/// illisible.
///
/// Accepte les espaces (y compris insécables) et les points ou virgules de
/// milliers, une virgule ou un point décimal, un signe moins (ASCII ou
/// U+2212), un « + », des parenthèses comptables et un suffixe de devise
/// (« FCFA », « € »…). Les décimales au-delà de celles de la devise sont
/// arrondies.
int? parseImportAmount(ImportCell cell, Currency currency) {
  final perMajor = currency.minorPerMajor;
  switch (cell) {
    case NumberCell(:final value):
      return (value * perMajor).round();
    case TextCell(:final text):
      var t = text.trim();
      if (t.isEmpty) return null;
      var negative = false;
      if (t.startsWith('(') && t.endsWith(')')) {
        negative = true;
        t = t.substring(1, t.length - 1);
      }
      t = t
          .replaceAll(RegExp(r'[A-Za-z€$£]+\.?'), '')
          .replaceAll(RegExp("[\\s\u00A0\u202F\u2009']"), '');
      if (t.startsWith('-') || t.startsWith('−')) {
        negative = !negative;
        t = t.substring(1);
      } else if (t.startsWith('+')) {
        t = t.substring(1);
      }
      if (t.endsWith('-') || t.endsWith('−')) {
        negative = !negative;
        t = t.substring(0, t.length - 1);
      }
      if (!RegExp(r'^[\d.,]+$').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) {
        return null;
      }
      final decimalSeparator = _decimalSeparator(t);
      String whole;
      var fraction = '';
      if (decimalSeparator == null) {
        whole = t.replaceAll(RegExp('[.,]'), '');
      } else {
        final i = t.lastIndexOf(decimalSeparator);
        whole = t.substring(0, i).replaceAll(RegExp('[.,]'), '');
        fraction = t.substring(i + 1);
      }
      if (whole.isEmpty) whole = '0';
      final value = double.parse('$whole.${fraction.isEmpty ? '0' : fraction}');
      final minor = (value * perMajor).round();
      return negative ? -minor : minor;
  }
}

/// Séparateur décimal d'un nombre sans espaces : le dernier point ou la
/// dernière virgule, s'il est suivi d'un à deux chiffres (ou de trois quand
/// l'autre séparateur est aussi présent avant lui) ; sinon séparateur de
/// milliers.
String? _decimalSeparator(String t) {
  final lastDot = t.lastIndexOf('.');
  final lastComma = t.lastIndexOf(',');
  if (lastDot < 0 && lastComma < 0) return null;
  final last = lastDot > lastComma ? '.' : ',';
  final other = last == '.' ? ',' : '.';
  final digitsAfter = t.length - t.lastIndexOf(last) - 1;
  final occurrences = last.allMatches(t).length;
  if (t.contains(other) && t.lastIndexOf(other) < t.lastIndexOf(last)) {
    return last;
  }
  if (occurrences > 1) return null;
  if (digitsAfter == 3) return null; // « 2.000 », « 15,000 » : milliers.
  return last;
}

/// Sens d'une opération d'après le texte d'une colonne « Type » ou « Sens »
/// (« Débit », « Crédit », « Dépense », « Revenu »…) ; `null` s'il n'est
/// pas reconnu.
FlowType? parseImportDirection(ImportCell cell) {
  final text = normalizeName(cell.display);
  if (text.isEmpty) return null;
  const expense = [
    'debit',
    'depense',
    'sortie',
    'retrait',
    'paiement',
    'achat',
    'expense',
    'out',
    'dr',
  ];
  const income = [
    'credit',
    'revenu',
    'entree',
    'recu',
    'depot',
    'versement',
    'income',
    'in',
    'cr',
  ];
  // Les codes courts (« in », « cr »…) ne comptent qu'exacts.
  bool starts(List<String> words) =>
      words.any((w) => text == w || (w.length >= 4 && text.startsWith(w)));
  if (starts(expense)) return FlowType.expense;
  if (starts(income)) return FlowType.income;
  if (text == '-' || text == '−') return FlowType.expense;
  if (text == '+') return FlowType.income;
  return null;
}
