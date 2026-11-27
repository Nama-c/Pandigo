import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../budgets/domain/budget.dart';
import '../domain/complete_setup.dart';
import '../domain/onboarding_providers.dart';

/// État de la configuration (E03). Rien n'est écrit avant la fin, sauf
/// l'apparence, appliquée immédiatement **[V]**.
@immutable
final class SetupState {
  const SetupState({
    this.step = 0,
    this.currency = Currency.defaultCurrency,
    this.favorites = const {},
    this.period = PeriodKind.monthly,
    this.budgetCategoryId,
    this.limitMajor,
    this.failure,
    this.saving = false,
  });

  /// Étape, de 0 à 2.
  final int step;
  final Currency currency;

  /// Identifiants des catégories favorites, dans l'ordre de sélection.
  final Set<String> favorites;
  final PeriodKind period;
  final String? budgetCategoryId;

  /// Limite saisie, en unités principales (9 chiffres au plus).
  final int? limitMajor;
  final SetupFailure? failure;
  final bool saving;

  SetupState copyWith({
    int? step,
    Currency? currency,
    Set<String>? favorites,
    PeriodKind? period,
    String? Function()? budgetCategoryId,
    int? Function()? limitMajor,
    SetupFailure? Function()? failure,
    bool? saving,
  }) => SetupState(
    step: step ?? this.step,
    currency: currency ?? this.currency,
    favorites: favorites ?? this.favorites,
    period: period ?? this.period,
    budgetCategoryId: budgetCategoryId == null
        ? this.budgetCategoryId
        : budgetCategoryId(),
    limitMajor: limitMajor == null ? this.limitMajor : limitMajor(),
    failure: failure == null ? this.failure : failure(),
    saving: saving ?? this.saving,
  );
}

/// Fin de la configuration : le budget créé, s'il y en a un.
typedef SetupOutcome = ({Budget? budget});

/// Contrôleur de la configuration : orchestre le domaine, sans règle propre.
class SetupController extends Notifier<SetupState> {
  @override
  SetupState build() => const SetupState();

  void selectCurrency(Currency currency) =>
      state = state.copyWith(currency: currency);

  void toggleFavorite(String categoryId) {
    final favorites = {...state.favorites};
    if (!favorites.remove(categoryId)) favorites.add(categoryId);
    state = state.copyWith(favorites: favorites);
  }

  void selectPeriod(PeriodKind period) =>
      state = state.copyWith(period: period);

  void selectBudgetCategory(String categoryId) => state = state.copyWith(
    budgetCategoryId: () => categoryId,
    failure: () => null,
  );

  void setLimit(int? limitMajor) =>
      state = state.copyWith(limitMajor: () => limitMajor, failure: () => null);

  /// Étape suivante (« Continuer » ou « Passer » aux étapes 1 et 2).
  void next() {
    if (state.step < 2) state = state.copyWith(step: state.step + 1);
  }

  /// Étape précédente ; `false` à l'étape 1 (retour à la présentation).
  bool back() {
    if (state.step == 0) return false;
    state = state.copyWith(step: state.step - 1, failure: () => null);
    return true;
  }

  /// Termine la configuration ; avec [createBudget], vérifie et crée le
  /// premier budget. Renvoie `null` si l'utilisateur doit corriger l'étape 3.
  Future<SetupOutcome?> finish({required bool createBudget}) async {
    if (state.saving) return null;
    FirstBudget? budget;
    if (createBudget) {
      final validated = validateFirstBudget(
        categoryId: state.budgetCategoryId,
        period: state.period,
        limitMajor: state.limitMajor,
        currency: state.currency,
      );
      switch (validated) {
        case Ok(:final value):
          budget = value;
        case Err(:final failure):
          state = state.copyWith(failure: () => failure);
          return null;
      }
    }
    state = state.copyWith(saving: true);
    final result = await ref.read(completeSetupProvider)(
      SetupChoices(
        currency: state.currency,
        favoriteCategoryIds: state.favorites,
        budget: budget,
      ),
    );
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(saving: false);
        return (budget: value);
      case Err(:final failure):
        state = state.copyWith(saving: false, failure: () => failure);
        return null;
    }
  }
}

final setupControllerProvider =
    NotifierProvider.autoDispose<SetupController, SetupState>(
      SetupController.new,
    );
