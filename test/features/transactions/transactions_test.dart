import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/import_batch.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:pandigo/features/transactions/domain/transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction_rules.dart';

import '../../core/database/test_database.dart';

void main() {
  final today = CivilDate(2026, 11, 14);

  TransactionDraft draft({
    FlowType type = FlowType.expense,
    int amount = 8200,
    Currency currency = Currency.xof,
    String category = 'food',
    CivilDate? on,
    CivilTime? at,
    String? description,
  }) => TransactionDraft(
    type: type,
    amount: Money(amount, currency),
    categoryId: presetId(category),
    occurredOn: on ?? today,
    occurredTime: at ?? CivilTime(12, 40),
    description: description,
  );

  group('règles de saisie (§7.8, règles 2 et 3)', () {
    test('montant strictement positif, 9 chiffres au plus', () {
      expect(
        checkAmount(const Money(0, Currency.xof)),
        isA<TransactionAmountNotPositive>(),
      );
      expect(checkAmount(const Money(999999999, Currency.xof)), isNull);
      expect(
        checkAmount(const Money(1000000000, Currency.xof)),
        isA<TransactionAmountTooLarge>(),
      );
      // Proposition : 9 chiffres avant la virgule pour EUR et USD (N-02).
      expect(checkAmount(const Money(99999999999, Currency.eur)), isNull);
      expect(
        checkAmount(const Money(100000000000, Currency.eur)),
        isA<TransactionAmountTooLarge>(),
      );
    });

    test('description vide : nom de la catégorie à l\'affichage', () {
      expect(cleanDescription('  '), isNull);
      expect(cleanDescription(null), isNull);
      expect(cleanDescription(' Taxi bureau '), 'Taxi bureau');
    });
  });

  group('DriftTransactionRepository', () {
    late TestClock time;
    late PandigoDatabase db;
    late TransactionRepository repo;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      repo = DriftTransactionRepository(
        db,
        clock: time.clock,
        newId: sequentialIds('tx'),
      );
    });
    tearDown(() => db.close());

    Future<Transaction> create(TransactionDraft d) async =>
        (await repo.create(d)).valueOrNull!;

    test('création', () async {
      final tx = await create(draft(description: ' Marché '));
      expect(tx.id, 'tx-1');
      expect(tx.amount, const Money(8200, Currency.xof));
      expect(tx.signedAmount, const Money(-8200, Currency.xof));
      expect(tx.description, 'Marché');
      expect(tx.source, TransactionSource.manual);
      expect(tx.createdAt, time.current.toUtc());
      expect(tx.isDeleted, isFalse);
    });

    test('refus : montant, catégorie inconnue, type différent', () async {
      expect(
        (await repo.create(draft(amount: 0))).failureOrNull,
        isA<TransactionAmountNotPositive>(),
      );
      expect(
        (await repo.create(draft(amount: 1000000000))).failureOrNull,
        isA<TransactionAmountTooLarge>(),
      );
      expect(
        (await repo.create(
          TransactionDraft(
            type: FlowType.expense,
            amount: const Money(1, Currency.xof),
            categoryId: 'inconnue',
            occurredOn: today,
            occurredTime: CivilTime(9, 0),
          ),
        )).failureOrNull,
        isA<TransactionCategoryNotFound>(),
      );
      expect(
        (await repo.create(
          draft(type: FlowType.income, category: 'food'),
        )).failureOrNull,
        isA<TransactionCategoryTypeMismatch>(),
      );
      expect(await repo.watchHistory(today: today).first, isEmpty);
    });

    test('modification de tous les champs', () async {
      final tx = await create(draft());
      time.advance(const Duration(minutes: 5));
      final updated = (await repo.update(
        tx.id,
        draft(
          type: FlowType.income,
          category: 'salary',
          amount: 250000,
          on: CivilDate(2026, 11, 1),
        ),
      )).valueOrNull!;
      expect(updated.type, FlowType.income);
      expect(updated.occurredOn, CivilDate(2026, 11, 1));
      expect(updated.createdAt, tx.createdAt);
      expect(updated.updatedAt.isAfter(tx.updatedAt), isTrue);
    });

    test(
      'historique : réalisées seulement, jour puis heure décroissants',
      () async {
        await create(draft(on: CivilDate(2026, 11, 13), at: CivilTime(18, 0)));
        await create(draft(at: CivilTime(8, 15)));
        await create(draft(at: CivilTime(19, 30)));
        await create(draft(on: CivilDate(2026, 11, 20))); // planifiée
        await create(
          draft(type: FlowType.income, category: 'salary', amount: 1),
        );
        final history = await repo.watchHistory(today: today).first;
        expect(history.map((t) => '${t.occurredOn} ${t.occurredTime}'), [
          '2026-11-14 19:30',
          '2026-11-14 12:40',
          '2026-11-14 08:15',
          '2026-11-13 18:00',
        ]);
        final expenses = await repo
            .watchHistory(today: today, type: FlowType.expense)
            .first;
        expect(expenses, hasLength(3));
        final incomes = await repo
            .watchHistory(today: today, type: FlowType.income)
            .first;
        expect(incomes.single.type, FlowType.income);
      },
    );

    test(
      'planifiée → réalisée au changement de jour, sans traitement',
      () async {
        final tomorrow = today.addDays(1);
        await create(draft(on: tomorrow));
        expect(await repo.watchHistory(today: today).first, isEmpty);
        expect(await repo.watchPlanned(today: today).first, hasLength(1));
        expect(await repo.watchHistory(today: tomorrow).first, hasLength(1));
        expect(await repo.watchPlanned(today: tomorrow).first, isEmpty);
      },
    );

    test('opérations planifiées par date croissante', () async {
      await create(draft(on: CivilDate(2026, 12, 25)));
      await create(draft(on: CivilDate(2026, 11, 30)));
      final planned = await repo.watchPlanned(today: today).first;
      expect(planned.map((t) => t.occurredOn.toIso()), [
        '2026-11-30',
        '2026-12-25',
      ]);
    });

    test('suppression logique, corbeille et restauration', () async {
      final tx = await create(draft());
      final deleted = (await repo.delete(tx.id)).valueOrNull!;
      expect(deleted.isDeleted, isTrue);
      expect(await repo.watchHistory(today: today).first, isEmpty);
      expect(await repo.watchById(tx.id).first, isNull);
      expect((await repo.watchTrash(now: time.current).first).single.id, tx.id);
      expect(
        (await repo.update(tx.id, draft())).failureOrNull,
        isA<TransactionNotFound>(),
      );
      expect(
        (await repo.delete(tx.id)).failureOrNull,
        isA<TransactionNotFound>(),
      );
      final restored = (await repo.restore(tx.id)).valueOrNull!;
      expect(restored.isDeleted, isFalse);
      expect(await repo.watchHistory(today: today).first, hasLength(1));
      expect(
        (await repo.restore(tx.id)).failureOrNull,
        isA<TransactionNotFound>(),
      );
    });

    test('après 30 jours, la corbeille ne la montre plus', () async {
      final tx = await create(draft());
      await repo.delete(tx.id);
      time.advance(const Duration(days: 29, hours: 23));
      expect(await repo.watchTrash(now: time.current).first, hasLength(1));
      time.advance(const Duration(hours: 1));
      expect(await repo.watchTrash(now: time.current).first, isEmpty);
      expect(
        (await repo.restore(tx.id)).failureOrNull,
        isA<TransactionNotFound>(),
      );
    });

    test(
      'import : tout ou rien, source et lot, annulation (ADR-0020)',
      () async {
        final result = await repo.importAll(
          fileName: 'releve.csv',
          format: ImportFormat.csv,
          drafts: [
            draft(description: 'Taxi', category: 'transport'),
            draft(type: FlowType.income, category: 'salary', amount: 150000),
          ],
        );
        final batch = result.valueOrNull!;
        expect(batch.fileName, 'releve.csv');
        expect(await repo.findImportBatch(batch.id), batch);
        final imported = await repo.watchHistory(today: today).first;
        expect(imported, hasLength(2));
        expect(
          imported.every((t) => t.source == TransactionSource.import),
          isTrue,
        );
        expect(imported.every((t) => t.importBatchId == batch.id), isTrue);

        // Une ligne invalide : rien n'est importé.
        final refused = await repo.importAll(
          fileName: 'autre.csv',
          format: ImportFormat.csv,
          drafts: [
            draft(),
            draft(type: FlowType.income),
          ],
        );
        expect(refused.failureOrNull, isA<TransactionCategoryTypeMismatch>());
        expect(await repo.watchHistory(today: today).first, hasLength(2));
        expect(await db.select(db.importBatches).get(), hasLength(1));

        // Annuler l'import : le lot va à la corbeille, restaurable.
        expect(await repo.undoImport(batch.id), 2);
        expect(await repo.watchHistory(today: today).first, isEmpty);
        expect(await repo.watchTrash(now: time.current).first, hasLength(2));
        expect(await repo.undoImport(batch.id), 0);
      },
    );

    test(
      'transactions actives d\'un intervalle (doublons d\'import)',
      () async {
        await create(draft(on: CivilDate(2026, 11, 10)));
        await create(draft(on: CivilDate(2026, 11, 12)));
        await create(draft(on: CivilDate(2026, 11, 20))); // Planifiée.
        final trashed = await create(draft(on: CivilDate(2026, 11, 11)));
        await repo.delete(trashed.id);
        final found = await repo.findActiveBetween(
          CivilDate(2026, 11, 11),
          CivilDate(2026, 11, 20),
        );
        expect(found.map((t) => t.occurredOn.day), unorderedEquals([12, 20]));
      },
    );

    test('nombre de transactions actives par catégorie', () async {
      await create(draft());
      await create(draft(on: CivilDate(2026, 11, 20))); // Planifiée.
      await create(draft(category: 'transport'));
      final trashed = await create(draft(category: 'transport'));
      await repo.delete(trashed.id);
      expect(await repo.watchCountsByCategory().first, {
        presetId('food'): 2,
        presetId('transport'): 1,
      });
    });

    test('« Tout restaurer » et « Vider » (D-27)', () async {
      final kept = await create(draft(description: 'Active'));
      final a = await create(draft(description: 'A'));
      final b = await create(draft(description: 'B'));
      final old = await create(draft(description: 'Ancienne'));
      await repo.delete(old.id);
      time.advance(const Duration(days: 31));
      await repo.delete(a.id);
      await repo.delete(b.id);

      // Seules les transactions de la corbeille reviennent, pas une purgeable.
      expect(await repo.restoreAll(), 2);
      expect(await repo.watchTrash(now: time.current).first, isEmpty);
      expect(await repo.watchHistory(today: today).first, hasLength(3));
      expect(await repo.watchById(old.id).first, isNull);

      await repo.delete(a.id);
      expect(await repo.emptyTrash(), 1);
      expect(await repo.watchTrash(now: time.current).first, isEmpty);
      expect(
        (await repo.restore(a.id)).failureOrNull,
        isA<TransactionNotFound>(),
      );
      // Les transactions actives ne sont jamais touchées.
      expect(await repo.watchById(kept.id).first, isNotNull);
      expect(await repo.watchById(b.id).first, isNotNull);
    });

    test(
      'totaux d\'une période, par devise, sans corbeille ni planifiées',
      () async {
        final month = Period.containing(PeriodKind.monthly, today);
        await create(draft(amount: 8200));
        await create(draft(amount: 1800, on: CivilDate(2026, 11, 1)));
        await create(
          draft(type: FlowType.income, category: 'salary', amount: 250000),
        );
        await create(draft(amount: 1250, currency: Currency.eur));
        await create(draft(amount: 999, on: CivilDate(2026, 10, 31)));
        await create(draft(amount: 777, on: CivilDate(2026, 11, 20)));
        final deleted = await create(draft(amount: 555));
        await repo.delete(deleted.id);

        final totals = await repo.watchPeriodTotals(month, today: today).first;
        expect(totals.keys, unorderedEquals([Currency.xof, Currency.eur]));
        expect(totals[Currency.xof]!.expense, const Money(10000, Currency.xof));
        expect(totals[Currency.xof]!.income, const Money(250000, Currency.xof));
        expect(totals[Currency.xof]!.net, const Money(240000, Currency.xof));
        expect(totals[Currency.eur]!.expense, const Money(1250, Currency.eur));
        expect(totals[Currency.eur]!.income, const Money.zero(Currency.eur));
      },
    );

    test('dépenses d\'une période par catégorie et par devise (E05)', () async {
      final week = Period.containing(PeriodKind.weekly, today);
      await create(draft(amount: 8200));
      await create(draft(amount: 1800, on: CivilDate(2026, 11, 9)));
      await create(draft(category: 'transport', amount: 3500));
      await create(
        draft(type: FlowType.income, category: 'salary', amount: 250000),
      );
      await create(draft(amount: 1250, currency: Currency.eur));
      await create(draft(amount: 999, on: CivilDate(2026, 11, 8)));
      await create(draft(amount: 777, on: CivilDate(2026, 11, 15)));
      final deleted = await create(draft(amount: 555));
      await repo.delete(deleted.id);

      final byCategory = await repo
          .watchExpensesByCategory(week, today: today)
          .first;
      expect(byCategory[Currency.xof], {
        presetId('food'): const Money(10000, Currency.xof),
        presetId('transport'): const Money(3500, Currency.xof),
      });
      expect(byCategory[Currency.eur], {
        presetId('food'): const Money(1250, Currency.eur),
      });
    });

    test('totaux par jour et par devise, réalisés seulement (E14)', () async {
      await create(draft(amount: 8200));
      await create(draft(amount: 1800));
      await create(
        draft(type: FlowType.income, category: 'salary', amount: 250000),
      );
      await create(draft(amount: 3500, on: CivilDate(2026, 11, 9)));
      await create(draft(amount: 1250, currency: Currency.eur));
      await create(draft(amount: 999, on: CivilDate(2026, 5, 31)));
      await create(draft(amount: 777, on: CivilDate(2026, 11, 20)));
      final deleted = await create(draft(amount: 555));
      await repo.delete(deleted.id);

      final daily = await repo
          .watchDailyTotals(CivilDate(2026, 6, 1), today, today: today)
          .first;
      expect(daily.keys, unorderedEquals([Currency.xof, Currency.eur]));
      expect(daily[Currency.xof], {
        today: const FlowTotals(
          income: Money(250000, Currency.xof),
          expense: Money(10000, Currency.xof),
        ),
        CivilDate(2026, 11, 9): const FlowTotals(
          income: Money.zero(Currency.xof),
          expense: Money(3500, Currency.xof),
        ),
      });
      expect(daily[Currency.eur], {
        today: const FlowTotals(
          income: Money.zero(Currency.eur),
          expense: Money(1250, Currency.eur),
        ),
      });
    });

    test(
      'toutes les actives, planifiées comprises, par date et heure (D-41)',
      () async {
        await create(draft(description: 'B', on: CivilDate(2026, 11, 14)));
        await create(
          draft(
            description: 'A',
            on: CivilDate(2026, 11, 14),
            at: CivilTime(8, 0),
          ),
        );
        await create(
          draft(description: 'Planifiée', on: CivilDate(2026, 12, 1)),
        );
        await create(
          draft(
            description: 'Euro',
            currency: Currency.eur,
            on: CivilDate(2026, 1, 3),
          ),
        );
        final deleted = await create(draft(description: 'Supprimée'));
        await repo.delete(deleted.id);

        final all = await repo.findAllActive();
        expect(all.map((t) => t.description), ['Euro', 'A', 'B', 'Planifiée']);
        expect(await repo.watchActiveCount().first, 4);
      },
    );

    test('historique limité aux plus récentes (E05)', () async {
      await create(draft(description: 'A', on: CivilDate(2026, 11, 10)));
      await create(draft(description: 'B', on: CivilDate(2026, 11, 14)));
      await create(draft(description: 'C', on: CivilDate(2026, 11, 12)));
      await create(
        draft(description: 'Planifiée', on: CivilDate(2026, 11, 20)),
      );
      final recent = await repo.watchHistory(today: today, limit: 2).first;
      expect(recent.map((t) => t.description), ['B', 'C']);
      expect(await repo.watchHistory(today: today).first, hasLength(3));
    });
  });
}
