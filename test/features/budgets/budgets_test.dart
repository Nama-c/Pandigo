import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/budgets/domain/budget.dart';
import 'package:pandigo/features/budgets/domain/budget_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../../core/database/test_database.dart';

Money xof(int minor) => Money(minor, Currency.xof);

void main() {
  final today = CivilDate(2026, 11, 14);

  group('statut (§7.8, règle 7)', () {
    test('< 80 % dans la limite, ≥ 80 % proche, ≥ 100 % dépassé', () {
      final limit = xof(10000);
      expect(budgetStatus(xof(0), limit), BudgetStatus.ok);
      expect(budgetStatus(xof(7999), limit), BudgetStatus.ok);
      expect(budgetStatus(xof(8000), limit), BudgetStatus.warn);
      expect(budgetStatus(xof(9999), limit), BudgetStatus.warn);
      expect(budgetStatus(xof(10000), limit), BudgetStatus.over);
      expect(budgetStatus(xof(11300), limit), BudgetStatus.over);
    });

    test('pas d\'arrondi : 79,99 % reste dans la limite', () {
      expect(budgetStatus(xof(7999), xof(10000)), BudgetStatus.ok);
      expect(budgetStatus(xof(2), xof(3)), BudgetStatus.ok); // 66,7 %
      expect(budgetStatus(xof(4), xof(5)), BudgetStatus.warn); // 80 %
    });

    test('mêmes seuils que les design tokens', () {
      expect(budgetWarnPercent / 100, PdgBudgetRules.warnThreshold);
      expect(budgetOverPercent / 100, PdgBudgetRules.overThreshold);
    });
  });

  group('DriftBudgetRepository', () {
    late TestClock time;
    late PandigoDatabase db;
    late BudgetRepository repo;
    late DriftTransactionRepository transactions;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      repo = DriftBudgetRepository(
        db,
        clock: time.clock,
        newId: sequentialIds('b'),
      );
      transactions = DriftTransactionRepository(db, clock: time.clock);
    });
    tearDown(() => db.close());

    Future<Budget> create({
      String category = 'food',
      PeriodKind period = PeriodKind.monthly,
      int limit = 10000,
    }) async => (await repo.create(
      categoryId: presetId(category),
      period: period,
      limit: xof(limit),
    )).valueOrNull!;

    Future<void> spend(
      int amount, {
      String category = 'food',
      CivilDate? on,
      Currency currency = Currency.xof,
    }) async {
      final result = await transactions.create(
        TransactionDraft(
          type: FlowType.expense,
          amount: Money(amount, currency),
          categoryId: presetId(category),
          occurredOn: on ?? today,
          occurredTime: CivilTime(10, 0),
        ),
      );
      expect(result.isOk, isTrue);
    }

    Future<List<String>> journal(String budgetId) async =>
        (await (db.select(db.budgetRevisions)
                  ..where((r) => r.budgetId.equals(budgetId))
                  ..orderBy([(r) => OrderingTerm.asc(r.occurredAt)]))
                .get())
            .map((r) => '${r.event}:${r.limitMinor}')
            .toList();

    test('création, catégorie de dépense uniquement (règle 6)', () async {
      final budget = await create();
      expect(budget.limit, xof(10000));
      expect(budget.period, PeriodKind.monthly);
      expect(
        (await repo.create(
          categoryId: presetId('salary'),
          period: PeriodKind.monthly,
          limit: xof(1),
        )).failureOrNull,
        isA<BudgetCategoryNotExpense>(),
      );
      expect(
        (await repo.create(
          categoryId: 'inconnue',
          period: PeriodKind.monthly,
          limit: xof(1),
        )).failureOrNull,
        isA<BudgetCategoryNotFound>(),
      );
    });

    test('limite : positive, 9 chiffres au plus', () async {
      Future<BudgetFailure?> failure(int limit) async => (await repo.create(
        categoryId: presetId('food'),
        period: PeriodKind.weekly,
        limit: xof(limit),
      )).failureOrNull;
      expect(await failure(0), isA<BudgetLimitNotPositive>());
      expect(await failure(1000000000), isA<BudgetLimitTooLarge>());
    });

    test(
      'un seul par (catégorie, période) ; semaine et mois coexistent',
      () async {
        await create();
        await create(period: PeriodKind.weekly);
        expect(
          (await repo.create(
            categoryId: presetId('food'),
            period: PeriodKind.monthly,
            limit: xof(5),
          )).failureOrNull,
          isA<BudgetAlreadyExists>(),
        );
      },
    );

    test('dépensé : dépenses réalisées de la catégorie, de la période et de '
        'la devise du budget', () async {
      final budget = await create();
      await spend(5000);
      await spend(3200, on: CivilDate(2026, 11, 1));
      await spend(900, on: CivilDate(2026, 10, 31)); // mois précédent
      await spend(700, on: CivilDate(2026, 11, 20)); // planifiée
      await spend(600, category: 'transport'); // autre catégorie
      await spend(500, currency: Currency.eur); // autre devise
      final deleted = (await transactions.create(
        TransactionDraft(
          type: FlowType.expense,
          amount: xof(400),
          categoryId: presetId('food'),
          occurredOn: today,
          occurredTime: CivilTime(11, 0),
        ),
      )).valueOrNull!;
      await transactions.delete(deleted.id);

      final usage =
          (await repo.watchUsage(PeriodKind.monthly, today: today).first)
              .single;
      expect(usage.budget.id, budget.id);
      expect(usage.spent, xof(8200));
      expect(usage.remaining, xof(1800));
      expect(usage.status, BudgetStatus.warn);
      expect(usage.ratio, closeTo(0.82, 1e-9));
      expect(usage.period.start, CivilDate(2026, 11, 1));
    });

    test('semaine du lundi au dimanche', () async {
      await create(period: PeriodKind.weekly);
      await spend(1000, on: CivilDate(2026, 11, 9)); // lundi
      await spend(2000, on: CivilDate(2026, 11, 8)); // dimanche précédent
      final usage =
          (await repo.watchUsage(PeriodKind.weekly, today: today).first).single;
      expect(usage.spent, xof(1000));
    });

    test('dépassement : jamais bloquant, la saisie reste possible', () async {
      await create(limit: 1000);
      await spend(1130);
      final usage =
          (await repo.watchUsage(PeriodKind.monthly, today: today).first)
              .single;
      expect(usage.status, BudgetStatus.over);
      expect(usage.remaining, xof(-130));
    });

    test(
      'reste à dépenser : budgets non suspendus, par devise (règle 9)',
      () async {
        await create(limit: 10000);
        final transport = await create(category: 'transport', limit: 5000);
        final leisure = await create(category: 'leisure', limit: 2000);
        await spend(8200);
        await spend(2260, category: 'leisure');
        await repo.suspend(transport.id);
        final usages = await repo
            .watchUsage(PeriodKind.monthly, today: today)
            .first;
        expect(usages, hasLength(3));
        expect(remainingToSpend(usages), {Currency.xof: xof(1800 - 260)});
        expect(
          usages.firstWhere((u) => u.budget.id == leisure.id).status,
          BudgetStatus.over,
        );
      },
    );

    test(
      'modifier, suspendre, reprendre ; chaque étape est journalisée',
      () async {
        final budget = await create();
        expect((await repo.changeLimit(budget.id, xof(12000))).isOk, isTrue);
        expect(
          (await repo.suspend(budget.id)).valueOrNull!.isSuspended,
          isTrue,
        );
        expect(
          (await repo.resume(budget.id)).valueOrNull!.isSuspended,
          isFalse,
        );
        expect(await journal(budget.id), [
          'created:10000',
          'limit_changed:12000',
          'suspended:12000',
          'resumed:12000',
        ]);
      },
    );

    test('la limite garde la devise du budget', () async {
      final budget = await create();
      expect(
        () => repo.changeLimit(budget.id, const Money(100, Currency.eur)),
        throwsA(isA<CurrencyMismatchError>()),
      );
    });

    test('suppression vers la corbeille, restauration (D-16)', () async {
      final budget = await create();
      await repo.delete(budget.id);
      expect(
        await repo.watchUsage(PeriodKind.monthly, today: today).first,
        isEmpty,
      );
      expect(
        (await repo.watchTrash(now: time.current).first).single.id,
        budget.id,
      );
      // La place est libre : un nouveau budget peut la prendre…
      final replacement = await create(limit: 3000);
      // … et l'ancien ne peut plus revenir.
      expect(
        (await repo.restore(budget.id)).failureOrNull,
        isA<BudgetAlreadyExists>(),
      );
      await repo.delete(replacement.id);
      expect((await repo.restore(budget.id)).isOk, isTrue);
      expect(await journal(budget.id), [
        'created:10000',
        'deleted:10000',
        'restored:10000',
      ]);
    });

    test('vider la corbeille : budgets et journal effacés (D-64)', () async {
      final kept = await create();
      final trashed = await create(category: 'transport');
      await repo.delete(trashed.id);
      expect(await repo.emptyTrash(), 1);
      expect(await repo.watchTrash(now: time.current).first, isEmpty);
      expect(await journal(trashed.id), isEmpty);
      expect(await journal(kept.id), ['created:10000']);
      expect(
        (await repo.watchUsage(PeriodKind.monthly, today: today).first)
            .single
            .budget
            .id,
        kept.id,
      );
    });

    test(
      'reprise : toutes les dépenses de la période comptent (D-63)',
      () async {
        final budget = await create();
        await spend(2000);
        await repo.suspend(budget.id);
        // Dépense faite pendant la suspension.
        await spend(3000);
        await repo.resume(budget.id);
        final [usage] = await repo
            .watchUsage(PeriodKind.monthly, today: today)
            .first;
        expect(usage.spent, xof(5000));
        // Nouvelle limite : tout de suite sur la période en cours (D-63).
        await repo.changeLimit(budget.id, xof(4000));
        final [changed] = await repo
            .watchUsage(PeriodKind.monthly, today: today)
            .first;
        expect(changed.status, BudgetStatus.over);
      },
    );

    test('budget inconnu ou supprimé', () async {
      final budget = await create();
      await repo.delete(budget.id);
      expect(
        (await repo.suspend(budget.id)).failureOrNull,
        isA<BudgetNotFound>(),
      );
      expect(
        (await repo.changeLimit('inconnu', xof(1))).failureOrNull,
        isA<BudgetNotFound>(),
      );
    });

    test('le flux suit les nouvelles dépenses', () async {
      await create();
      final spent = <int>[];
      final subscription = repo
          .watchUsage(PeriodKind.monthly, today: today)
          .listen((usages) => spent.add(usages.single.spent.minor));
      await pumpEventQueue();
      await spend(2500);
      await pumpEventQueue();
      await subscription.cancel();
      expect(spent, [0, 2500]);
    });
  });
}
