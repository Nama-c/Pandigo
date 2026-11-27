import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction_providers.dart';
import '../domain/budget.dart';
import '../domain/budget_providers.dart';
import '../domain/budget_repository.dart';

/// Erreur affichée au-dessus du bouton de E13.
enum NewBudgetError {
  /// « Choisissez une catégorie ».
  categoryMissing,

  /// « Indiquez une limite supérieure à 0 ».
  limitMissing,

  /// La catégorie a reçu un budget entre-temps (proposition).
  taken,

  /// Échec inattendu (proposition).
  failed,
}

/// État de E13. Rien n'est écrit avant « Créer le budget ».
@immutable
final class NewBudgetState {
  const NewBudgetState({
    required this.period,
    required this.currency,
    required this.today,
    this.categoryId,
    this.limitMinor,
    this.spentByCategory = const {},
    this.error,
    this.saving = false,
    this.editingId,
  });

  final PeriodKind period;

  /// Budget modifié (D-62) : seule la limite change ; `null` en création.
  final String? editingId;

  bool get isEditing => editingId != null;

  /// Devise principale : celle du budget (ADR-0007).
  final Currency currency;
  final CivilDate today;
  final String? categoryId;

  /// Limite saisie, en unités mineures.
  final int? limitMinor;

  /// Dépenses réalisées de la période en cours, par catégorie, dans
  /// [currency] (aperçu « Déjà dépensé »).
  final Map<String, Money> spentByCategory;
  final NewBudgetError? error;
  final bool saving;

  Money? get limit => limitMinor == null ? null : Money(limitMinor!, currency);

  /// Déjà dépensé dans la catégorie choisie sur la période en cours.
  Money get alreadySpent => spentByCategory[categoryId] ?? Money.zero(currency);

  NewBudgetState copyWith({
    PeriodKind? period,
    String? Function()? categoryId,
    int? Function()? limitMinor,
    Map<String, Money>? spentByCategory,
    NewBudgetError? Function()? error,
    bool? saving,
  }) => NewBudgetState(
    period: period ?? this.period,
    currency: currency,
    today: today,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    limitMinor: limitMinor == null ? this.limitMinor : limitMinor(),
    spentByCategory: spentByCategory ?? this.spentByCategory,
    error: error == null ? this.error : error(),
    saving: saving ?? this.saving,
    editingId: editingId,
  );
}

/// Contrôleur de E13 : orchestre le dépôt des budgets, sans règle propre
/// (les limites sont vérifiées par le dépôt).
class NewBudgetController extends Notifier<NewBudgetState?> {
  @override
  NewBudgetState? build() => null;

  NewBudgetState get _state => state!;

  /// Ouvre E13 sur [period] (celle de E12).
  Future<void> start(PeriodKind period, Currency currency) async {
    state = NewBudgetState(
      period: period,
      currency: currency,
      today: ref.read(clockProvider).today(),
    );
    await _loadSpent();
  }

  /// Ouvre E13 sur [budget] pour en changer la limite (D-62) ; elle
  /// s'applique tout de suite à la période en cours (D-63).
  Future<void> startEdit(Budget budget) async {
    state = NewBudgetState(
      period: budget.period,
      currency: budget.limit.currency,
      today: ref.read(clockProvider).today(),
      categoryId: budget.categoryId,
      limitMinor: budget.limit.minor,
      editingId: budget.id,
    );
    await _loadSpent();
  }

  /// Changer de période réinitialise la catégorie **[V]** (§2, E13).
  Future<void> setPeriod(PeriodKind period) async {
    if (period == _state.period) return;
    state = _state.copyWith(
      period: period,
      categoryId: () => null,
      spentByCategory: const {},
      error: () => null,
    );
    await _loadSpent();
  }

  void selectCategory(String id) =>
      state = _state.copyWith(categoryId: () => id, error: () => null);

  void setLimit(int? minor) =>
      state = _state.copyWith(limitMinor: () => minor, error: () => null);

  Future<void> _loadSpent() async {
    final form = _state;
    final current = Period.containing(form.period, form.today);
    final transactions = await ref
        .read(transactionRepositoryProvider)
        .findActiveBetween(current.start, form.today);
    if (!ref.mounted || state?.period != form.period) return;
    final spent = <String, Money>{};
    for (final t in transactions) {
      if (t.type != FlowType.expense || t.amount.currency != form.currency) {
        continue;
      }
      spent[t.categoryId] =
          (spent[t.categoryId] ?? Money.zero(form.currency)) + t.amount;
    }
    state = _state.copyWith(spentByCategory: spent);
  }

  /// Crée le budget, ou change sa limite ; renvoie-le, ou `null` si E13
  /// affiche une erreur.
  Future<Budget?> save() async {
    final form = _state;
    if (form.saving) return null;
    final categoryId = form.categoryId;
    final limit = form.limit;
    if (categoryId == null) {
      state = form.copyWith(error: () => NewBudgetError.categoryMissing);
      return null;
    }
    if (limit == null || !limit.isPositive) {
      state = form.copyWith(error: () => NewBudgetError.limitMissing);
      return null;
    }
    state = form.copyWith(saving: true, error: () => null);
    final repository = ref.read(budgetRepositoryProvider);
    final editingId = form.editingId;
    final result = editingId == null
        ? await repository.create(
            categoryId: categoryId,
            period: form.period,
            limit: limit,
          )
        : await repository.changeLimit(editingId, limit);
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        state = _state.copyWith(saving: false);
        return value;
      case Err(:final failure):
        state = _state.copyWith(
          saving: false,
          error: () => switch (failure) {
            BudgetLimitNotPositive() ||
            BudgetLimitTooLarge() => NewBudgetError.limitMissing,
            BudgetAlreadyExists() => NewBudgetError.taken,
            _ => NewBudgetError.failed,
          },
        );
        return null;
    }
  }
}

final newBudgetControllerProvider =
    NotifierProvider.autoDispose<NewBudgetController, NewBudgetState?>(
      NewBudgetController.new,
    );
