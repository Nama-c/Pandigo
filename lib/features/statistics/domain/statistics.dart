import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../transactions/domain/transaction.dart';

/// Revenus et dépenses réalisés par jour, pour une devise : la donnée d'où
/// sortent les barres et les cumuls de E14. Un jour absent n'a aucune
/// opération.
typedef DailyFlows = Map<CivilDate, FlowTotals>;

/// Nombre de mois des barres « Mois » **[V]** (§3.11 : « 6 derniers »).
const statisticsMonths = 6;

/// Premier jour lu par E14 pour [today] : le 1er du mois, cinq mois avant le
/// mois en cours. Il couvre les six mois des barres, le mois précédent de la
/// courbe et la semaine précédente.
CivilDate statisticsStart(CivilDate today) =>
    _monthStart(today, -(statisticsMonths - 1));

/// Une paire de barres revenus / dépenses (un mois ou un jour).
@immutable
final class FlowBar {
  const FlowBar({
    required this.start,
    required this.income,
    required this.expense,
    required this.current,
  });

  /// Premier jour du mois, ou le jour.
  final CivilDate start;
  final Money income;
  final Money expense;

  /// Le mois ou le jour en cours (libellé en gras).
  final bool current;

  @override
  bool operator ==(Object other) =>
      other is FlowBar &&
      other.start == start &&
      other.income == income &&
      other.expense == expense &&
      other.current == current;

  @override
  int get hashCode => Object.hash(start, income, expense, current);

  @override
  String toString() =>
      'FlowBar($start +$income −$expense${current ? ' *' : ''})';
}

/// Barres « Revenus vs dépenses » **[V]** (§2, E14) : six mois civils jusqu'au
/// mois en cours pour [PeriodKind.monthly], les sept jours de la semaine en
/// cours (lundi à dimanche) pour [PeriodKind.weekly]. Les jours après
/// [today] restent vides : les opérations planifiées n'y comptent pas
/// (ADR-0008).
List<FlowBar> flowBars(
  PeriodKind kind,
  DailyFlows daily,
  CivilDate today,
  Currency currency,
) {
  FlowBar bar(CivilDate from, CivilDate to, {required bool current}) {
    final totals = sumFlows(daily, from, to, currency);
    return FlowBar(
      start: from,
      income: totals.income,
      expense: totals.expense,
      current: current,
    );
  }

  switch (kind) {
    case PeriodKind.monthly:
      return [
        for (var k = statisticsMonths - 1; k >= 0; k--)
          bar(
            _monthStart(today, -k),
            _monthStart(today, -k).lastOfMonth,
            current: k == 0,
          ),
      ];
    case PeriodKind.weekly:
      return [
        for (final day in Period.containing(PeriodKind.weekly, today).days)
          bar(day, day, current: day == today),
      ];
  }
}

/// Revenus et dépenses de [from] à [to], bornes comprises.
FlowTotals sumFlows(
  DailyFlows daily,
  CivilDate from,
  CivilDate to,
  Currency currency,
) {
  var income = Money.zero(currency);
  var expense = Money.zero(currency);
  for (final MapEntry(key: day, value: totals) in daily.entries) {
    if (day < from || day > to) continue;
    income += totals.income;
    expense += totals.expense;
  }
  return FlowTotals(income: income, expense: expense);
}

/// Une ligne de « Répartition des dépenses » (E14).
@immutable
final class CategoryShare {
  const CategoryShare({
    required this.categoryId,
    required this.amount,
    required this.percent,
    required this.relative,
  });

  final String categoryId;
  final Money amount;

  /// Part du total, arrondie à l'unité.
  final int percent;

  /// Longueur de la mini-barre : rapport à la plus grosse catégorie (0 à 1).
  final double relative;

  @override
  bool operator ==(Object other) =>
      other is CategoryShare &&
      other.categoryId == categoryId &&
      other.amount == amount &&
      other.percent == percent &&
      other.relative == relative;

  @override
  int get hashCode => Object.hash(categoryId, amount, percent, relative);

  @override
  String toString() => 'CategoryShare($categoryId $amount $percent %)';
}

/// Répartition des dépenses **[V]** (§2, E14) : toutes les catégories ayant
/// une dépense, de la plus grosse à la plus petite (à montant égal, par
/// identifiant, pour un ordre stable). Vide sans dépense.
List<CategoryShare> categoryBreakdown(Map<String, Money> byCategory) {
  final ranked = byCategory.entries.where((e) => e.value.isPositive).toList()
    ..sort((a, b) {
      final byAmount = b.value.compareTo(a.value);
      return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
    });
  if (ranked.isEmpty) return const [];
  final currency = ranked.first.value.currency;
  final total = Money.sum(ranked.map((e) => e.value), currency).minor;
  final largest = ranked.first.value.minor;
  return [
    for (final e in ranked)
      CategoryShare(
        categoryId: e.key,
        amount: e.value,
        percent: (e.value.minor * 100 + total ~/ 2) ~/ total,
        relative: e.value.minor / largest,
      ),
  ];
}

