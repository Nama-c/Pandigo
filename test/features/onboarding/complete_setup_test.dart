import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/result.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/data/drift_category_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/onboarding/domain/complete_setup.dart';
import 'package:pandigo/features/settings/data/drift_settings_repository.dart';

import '../../core/database/test_database.dart';

void main() {
  group('premier budget (E03, étape 3)', () {
    test('catégorie obligatoire', () {
      expect(
        validateFirstBudget(
          categoryId: null,
          period: PeriodKind.monthly,
          limitMajor: 50000,
          currency: Currency.xof,
        ).failureOrNull,
        isA<SetupBudgetCategoryMissing>(),
      );
    });

    test('limite vide ou nulle refusée', () {
      for (final limit in [null, 0]) {
        expect(
          validateFirstBudget(
            categoryId: 'c',
            period: PeriodKind.monthly,
            limitMajor: limit,
            currency: Currency.xof,
          ).failureOrNull,
          isA<SetupBudgetLimitMissing>(),
        );
      }
    });

    test('la limite est saisie en unités principales de la devise', () {
      final xof = validateFirstBudget(
        categoryId: 'c',
        period: PeriodKind.weekly,
        limitMajor: 50000,
        currency: Currency.xof,
      ).valueOrNull!;
      expect(xof.limit, const Money(50000, Currency.xof));
      expect(xof.period, PeriodKind.weekly);
      final eur = validateFirstBudget(
        categoryId: 'c',
        period: PeriodKind.monthly,
        limitMajor: 300,
        currency: Currency.eur,
      ).valueOrNull!;
      expect(eur.limit, const Money(30000, Currency.eur));
    });
  });

  group('CompleteSetup', () {
    late TestClock time;
    late PandigoDatabase db;
    late DriftSettingsRepository settings;
    late DriftCategoryRepository categories;
    late DriftBudgetRepository budgets;
    late CompleteSetup completeSetup;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      settings = DriftSettingsRepository(db, clock: time.clock);
      categories = DriftCategoryRepository(db, clock: time.clock);
      budgets = DriftBudgetRepository(db, clock: time.clock);
      completeSetup = CompleteSetup(
        settings: settings,
        categories: categories,
        budgets: budgets,
      );
    });
    tearDown(() => db.close());

    test('sans aucun choix : XOF, aucune favorite, aucun budget', () async {
      final result = await completeSetup(const SetupChoices());
      expect(result, isA<Ok<Object?, SetupFailure>>());
      expect(result.valueOrNull, isNull);
      expect(await settings.watchOnboardingCompleted().first, isTrue);
      expect(await settings.watchMainCurrency().first, Currency.xof);
      final active = await categories.watchActive(FlowType.expense).first;
      expect(active.where((c) => c.isFavorite), isEmpty);
      expect(await db.select(db.budgets).get(), isEmpty);
    });

    test('devise, favorites et premier budget enregistrés', () async {
      final result = await completeSetup(
        SetupChoices(
          currency: Currency.eur,
          favoriteCategoryIds: {presetId('transport'), presetId('leisure')},
          budget: FirstBudget(
            categoryId: presetId('food'),
            period: PeriodKind.monthly,
            limit: const Money(30000, Currency.eur),
          ),
        ),
      );
      final budget = result.valueOrNull!;
      expect(budget.limit, const Money(30000, Currency.eur));
      expect(await settings.watchMainCurrency().first, Currency.eur);
      final active = await categories.watchActive(FlowType.expense).first;
      expect(active.take(2).map((c) => c.presetKey), ['transport', 'leisure']);
      expect(await settings.watchOnboardingCompleted().first, isTrue);
    });

    test(
      'budget refusé : la première utilisation n\'est pas terminée',
      () async {
        final result = await completeSetup(
          SetupChoices(
            budget: FirstBudget(
              categoryId: presetId('salary'),
              period: PeriodKind.monthly,
              limit: const Money(1, Currency.xof),
            ),
          ),
        );
        expect(result.failureOrNull, isA<SetupBudgetRejected>());
        expect(await settings.watchOnboardingCompleted().first, isFalse);
      },
    );
  });
}
