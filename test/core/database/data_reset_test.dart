import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/data_reset.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/preset_categories.dart';
import 'package:pandigo/core/error/diagnostics_log.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/balance/data/drift_balance_repository.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/data/drift_category_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/settings/data/drift_settings_repository.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import 'test_database.dart';

/// « Effacer toutes les données » (D-39).
void main() {
  late TestClock time;
  late PandigoDatabase db;

  setUp(() {
    time = TestClock();
    db = memoryDatabase(time);
  });
  tearDown(() => db.close());

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');

  test('tout est effacé, les catégories prédéfinies reviennent', () async {
    final transactions = DriftTransactionRepository(db, clock: time.clock);
    final categories = DriftCategoryRepository(db, clock: time.clock);
    final settings = DriftSettingsRepository(db, clock: time.clock);
    final log = MemoryDiagnosticsLog()..record(DiagnosticEvent('app.start'));

    final custom = (await categories.create(
      name: 'Tontine',
      type: FlowType.expense,
      iconKey: 'other',
      colorKey: 'orange',
    )).valueOrNull!;
    await categories.archive(presetId('education'));
    final kept = (await transactions.create(
      TransactionDraft(
        type: FlowType.expense,
        amount: const Money(5000, Currency.xof),
        categoryId: custom.id,
        occurredOn: CivilDate(2026, 11, 14),
        occurredTime: CivilTime(9, 0),
      ),
    )).valueOrNull!;
    final trashed = (await transactions.create(
      TransactionDraft(
        type: FlowType.expense,
        amount: const Money(1000, Currency.xof),
        categoryId: presetId('food'),
        occurredOn: CivilDate(2026, 11, 14),
        occurredTime: CivilTime(9, 0),
      ),
    )).valueOrNull!;
    await transactions.delete(trashed.id);
    final budget = DriftBudgetRepository(db, clock: time.clock);
    await budget.create(
      categoryId: presetId('food'),
      period: PeriodKind.monthly,
      limit: const Money(60000, Currency.xof),
    );
    await DriftBalanceRepository(
      db,
      clock: time.clock,
    ).setOpeningBalance(const Money(10000, Currency.xof));
    await settings.setOnboardingCompleted();
    await settings.setMainCurrency(Currency.eur);

    await DataReset(db, log).eraseAll();

    for (final table in [
      'transactions',
      'import_batches',
      'budgets',
      'budget_revisions',
      'opening_balance_revisions',
      'payment_suggestions',
      'settings',
    ]) {
      expect(await count(table), 0, reason: table);
    }
    final all = await categories.watchAll().first;
    expect(
      all.map((c) => c.id),
      unorderedEquals(presetCategories.map((p) => p.id)),
    );
    expect(all.where((c) => c.isArchived), isEmpty);
    expect(await transactions.watchById(kept.id).first, isNull);
    expect(await settings.watchOnboardingCompleted().first, isFalse);
    expect(await settings.watchMainCurrency().first, Currency.xof);
    expect(await log.read(), isEmpty);

    // La base reste utilisable, clés étrangères comprises.
    expect(
      (await transactions.create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(700, Currency.xof),
          categoryId: presetId('food'),
          occurredOn: CivilDate(2026, 11, 14),
          occurredTime: CivilTime(9, 0),
        ),
      )).valueOrNull,
      isNotNull,
    );
    final broken = await db.customSelect('PRAGMA foreign_key_check').get();
    expect(broken, isEmpty);
  });
}
