import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/budgets/domain/budget.dart';
import 'package:pandigo/features/budgets/domain/budget_insights.dart';

Money xof(int minor) => Money(minor, Currency.xof);

final today = CivilDate(2026, 11, 14);
final month = Period.containing(PeriodKind.monthly, today);
final week = Period.containing(PeriodKind.weekly, today);

BudgetUsage usage(
  String id, {
  String category = 'food',
  PeriodKind kind = PeriodKind.monthly,
  required Money limit,
  required Money spent,
  bool suspended = false,
}) => BudgetUsage(
  budget: Budget(
    id: id,
    categoryId: category,
    period: kind,
    limit: limit,
    suspendedAt: suspended ? DateTime(2026, 11, 1) : null,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
    deletedAt: null,
  ),
  period: kind == PeriodKind.monthly ? month : week,
  spent: spent,
);

void main() {
  group('budgetPercent', () {
    test('arrondi à l\'unité, en entiers', () {
      expect(budgetPercent(xof(8600), xof(10000)), 86);
      expect(budgetPercent(xof(11300), xof(10000)), 113);
      expect(budgetPercent(xof(2), xof(3)), 67);
      expect(budgetPercent(xof(0), xof(3)), 0);
    });
  });

  group('budgetForExpense (D-35, D-36)', () {
    final monthly = usage('m', limit: xof(60000), spent: xof(10000));
    final weekly = usage(
      'w',
      kind: PeriodKind.weekly,
      limit: xof(15000),
      spent: xof(5000),
    );

    BudgetUsage? pick({
      List<BudgetUsage>? m,
      List<BudgetUsage>? w,
      String category = 'food',
      Currency currency = Currency.xof,
      CivilDate? date,
    }) => budgetForExpense(
      monthly: m ?? [monthly],
      weekly: w ?? [weekly],
      categoryId: category,
      currency: currency,
      date: date ?? today,
      today: today,
    );

    test('le mensuel d\'abord', () => expect(pick(), monthly));

    test('l\'hebdomadaire sans mensuel', () {
      expect(pick(m: []), weekly);
    });

    test('rien pour une autre catégorie ou une autre devise', () {
      expect(pick(category: 'transport'), isNull);
      expect(pick(currency: Currency.eur), isNull);
    });

    test('rien pour une date future (opération planifiée)', () {
      expect(pick(date: today.addDays(1)), isNull);
    });

    test('rien hors de la période en cours', () {
      expect(pick(date: CivilDate(2026, 10, 31)), isNull);
      // Hors de la semaine, mais dans le mois : le mensuel.
      expect(pick(date: CivilDate(2026, 11, 2)), monthly);
      expect(pick(m: [], date: CivilDate(2026, 11, 2)), isNull);
    });

    test('un budget suspendu ne compte pas', () {
      final suspended = usage(
        's',
        limit: xof(60000),
        spent: xof(0),
        suspended: true,
      );
      expect(pick(m: [suspended]), weekly);
    });
  });

  group('BudgetImpact', () {
    final food = usage('m', limit: xof(10000), spent: xof(6200));

    test('avant, après, statut et dépassement', () {
      final impact = BudgetImpact.of(food, xof(2400), today: today);
      expect(impact.percentBefore, 62);
      expect(impact.percentAfter, 86);
      expect(impact.statusAfter, BudgetStatus.warn);
      expect(impact.overBy, xof(0));

      final over = BudgetImpact.of(food, xof(5100), today: today);
      expect(over.statusAfter, BudgetStatus.over);
      expect(over.percentAfter, 113);
      expect(over.overBy, xof(1300));
    });

    test('une modification ne compte pas deux fois la dépense', () {
      final impact = BudgetImpact.of(
        food,
        xof(3000),
        today: today,
        replaced: (categoryId: 'food', amount: xof(2000), date: today),
      );
      expect(impact.before, xof(4200));
      expect(impact.after, xof(7200));
    });

    test('la dépense remplacée hors du budget n\'est pas retirée', () {
      for (final replaced in [
        (categoryId: 'transport', amount: xof(2000), date: today),
        (categoryId: 'food', amount: xof(2000), date: CivilDate(2026, 10, 2)),
        (categoryId: 'food', amount: xof(2000), date: today.addDays(3)),
      ]) {
        final impact = BudgetImpact.of(
          food,
          xof(3000),
          today: today,
          replaced: replaced,
        );
        expect(impact.before, xof(6200), reason: '$replaced');
      }
    });
  });

  group('résumé et tri de E12', () {
    test('Σ limites et Σ dépensé dans la devise principale', () {
      final summary = summarizeBudgets([
        usage('a', limit: xof(60000), spent: xof(41500)),
        usage('b', category: 'fun', limit: xof(20000), spent: xof(22600)),
        usage(
          'c',
          category: 'x',
          limit: xof(9999),
          spent: xof(0),
          suspended: true,
        ),
        usage(
          'd',
          category: 'y',
          limit: const Money(5000, Currency.eur),
          spent: const Money(100, Currency.eur),
        ),
      ], Currency.xof)!;
      expect(summary.limit, xof(80000));
      expect(summary.spent, xof(64100));
      expect(summary.remaining, xof(15900));
      expect(summary.status, BudgetStatus.warn);
      expect(summary.period, month);
    });

    test('aucun budget actif dans la devise : pas de résumé', () {
      expect(summarizeBudgets([], Currency.xof), isNull);
    });

    test('tri par part consommée décroissante, stable', () {
      final a = usage('a', limit: xof(100), spent: xof(48));
      final b = usage('b', limit: xof(100), spent: xof(113));
      final c = usage('c', limit: xof(100), spent: xof(82));
      final d = usage('d', limit: xof(200), spent: xof(96));
      expect(sortByConsumption([a, b, c, d]), [b, c, a, d]);
    });
  });

  group('alertes de E05', () {
    test('≥ 80 %, actives, par part décroissante, 2 au plus', () {
      final ok = usage('ok', limit: xof(100), spent: xof(79));
      final warn = usage('warn', limit: xof(100), spent: xof(82));
      final over = usage('over', limit: xof(100), spent: xof(113));
      final full = usage('full', limit: xof(100), spent: xof(100));
      final suspended = usage(
        'susp',
        limit: xof(100),
        spent: xof(200),
        suspended: true,
      );
      expect(budgetAlerts([ok, warn, over, full, suspended]), [over, full]);
      expect(budgetAlerts([ok, warn]), [warn]);
      expect(budgetAlerts([ok]), isEmpty);
    });
  });
}
