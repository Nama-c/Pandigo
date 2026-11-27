import 'package:meta/meta.dart';

import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/domain/budget_repository.dart';
import '../../categories/domain/category_repository.dart';
import '../../settings/domain/settings_repository.dart';

/// Erreurs de la configuration (E03, étape 3).
sealed class SetupFailure extends Failure {
  const SetupFailure();
}

/// « Choisissez une catégorie, ou passez cette étape. »
final class SetupBudgetCategoryMissing extends SetupFailure {
  const SetupBudgetCategoryMissing();
  @override
  String get code => 'setup.budget_category_missing';
}

/// « Indiquez une limite supérieure à 0. »
final class SetupBudgetLimitMissing extends SetupFailure {
  const SetupBudgetLimitMissing();
  @override
  String get code => 'setup.budget_limit_missing';
}

/// Le budget a été refusé par les règles des budgets.
final class SetupBudgetRejected extends SetupFailure {
  const SetupBudgetRejected(this.reason);

  final BudgetFailure reason;

  @override
  String get code => 'setup.budget_rejected';
}

/// Premier budget demandé à l'étape 3.
@immutable
final class FirstBudget {
  const FirstBudget({
    required this.categoryId,
    required this.period,
    required this.limit,
  });

  final String categoryId;
  final PeriodKind period;
  final Money limit;
}

/// Ce que l'utilisateur a choisi pendant la configuration. Tout est facultatif
/// **[V]** : sans choix, la devise reste XOF, aucune favorite, aucun budget.
@immutable
final class SetupChoices {
  const SetupChoices({
    this.currency = Currency.defaultCurrency,
    this.favoriteCategoryIds = const {},
    this.budget,
  });

  final Currency currency;
  final Set<String> favoriteCategoryIds;
  final FirstBudget? budget;
}

/// Vérifie la saisie de l'étape 3 : une catégorie et une limite strictement
/// positive, saisie en unités principales dans la devise choisie.
Result<FirstBudget, SetupFailure> validateFirstBudget({
  required String? categoryId,
  required PeriodKind period,
  required int? limitMajor,
  required Currency currency,
}) {
  if (categoryId == null) return const Err(SetupBudgetCategoryMissing());
  if (limitMajor == null || limitMajor <= 0) {
    return const Err(SetupBudgetLimitMissing());
  }
  return Ok(
    FirstBudget(
      categoryId: categoryId,
      period: period,
      limit: Money(limitMajor * currency.minorPerMajor, currency),
    ),
  );
}

/// Termine la configuration (E03) : devise principale, favorites, premier
/// budget éventuel (créé comme n'importe quel budget), puis première
/// utilisation marquée comme terminée. Aucun code d'accès n'est créé **[V]**.
///
/// Si le budget est refusé, rien n'est marqué : l'utilisateur reste sur
/// l'étape 3 avec le message.
final class CompleteSetup {
  const CompleteSetup({
    required this.settings,
    required this.categories,
    required this.budgets,
  });

  final SettingsRepository settings;
  final CategoryRepository categories;
  final BudgetRepository budgets;

  /// Renvoie le budget créé, ou `null` sans budget.
  Future<Result<Budget?, SetupFailure>> call(SetupChoices choices) async {
    Budget? created;
    final budget = choices.budget;
    if (budget != null) {
      final result = await budgets.create(
        categoryId: budget.categoryId,
        period: budget.period,
        limit: budget.limit,
      );
      switch (result) {
        case Ok(:final value):
          created = value;
        case Err(:final failure):
          return Err(SetupBudgetRejected(failure));
      }
    }
    await settings.setMainCurrency(choices.currency);
    for (final id in choices.favoriteCategoryIds) {
      await categories.setFavorite(id, favorite: true);
    }
    await settings.setOnboardingCompleted();
    return Ok(created);
  }
}
