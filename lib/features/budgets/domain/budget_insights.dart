import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import 'budget.dart';

/// Pourcentage consommé arrondi à l'unité (« 86 % »), calculé en entiers.
int budgetPercent(Money spent, Money limit) =>
    (spent.minor * 100 + limit.minor ~/ 2) ~/ limit.minor;

/// Dépense déjà enregistrée qu'une modification remplace (E09) : elle ne
/// compte pas deux fois dans l'aperçu.
typedef CountedExpense = ({String categoryId, Money amount, CivilDate date});

/// Budget dans lequel compte une dépense de [categoryId], en [currency], datée
/// du [date] : le budget **mensuel**, sinon l'hebdomadaire (D-35, Q-29),
/// actif, dans la même devise (ADR-0007), et seulement si la dépense tombe
/// dans sa période en cours sans être planifiée (D-36, ADR-0008).
BudgetUsage? budgetForExpense({
  required List<BudgetUsage> monthly,
  required List<BudgetUsage> weekly,
  required String categoryId,
  required Currency currency,
  required CivilDate date,
  required CivilDate today,
}) {
  if (date.isAfter(today)) return null;
  for (final usages in [monthly, weekly]) {
    for (final usage in usages) {
      if (usage.budget.categoryId == categoryId &&
          !usage.budget.isSuspended &&
          usage.budget.limit.currency == currency &&
          usage.period.contains(date)) {
        return usage;
      }
    }
  }
  return null;
}

/// Effet d'une dépense sur son budget (aperçu de E09, toast) : avant et après
/// l'enregistrement.
@immutable
final class BudgetImpact {
  const BudgetImpact({
    required this.budget,
    required this.before,
    required this.after,
  });

  /// Effet de [amount] sur [usage] ; [replaced] : la dépense modifiée, déjà
  /// comptée dans `usage.spent` si elle tombe dans ce budget.
  factory BudgetImpact.of(
    BudgetUsage usage,
    Money amount, {
    CountedExpense? replaced,
    required CivilDate today,
  }) {
    var before = usage.spent;
    if (replaced != null &&
        replaced.categoryId == usage.budget.categoryId &&
        replaced.amount.currency == usage.budget.limit.currency &&
        usage.period.contains(replaced.date) &&
        !replaced.date.isAfter(today)) {
      before = before - replaced.amount;
    }
    return BudgetImpact(
      budget: usage.budget,
      before: before,
      after: before + amount,
    );
  }

  final Budget budget;

  /// Dépensé sans la dépense saisie.
  final Money before;

  /// Dépensé avec elle.
  final Money after;

  Money get limit => budget.limit;
  double get ratioBefore => before.minor / limit.minor;
  double get ratioAfter => after.minor / limit.minor;
  int get percentBefore => budgetPercent(before, limit);
  int get percentAfter => budgetPercent(after, limit);
  BudgetStatus get statusAfter => budgetStatus(after, limit);

  /// Montant au-delà de la limite après la saisie ; nul sans dépassement.
  Money get overBy {
    final over = after - limit;
    return over.isPositive ? over : Money.zero(limit.currency);
  }
}

/// Résumé de E12 pour une période : Σ limites, Σ dépensé, reste et statut,
/// dans une devise.
@immutable
final class BudgetPeriodSummary {
  const BudgetPeriodSummary({
    required this.period,
    required this.limit,
    required this.spent,
  });

  final Period period;
  final Money limit;
  final Money spent;

  /// « Restant » ; négatif : « Dépassement total ».
  Money get remaining => limit - spent;
  BudgetStatus get status => budgetStatus(spent, limit);
  double get ratio => spent.minor / limit.minor;
}

/// Résumé des budgets actifs de [usages] dans [currency] ; `null` sans
/// budget actif dans cette devise. Les budgets d'une autre devise ne s'y
/// ajoutent jamais (ADR-0007, N-01).
BudgetPeriodSummary? summarizeBudgets(
  List<BudgetUsage> usages,
  Currency currency,
) {
  final counted = [
    for (final u in usages)
      if (!u.budget.isSuspended && u.budget.limit.currency == currency) u,
  ];
  if (counted.isEmpty) return null;
  return BudgetPeriodSummary(
    period: counted.first.period,
    limit: Money.sum(counted.map((u) => u.budget.limit), currency),
    spent: Money.sum(counted.map((u) => u.spent), currency),
  );
}

/// Cartes de E12 : triées par part consommée décroissante **[V]** (§2,
/// E12) ; à égalité, l'ordre reçu.
List<BudgetUsage> sortByConsumption(List<BudgetUsage> usages) {
  final indexed = usages.indexed.toList()
    ..sort((a, b) {
      final byRatio = b.$2.ratio.compareTo(a.$2.ratio);
      return byRatio != 0 ? byRatio : a.$1.compareTo(b.$1);
    });
  return [for (final (_, u) in indexed) u];
}

/// Alertes du tableau de bord **[V]** (§2, E05) : au plus [max] budgets
/// actifs de la période à 80 % ou plus, par part consommée décroissante.
List<BudgetUsage> budgetAlerts(List<BudgetUsage> usages, {int max = 2}) =>
    sortByConsumption([
      for (final u in usages)
        if (!u.budget.isSuspended && u.status != BudgetStatus.ok) u,
    ]).take(max).toList();
