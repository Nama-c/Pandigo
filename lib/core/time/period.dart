import 'package:meta/meta.dart';

import 'civil_date.dart';

export 'civil_date.dart';

/// Durée d'une période de budget ou d'agrégat **[V]**.
enum PeriodKind {
  /// Semaine du lundi au dimanche (§5 de la spécification, Q-14).
  weekly,

  /// Mois civil.
  monthly,
}

/// Période civile, bornes comprises.
///
/// Aucune période n'est stockée : elles se calculent à partir du jour courant
/// (ADR-0010).
@immutable
final class Period {
  const Period._(this.kind, this.start, this.end);

  /// La période de type [kind] qui contient [date].
  factory Period.containing(PeriodKind kind, CivilDate date) {
    switch (kind) {
      case PeriodKind.weekly:
        final monday = date.addDays(1 - date.weekday);
        return Period._(kind, monday, monday.addDays(6));
      case PeriodKind.monthly:
        return Period._(kind, date.firstOfMonth, date.lastOfMonth);
    }
  }

  final PeriodKind kind;

  /// Premier jour : un lundi, ou le 1er du mois.
  final CivilDate start;

  /// Dernier jour, compris : un dimanche, ou le dernier jour du mois.
  final CivilDate end;

  /// Nombre de jours de la période (7, ou 28 à 31).
  int get lengthInDays => start.daysUntil(end) + 1;

  /// Les jours de la période, dans l'ordre.
  List<CivilDate> get days => [
    for (var i = 0; i < lengthInDays; i++) start.addDays(i),
  ];

  bool contains(CivilDate date) => date >= start && date <= end;

  /// Période précédente du même type.
  Period get previous => Period.containing(kind, start.addDays(-1));

  /// Période suivante du même type.
  Period get next => Period.containing(kind, end.addDays(1));

  /// Jours restants après [today] jusqu'à la fin de la période.
  ///
  /// Le samedi 14 novembre 2026 : 16 pour le mois, 1 pour la semaine, comme
  /// le prototype (« 16 jours restants », « 1 jour restant ») ; 0 le dernier
  /// jour. Proposition **[INFÉRÉ]** : le prototype fige ces valeurs. Vaut 0
  /// après la période et sa longueur avant elle.
  int daysRemaining(CivilDate today) {
    if (today < start) return lengthInDays;
    if (today > end) return 0;
    return today.daysUntil(end);
  }

  /// Position du repère « Aujourd'hui » (E12) : part de la période écoulée à
  /// la fin de [today], entre 0 et 1. Le samedi 14 novembre 2026 : 14/30
  /// pour le mois, 6/7 pour la semaine, comme le prototype (46,7 % et
  /// 85,7 %).
  double elapsedFraction(CivilDate today) {
    if (today < start) return 0;
    if (today > end) return 1;
    return (start.daysUntil(today) + 1) / lengthInDays;
  }

  @override
  bool operator ==(Object other) =>
      other is Period && other.kind == kind && other.start == start;

  @override
  int get hashCode => Object.hash(kind, start);

  @override
  String toString() => 'Period(${kind.name} $start..$end)';
}
