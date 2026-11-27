import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/balance/data/drift_balance_repository.dart';
import 'package:pandigo/features/balance/domain/balance_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../../core/database/test_database.dart';

void main() {
  final today = CivilDate(2026, 11, 14);
  late TestClock time;
  late PandigoDatabase db;
  late BalanceRepository repo;
  late DriftTransactionRepository transactions;

  setUp(() {
    time = TestClock();
    db = memoryDatabase(time);
    repo = DriftBalanceRepository(db, clock: time.clock);
    transactions = DriftTransactionRepository(db, clock: time.clock);
  });
  tearDown(() => db.close());

  Future<String> add(
    FlowType type,
    int amount, {
    CivilDate? on,
    Currency currency = Currency.xof,
  }) async => (await transactions.create(
    TransactionDraft(
      type: type,
      amount: Money(amount, currency),
      categoryId: presetId(type == FlowType.expense ? 'food' : 'salary'),
      occurredOn: on ?? today,
      occurredTime: CivilTime(9, 0),
    ),
  )).valueOrNull!.id;

  test('sans données, aucun solde', () async {
    expect(await repo.watchBalances(today: today).first, isEmpty);
  });

  test('solde = revenus − dépenses réalisés, toutes dates (règle 8)', () async {
    await add(FlowType.income, 250000, on: CivilDate(2025, 1, 1));
    await add(FlowType.expense, 8200);
    await add(FlowType.expense, 100000, on: CivilDate(2026, 12, 1)); // future
    final deleted = await add(FlowType.expense, 5000);
    await transactions.delete(deleted);
    expect(await repo.watchBalances(today: today).first, {
      Currency.xof: const Money(241800, Currency.xof),
    });
  });

  test('solde négatif possible', () async {
    await add(FlowType.expense, 8200);
    expect(
      (await repo.watchBalances(today: today).first)[Currency.xof],
      const Money(-8200, Currency.xof),
    );
  });

  test('solde initial ajouté, devises jamais mélangées', () async {
    await repo.setOpeningBalance(const Money(-15000, Currency.xof));
    await repo.setOpeningBalance(const Money(5000, Currency.eur));
    await add(FlowType.income, 20000);
    await add(FlowType.expense, 1250, currency: Currency.eur);
    expect(await repo.watchBalances(today: today).first, {
      Currency.xof: const Money(5000, Currency.xof),
      Currency.eur: const Money(3750, Currency.eur),
    });
  });

  test('modifier le solde initial garde la trace (ADR-0009)', () async {
    await repo.setOpeningBalance(const Money(10000, Currency.xof));
    time.advance(const Duration(days: 1));
    await repo.setOpeningBalance(const Money(12000, Currency.xof));
    final openings = await repo.watchOpeningBalances().first;
    expect(openings[Currency.xof]!.amount, const Money(12000, Currency.xof));
    expect(openings[Currency.xof]!.recordedAt, time.current.toUtc());
    final revisions = await db.select(db.openingBalanceRevisions).get();
    expect(revisions, hasLength(2));
    expect(revisions.where((r) => r.supersededAt == null), hasLength(1));
  });

  test('retirer le solde initial sans effacer l\'historique', () async {
    await repo.setOpeningBalance(const Money(10000, Currency.xof));
    await repo.removeOpeningBalance(Currency.xof);
    expect(await repo.watchOpeningBalances().first, isEmpty);
    expect(await repo.watchBalances(today: today).first, isEmpty);
    expect(await db.select(db.openingBalanceRevisions).get(), hasLength(1));
  });

  test(
    'le solde initial n\'entre pas dans les revenus de la période',
    () async {
      await repo.setOpeningBalance(const Money(50000, Currency.xof));
      final totals = await transactions
          .watchPeriodTotals(
            Period.containing(PeriodKind.monthly, today),
            today: today,
          )
          .first;
      expect(totals, isEmpty);
    },
  );

  test('le solde suit les écritures', () async {
    final values = <Money?>[];
    final subscription = repo
        .watchBalances(today: today)
        .listen((b) => values.add(b[Currency.xof]));
    await pumpEventQueue();
    await add(FlowType.income, 1000);
    await pumpEventQueue();
    await repo.setOpeningBalance(const Money(500, Currency.xof));
    await pumpEventQueue();
    await subscription.cancel();
    expect(values, [
      null,
      const Money(1000, Currency.xof),
      const Money(1500, Currency.xof),
    ]);
  });
}
