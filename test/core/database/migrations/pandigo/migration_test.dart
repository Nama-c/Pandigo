// dart format width=80
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

/// Migrations du schéma (ADR-0014) : depuis chaque version, le schéma obtenu
/// est celui de la version cible ; les données, corbeille comprise, sont
/// conservées.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  PandigoDatabase open(QueryExecutor executor) =>
      PandigoDatabase(executor, now: () => 0);

  group('schéma', () {
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('depuis $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('vers $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = open(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('1 → 2 : transactions, corbeille et réglages conservés', () async {
    const food = v1.CategoriesData(
      id: 'cat-food',
      presetKey: 'food',
      name: 'Alimentation',
      nameNormalized: 'alimentation',
      type: 'expense',
      iconKey: 'food',
      colorKey: 'orange',
      isFavorite: 1,
      sortOrder: 0,
      archivedAt: null,
      createdAt: 1,
      updatedAt: 1,
    );
    const active = v1.TransactionsData(
      id: 'tx-1',
      type: 'expense',
      amountMinor: 3500,
      currencyCode: 'XOF',
      categoryId: 'cat-food',
      description: 'Marché',
      occurredOn: '2026-11-14',
      occurredTime: '08:20',
      source: 'manual',
      createdAt: 10,
      updatedAt: 10,
      deletedAt: null,
    );
    const trashed = v1.TransactionsData(
      id: 'tx-2',
      type: 'expense',
      amountMinor: 1200,
      currencyCode: 'EUR',
      categoryId: 'cat-food',
      description: null,
      occurredOn: '2026-11-13',
      occurredTime: '19:00',
      source: 'voice',
      createdAt: 20,
      updatedAt: 30,
      deletedAt: 30,
    );
    const setting = v1.SettingsData(
      key: 'main_currency',
      value: 'XOF',
      updatedAt: 5,
    );

    v2.TransactionsData migrated(v1.TransactionsData old) =>
        v2.TransactionsData(
          id: old.id,
          type: old.type,
          amountMinor: old.amountMinor,
          currencyCode: old.currencyCode,
          categoryId: old.categoryId,
          description: old.description,
          occurredOn: old.occurredOn,
          occurredTime: old.occurredTime,
          source: old.source,
          createdAt: old.createdAt,
          updatedAt: old.updatedAt,
          deletedAt: old.deletedAt,
          importBatchId: null,
        );

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: open,
      createItems: (batch, oldDb) {
        batch.insert(oldDb.categories, food);
        batch.insertAll(oldDb.transactions, [active, trashed]);
        batch.insert(oldDb.settings, setting);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.transactions).get(), [
          migrated(active),
          migrated(trashed),
        ]);
        expect(await newDb.select(newDb.importBatches).get(), isEmpty);
        expect(
          (await newDb.select(newDb.categories).get()).single.id,
          'cat-food',
        );
        expect((await newDb.select(newDb.settings).get()).single.value, 'XOF');
      },
    );
  });

  test('2 : la source « import » est acceptée, une autre refusée', () async {
    final schema = await verifier.schemaAt(1);
    final db = open(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);
    await db.customStatement(
      "INSERT INTO categories VALUES ('c', 'food', 'Alimentation', "
      "'alimentation', 'expense', 'food', 'orange', 0, 0, NULL, 0, 0)",
    );
    await db.customStatement(
      "INSERT INTO import_batches VALUES ('b', 'releve.csv', 'csv', 0)",
    );
    await db.customStatement(
      "INSERT INTO transactions VALUES ('t', 'expense', 100, 'XOF', 'c', "
      "NULL, '2026-11-14', '12:00', 'import', 0, 0, NULL, 'b')",
    );
    expect(
      () => db.customStatement(
        "INSERT INTO transactions VALUES ('u', 'expense', 100, 'XOF', 'c', "
        "NULL, '2026-11-14', '12:00', 'scan', 0, 0, NULL, NULL)",
      ),
      throwsA(anything),
    );
    // Le déclencheur du type reste en place après la reconstruction.
    expect(
      () => db.customStatement(
        "INSERT INTO transactions VALUES ('v', 'income', 100, 'XOF', 'c', "
        "NULL, '2026-11-14', '12:00', 'manual', 0, 0, NULL, NULL)",
      ),
      throwsA(anything),
    );
    await db.close();
  });
}
