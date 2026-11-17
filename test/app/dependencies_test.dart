import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/bootstrap.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/database_providers.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/trash_purge.dart';
import 'package:pandigo/core/error/diagnostics_providers.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/balance/domain/balance_providers.dart';
import 'package:pandigo/features/budgets/domain/budget_providers.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/categories/domain/category_providers.dart';
import 'package:pandigo/features/settings/domain/settings_providers.dart';
import 'package:pandigo/features/transactions/domain/transaction_providers.dart';
import 'package:riverpod/riverpod.dart';

import '../core/database/test_database.dart';

void main() {
  late TestClock time;
  late PandigoDatabase db;
  late MemoryDiagnosticsLog log;

  setUp(() {
    time = TestClock();
    db = memoryDatabase(time);
    log = MemoryDiagnosticsLog(clock: time.clock);
  });
  tearDown(() => db.close());

  test('sans branchement, un fournisseur du domaine le signale', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(() => container.read(categoryRepositoryProvider), throwsA(anything));
  });

  test('tous les fournisseurs sont branchés (ADR-0019)', () async {
    final container = ProviderContainer(
      overrides: [
        ...pandigoOverrides(database: db, log: log),
        clockProvider.overrideWithValue(time.clock),
      ],
    );
    addTearDown(container.dispose);

    container
      ..read(databaseProvider)
      ..read(diagnosticsLogProvider)
      ..read(trashPurgeProvider)
      ..read(transactionRepositoryProvider)
      ..read(budgetRepositoryProvider)
      ..read(balanceRepositoryProvider)
      ..read(settingsRepositoryProvider);
    final categories = await container
        .read(categoryRepositoryProvider)
        .watchActive(FlowType.income)
        .first;
    expect(categories, hasLength(5));
  });

  test('jour courant, réémis au passage de minuit (ADR-0008)', () async {
    // Horloge réelle décalée pour être à 100 ms de minuit.
    final target = DateTime(2026, 11, 14, 23, 59, 59, 900);
    final offset = target.difference(DateTime.now());
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(
          Clock(() => DateTime.now().add(offset)),
        ),
      ],
    );
    addTearDown(container.dispose);

    final days = <CivilDate>[];
    container.listen(
      todayProvider,
      (_, next) => next.whenData(days.add),
      fireImmediately: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(days, [CivilDate(2026, 11, 14), CivilDate(2026, 11, 15)]);
  });

  group('démarrage', () {
    test('la base s\'ouvre (création et migrations) et le consigne', () async {
      await openDatabase(db, log);
      final event = log.events.single;
      expect(event.name, 'database.opened');
      expect(event.data['schemaVersion'], 2);
      expect(event.data['migrated'], isFalse);
    });

    test('un échec de purge n\'empêche pas l\'ouverture', () async {
      await openDatabase(db, log);
      await db.close();
      await purgeTrash(TrashPurge(db, clock: time.clock, log: log), log);
      expect(log.events.last.name, 'trash.purge_failed');
    });
  });
}
