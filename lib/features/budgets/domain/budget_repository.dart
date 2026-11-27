import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import 'budget.dart';

/// Erreurs attendues sur les budgets (E13).
sealed class BudgetFailure extends Failure {
  const BudgetFailure();
}

/// « Indiquez une limite supérieure à 0 ».
final class BudgetLimitNotPositive extends BudgetFailure {
  const BudgetLimitNotPositive();
  @override
  String get code => 'budget.limit_not_positive';
}

/// Plus de 9 chiffres.
final class BudgetLimitTooLarge extends BudgetFailure {
  const BudgetLimitTooLarge();
  @override
  String get code => 'budget.limit_too_large';
}

/// La catégorie n'existe pas.
final class BudgetCategoryNotFound extends BudgetFailure {
  const BudgetCategoryNotFound();
  @override
  String get code => 'budget.category_not_found';
}

/// Un budget ne porte que sur une catégorie de dépense (§7.8, règle 6).
final class BudgetCategoryNotExpense extends BudgetFailure {
  const BudgetCategoryNotExpense();
  @override
  String get code => 'budget.category_not_expense';
}

/// La catégorie a déjà un budget sur cette période (« déjà suivi ») ; à la
/// restauration, un autre budget a pris la place entre-temps.
final class BudgetAlreadyExists extends BudgetFailure {
  const BudgetAlreadyExists();
  @override
  String get code => 'budget.already_exists';
}

/// Aucun budget actif (ou, pour une restauration, en corbeille) n'a cet
/// identifiant.
final class BudgetNotFound extends BudgetFailure {
  const BudgetNotFound();
  @override
  String get code => 'budget.not_found';
}

/// Accès aux budgets. Chaque écriture ajoute un événement au journal
/// `budget_revisions` (D-17). La suppression met le budget à la corbeille
/// pendant 30 jours, puis il est purgé (D-16).
abstract interface class BudgetRepository {
  /// Crée un budget dans la devise de [limit].
  Future<Result<Budget, BudgetFailure>> create({
    required String categoryId,
    required PeriodKind period,
    required Money limit,
  });

  /// Change la limite ; la nouvelle limite s'applique à la période courante
  /// (ADR-0010, la rétroactivité restant ouverte, N-06). La devise reste celle
  /// du budget.
  Future<Result<Budget, BudgetFailure>> changeLimit(String id, Money limit);

  Future<Result<Budget, BudgetFailure>> suspend(String id);
  Future<Result<Budget, BudgetFailure>> resume(String id);

  /// Met le budget à la corbeille (après confirmation).
  Future<Result<Budget, BudgetFailure>> delete(String id);

  /// Sort le budget de la corbeille, si sa place (catégorie, période) est
  /// libre.
  Future<Result<Budget, BudgetFailure>> restore(String id);

  /// Budgets non supprimés d'un type de période, suspendus compris, avec leur
  /// consommation sur la période qui contient [today].
  Stream<List<BudgetUsage>> watchUsage(
    PeriodKind period, {
    required CivilDate today,
  });

  /// Budgets supprimés depuis moins de 30 jours.
  Stream<List<Budget>> watchTrash({required DateTime now});

  /// « Vider la corbeille » (D-64) : efface définitivement les budgets de la
  /// corbeille et leur journal ; renvoie leur nombre.
  Future<int> emptyTrash();
}
