import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/trash_purge.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import 'test_database.dart';

void main() {
  late TestClock time;
  late PandigoDatabase db;
  late DriftTransactionRepository transactions;
  late DriftBudgetRepository budgets;
  late MemoryDiagnosticsLog log;
  late TrashPurge purge;

  setUp(() {
    time = TestClock();
    db = memoryDatabase(time);
    transactions = DriftTransactionRepository(db, clock: time.clock);
    budgets = DriftBudgetRepository(db, clock: time.clock);
    log = MemoryDiagnosticsLog(clock: time.clock);
    purge = TrashPurge(db, clock: time.clock, log: log);
  });
  tearDown(() => db.close());

  Future<String> transaction({CivilDate? on}) async =>
      (await transactions.create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(1000, Currency.xof),
          categoryId: presetId('food'),
          occurredOn: on ?? CivilDate(2026, 11, 14),
          occurredTime: CivilTime(9, 0),
        ),
      )).valueOrNull!.id;

  Future<Set<String>> transactionIds() async =>
      (await db.select(db.transactions).get()).map((r) => r.id).toSet();

  test('purge à 30 jours, jamais une transaction active (ADR-0006)', () async {
    final old = await transaction();
    final recent = await transaction();
    final active = await transaction(on: CivilDate(2020, 1, 1));
    final planned = await transaction(on: CivilDate(2030, 1, 1));
    await transactions.delete(old);
    time.advance(const Duration(days: 2));
    await transactions.delete(recent);
    time.advance(const Duration(days: 28)); // old : 30 j ; recent : 28 j

    expect(await purge.run(), 1);
    expect(await transactionIds(), {recent, active, planned});
  });

  test('les budgets suivent la même règle (D-16), avec leur journal', () async {
    final budget = (await budgets.create(
      categoryId: presetId('food'),
      period: PeriodKind.monthly,
      limit: const Money(10000, Currency.xof),
    )).valueOrNull!;
    final kept = (await budgets.create(
      categoryId: presetId('transport'),
      period: PeriodKind.monthly,
      limit: const Money(5000, Currency.xof),
    )).valueOrNull!;
    await budgets.delete(budget.id);
    time.advance(const Duration(days: 31));

    expect(await purge.run(), 1);
    final remaining = await db.select(db.budgets).get();
    expect(remaining.single.id, kept.id);
    final revisions = await db.select(db.budgetRevisions).get();
    expect(revisions.every((r) => r.budgetId == kept.id), isTrue);
  });

  test('au plus une fois par jour civil', () async {
    expect(await purge.runIfDue(), 0);
    time.advance(const Duration(hours: 11)); // 23 h 40, même jour
    expect(await purge.runIfDue(), isNull);
    time.advance(const Duration(minutes: 30)); // lendemain 0 h 10
    expect(await purge.runIfDue(), 0);
  });

  test(
    'consignée dans le journal de diagnostic, sans donnée personnelle',
    () async {
      final id = await transaction();
      await transactions.delete(id);
      time.advance(const Duration(days: 30));
      await purge.run();
      final event = log.events.single;
      expect(event.name, 'trash.purged');
      expect(event.data['transactions'], 1);
      expect(event.data['budgets'], 0);
      expect(await log.read(), isNot(contains('1000')));
    },
  );
}