/// Dépenses d'une période comparées à la précédente.
@immutable
final class SpendingComparison {
  const SpendingComparison({required this.current, required this.previous});

  final Money current;
  final Money previous;

  /// Écart en pour cent, arrondi à l'unité (le prototype :
  /// `round((cur / prev − 1) × 100)`). `null` sans dépense sur la période
  /// précédente : aucun pourcentage n'a de sens (proposition **[INFÉRÉ]**,
  /// le prototype affiche alors « +0 % »).
  int? get percent {
    if (!previous.isPositive) return null;
    return ((current.minor / previous.minor - 1) * 100).round();
  }

  /// On dépense plus que la période précédente : badge ambre, sinon vert.
  bool get spendsMore => (percent ?? 0) > 0;

  @override
  bool operator ==(Object other) =>
      other is SpendingComparison &&
      other.current == current &&
      other.previous == previous;

  @override
  int get hashCode => Object.hash(current, previous);

  @override
  String toString() => 'SpendingComparison($current vs $previous)';
}

/// « Comparaison hebdomadaire » **[V]** (§2, E14) : dépenses réalisées de la
/// semaine en cours contre celles de toute la semaine précédente, comme le
/// prototype.
SpendingComparison weekComparison(
  DailyFlows daily,
  CivilDate today,
  Currency currency,
) {
  final week = Period.containing(PeriodKind.weekly, today);
  final previous = week.previous;
  return SpendingComparison(
    current: sumFlows(daily, week.start, week.end, currency).expense,
    previous: sumFlows(daily, previous.start, previous.end, currency).expense,
  );
}

/// « Évolution des dépenses » du mois **[V]** (§2, E14) : cumul jour par jour
/// du mois en cours jusqu'à aujourd'hui, contre le cumul du mois précédent.
@immutable
final class MonthTrend {
  const MonthTrend({
    required this.month,
    required this.current,
    required this.previous,
    required this.comparison,
    required this.comparedDay,
  });

  final Period month;

  /// Cumul des dépenses du jour 1 à aujourd'hui, un point par jour.
  final List<Money> current;

  /// Cumul du mois précédent, un point par jour, sur les jours qu'il partage
  /// avec l'axe du mois en cours (un mois précédent de 31 jours s'arrête au
  /// 30 sur un axe de 30 jours).
  final List<Money> previous;

  /// Cumul au jour d'aujourd'hui contre le cumul du mois précédent au même
  /// jour (« Novembre (au 14) » / « Octobre (au 14) »).
  final SpendingComparison comparison;

  /// Jour du mois précédent comparé : celui d'aujourd'hui, ou son dernier
  /// jour s'il est plus court (le 31 mars se compare au 28 février).
  final int comparedDay;

  /// Plus grande valeur des deux courbes, pour l'échelle du graphique.
  Money get maximum {
    var max = Money.zero(comparison.current.currency);
    for (final v in [...current, ...previous]) {
      if (v > max) max = v;
    }
    return max;
  }
}

MonthTrend monthTrend(DailyFlows daily, CivilDate today, Currency currency) {
  final month = Period.containing(PeriodKind.monthly, today);
  final previousMonth = month.previous;
  List<Money> cumulative(Period period, int days) {
    var total = Money.zero(currency);
    return [
      for (var d = 0; d < days; d++)
        total +=
            daily[period.start.addDays(d)]?.expense ?? Money.zero(currency),
    ];
  }

  final current = cumulative(month, today.day);
  final previous = cumulative(
    previousMonth,
    previousMonth.lengthInDays < month.lengthInDays
        ? previousMonth.lengthInDays
        : month.lengthInDays,
  );
  final comparedDay = today.day < previousMonth.lengthInDays
      ? today.day
      : previousMonth.lengthInDays;
  final previousFull = cumulative(previousMonth, previousMonth.lengthInDays);
  return MonthTrend(
    month: month,
    current: current,
    previous: previous,
    comparison: SpendingComparison(
      current: current.last,
      previous: previousFull[comparedDay - 1],
    ),
    comparedDay: comparedDay,
  );
}

/// Premier jour du mois décalé de [offset] mois par rapport à celui de
/// [date].
CivilDate _monthStart(CivilDate date, int offset) {
  final index = date.year * 12 + (date.month - 1) + offset;
  return CivilDate(index ~/ 12, index % 12 + 1, 1);
}
