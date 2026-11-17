import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/period.dart';

/// Limite souple de dépenses sur une catégorie de dépense, par semaine ou par
/// mois **[V]**. Elle ne bloque jamais une saisie.
@immutable
final class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.period,
    required this.limit,
    required this.suspendedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  final String id;
  final String categoryId;
  final PeriodKind period;

  /// Limite, dans la devise du budget : seules les dépenses de cette devise
  /// comptent (ADR-0007).
  final Money limit;

  final DateTime? suspendedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isSuspended => suspendedAt != null;
  bool get isDeleted => deletedAt != null;

  @override
  bool operator ==(Object other) =>
      other is Budget &&
      other.id == id &&
      other.categoryId == categoryId &&
      other.period == period &&
      other.limit == limit &&
      other.suspendedAt == suspendedAt &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    categoryId,
    period,
    limit,
    suspendedAt,
    createdAt,
    updatedAt,
    deletedAt,
  );

  @override
  String toString() => 'Budget($id, ${period.name}, $limit)';
}

/// Statut d'un budget (§7.8, règle 7).
enum BudgetStatus {
  /// Moins de 80 % consommés.
  ok,

  /// 80 % ou plus : « Bientôt atteint ».
  warn,

  /// 100 % ou plus : « Dépassé ». La saisie reste possible.
  over,
}

/// Seuils **[V]**, en pourcentage de la limite. `PdgBudgetRules` (design
/// tokens) porte les mêmes valeurs ; un test vérifie qu'elles concordent.
const budgetWarnPercent = 80;
const budgetOverPercent = 100;

/// Statut de [spent] face à [limit], calculé en entiers (aucun arrondi).
BudgetStatus budgetStatus(Money spent, Money limit) {
  final scaledSpent = spent.minor * 100;
  if (scaledSpent >= limit.minor * budgetOverPercent) return BudgetStatus.over;
  if (scaledSpent >= limit.minor * budgetWarnPercent) return BudgetStatus.warn;
  return BudgetStatus.ok;
}

/// Consommation d'un budget sur sa période courante.
@immutable
final class BudgetUsage {
  const BudgetUsage({
    required this.budget,
    required this.period,
    required this.spent,
  });

  final Budget budget;

  /// Période courante du budget.
  final Period period;

  /// Dépenses réalisées de la catégorie dans la période, dans la devise du
  /// budget.
  final Money spent;

  BudgetStatus get status => budgetStatus(spent, budget.limit);

  /// Limite moins dépensé : négatif en cas de dépassement.
  Money get remaining => budget.limit - spent;

  /// Part consommée, pour les barres et les anneaux (1,0 = 100 %).
  double get ratio => spent.minor / budget.limit.minor;

  @override
  bool operator ==(Object other) =>
      other is BudgetUsage &&
      other.budget == budget &&
      other.period == period &&
      other.spent == spent;

  @override
  int get hashCode => Object.hash(budget, period, spent);
}

/// Reste à dépenser d'une période, par devise : Σ limites − Σ dépensé des
/// budgets non suspendus (§7.8, règle 9). Négatif : « Budgets dépassés de ».
Map<Currency, Money> remainingToSpend(Iterable<BudgetUsage> usages) {
  final result = <Currency, Money>{};
  for (final usage in usages) {
    if (usage.budget.isSuspended) continue;
    final currency = usage.budget.limit.currency;
    result[currency] =
        (result[currency] ?? Money.zero(currency)) + usage.remaining;
  }
  return result;
}
