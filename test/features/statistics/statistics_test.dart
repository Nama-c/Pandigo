import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/statistics/domain/statistics.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

/// Règles des statistiques (E14), le samedi 14 novembre 2026.
void main() {
  const xof = Currency.xof;
  final today = CivilDate(2026, 11, 14);
  Money m(int v) => Money(v, xof);
  FlowTotals f({int income = 0, int expense = 0}) =>
      FlowTotals(income: m(income), expense: m(expense));

  test('premier jour lu : le 1er juin pour novembre', () {
    expect(statisticsStart(today), CivilDate(2026, 6, 1));
    expect(statisticsStart(CivilDate(2027, 2, 3)), CivilDate(2026, 9, 1));
  });

  group('barres revenus / dépenses', () {
    final daily = <CivilDate, FlowTotals>{
      CivilDate(2026, 5, 31): f(expense: 999), // avant les six mois
      CivilDate(2026, 6, 10): f(income: 240000, expense: 198000),
      CivilDate(2026, 10, 1): f(expense: 1000),
      CivilDate(2026, 10, 31): f(income: 265000, expense: 188000),
      CivilDate(2026, 11, 9): f(expense: 3000),
      CivilDate(2026, 11, 14): f(income: 250000, expense: 8600),
    };

    test('Mois : six mois civils jusqu\'au mois en cours', () {
      final bars = flowBars(PeriodKind.monthly, daily, today, xof);
      expect(bars.map((b) => b.start), [
        for (var month = 6; month <= 11; month++) CivilDate(2026, month, 1),
      ]);
      expect(bars.first.income, m(240000));
      expect(bars.first.expense, m(198000));
      expect(bars[4].expense, m(189000));
      expect(bars.last.income, m(250000));
      expect(bars.last.expense, m(11600));
      expect(bars.map((b) => b.current), [
        false,
        false,
        false,
        false,
        false,
        true,
      ]);
    });

    test('Mois : à cheval sur deux années', () {
      final bars = flowBars(
        PeriodKind.monthly,
        const {},
        CivilDate(2027, 1, 5),
        xof,
      );
      expect(bars.first.start, CivilDate(2026, 8, 1));
      expect(bars.last.start, CivilDate(2027, 1, 1));
    });

    test('Semaine : du lundi au dimanche, jour courant marqué', () {
      final bars = flowBars(PeriodKind.weekly, daily, today, xof);
      expect(bars.map((b) => b.start), [
        for (var d = 9; d <= 15; d++) CivilDate(2026, 11, d),
      ]);
      expect(bars.first.expense, m(3000));
      expect(bars[5].income, m(250000));
      expect(bars[5].current, isTrue);
      expect(bars.where((b) => b.current), hasLength(1));
      expect(bars.last.expense, m(0));
    });
  });

  group('répartition', () {
    test('toutes les catégories, triées, parts et mini-barres', () {
      final shares = categoryBreakdown({
        'food': m(41000),
        'transport': m(12000),
        'leisure': m(26500),
        'zero': m(0),
        'bills': m(12000),
      });
      expect(shares.map((s) => s.categoryId), [
        'food',
        'leisure',
        'bills',
        'transport',
      ]);
      // 91 500 au total.
      expect(shares.map((s) => s.percent), [45, 29, 13, 13]);
      expect(shares.first.relative, 1);
      expect(shares[1].relative, closeTo(26500 / 41000, 1e-9));
    });

    test('vide sans dépense', () {
      expect(categoryBreakdown(const {}), isEmpty);
    });
  });

  group('comparaison', () {
    test('écart arrondi, plus ou moins', () {
      final more = SpendingComparison(current: m(120), previous: m(100));
      expect(more.percent, 20);
      expect(more.spendsMore, isTrue);
      final less = SpendingComparison(current: m(94500), previous: m(107200));
      expect(less.percent, -12);
      expect(less.spendsMore, isFalse);
      final same = SpendingComparison(current: m(100), previous: m(100));
      expect(same.percent, 0);
      expect(same.spendsMore, isFalse);
    });

    test('sans dépense précédente : pas de pourcentage', () {
      final none = SpendingComparison(current: m(5000), previous: m(0));
      expect(none.percent, isNull);
      expect(none.spendsMore, isFalse);
    });

    test('semaine : en cours contre toute la semaine précédente', () {
      final cmp = weekComparison(
        {
          CivilDate(2026, 11, 1): f(expense: 999), // deux semaines avant
          CivilDate(2026, 11, 2): f(expense: 1000),
          CivilDate(2026, 11, 8): f(expense: 2000, income: 50000),
          CivilDate(2026, 11, 9): f(expense: 4500),
        },
        today,
        xof,
      );
      expect(cmp.current, m(4500));
      expect(cmp.previous, m(3000));
      expect(cmp.percent, 50);
    });
  });

  group('courbe cumulée du mois', () {
    test('cumul jour par jour, mois précédent au même jour', () {
      final trend = monthTrend(
        {
          CivilDate(2026, 10, 1): f(expense: 8000),
          CivilDate(2026, 10, 14): f(expense: 2000),
          CivilDate(2026, 10, 15): f(expense: 5000),
          CivilDate(2026, 10, 31): f(expense: 7000),
          CivilDate(2026, 11, 2): f(expense: 3000, income: 250000),
          CivilDate(2026, 11, 14): f(expense: 9000),
        },
        today,
        xof,
      );
      expect(trend.month.start, CivilDate(2026, 11, 1));
      expect(trend.current, hasLength(14));
      expect(trend.current.first, m(0));
      expect(trend.current[1], m(3000));
      expect(trend.current.last, m(12000));
      // Octobre a 31 jours : l'axe de novembre s'arrête au 30.
      expect(trend.previous, hasLength(30));
      expect(trend.previous.first, m(8000));
      expect(trend.previous.last, m(15000));
      expect(trend.comparedDay, 14);
      expect(trend.comparison.current, m(12000));
      expect(trend.comparison.previous, m(10000));
      expect(trend.comparison.percent, 20);
      expect(trend.maximum, m(15000));
    });

    test('le 31 mars se compare au 28 février', () {
      final trend = monthTrend(
        {
          CivilDate(2027, 2, 28): f(expense: 4000),
          CivilDate(2027, 3, 31): f(expense: 1000),
        },
        CivilDate(2027, 3, 31),
        xof,
      );
      expect(trend.previous, hasLength(28));
      expect(trend.comparedDay, 28);
      expect(trend.comparison.previous, m(4000));
      expect(trend.comparison.current, m(1000));
    });

    test('premier jour du mois, sans aucune dépense', () {
      final trend = monthTrend(const {}, CivilDate(2026, 12, 1), xof);
      expect(trend.current, [m(0)]);
      expect(trend.comparison.percent, isNull);
      expect(trend.maximum, m(0));
    });
  });
}
