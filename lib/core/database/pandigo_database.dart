import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'pandigo_database.steps.dart';
import 'preset_categories.dart';

part 'pandigo_database.g.dart';

/// Base SQLite unique de Pandigo (ADR-0004), schéma version 2 (ADR-0020).
///
/// Le schéma est déclaré en SQL dans `schema.drift`. Seuls les repositories
/// écrivent ici (ARCHITECTURE.md §2) ; aucun écran n'y accède directement.
@DriftDatabase(include: {'schema.drift'})
final class PandigoDatabase extends _$PandigoDatabase {
  /// Base sur [executor] : le fichier de l'application, ou une base en mémoire
  /// dans les tests (`NativeDatabase.memory()`).
  PandigoDatabase(super.executor, {required this.now});

  /// Base de l'application, dans le dossier « Application Support » du
  /// système, exclu des sauvegardes iCloud (D-04) ; sur Android, dans les
  /// données privées, exclues par les règles d'extraction.
  factory PandigoDatabase.open({required int Function() now}) =>
      PandigoDatabase(
        driftDatabase(
          name: 'pandigo',
          native: const DriftNativeOptions(
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
        now: now,
      );

  /// Horodatage technique courant, en millisecondes UTC (injectable).
  final int Function() now;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _insertPresetCategories();
    },
    // Une étape par version, jamais de suppression de données (ADR-0014).
    // Les clés étrangères sont activées après les migrations (`beforeOpen`) :
    // la reconstruction d'une table ne les déclenche donc pas ; elles sont
    // vérifiées à la fin.
    onUpgrade: (m, from, to) async {
      await stepByStep(
        // 2 : import de fichiers (ADR-0020). SQLite ne modifie pas une
        // contrainte CHECK : la table des transactions est reconstruite,
        // lignes de la corbeille comprises, avec ses index et déclencheurs.
        from1To2: (m, schema) async {
          await m.createTable(schema.importBatches);
          await m.alterTable(
            TableMigration(
              schema.transactions,
              newColumns: [schema.transactions.importBatchId],
            ),
          );
          await m.createIndex(schema.transactionsByImportBatch);
        },
      )(m, from, to);
      final broken = await customSelect('PRAGMA foreign_key_check').get();
      if (broken.isNotEmpty) {
        throw StateError('clés étrangères rompues après la migration');
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Efface toutes les données (D-39) : transactions et corbeille, lots
  /// d'import, budgets et leur journal, soldes initiaux, suggestions de
  /// paiement, catégories et réglages, dans une seule transaction ; puis les
  /// catégories prédéfinies sont recréées, comme à la création de la base.
  /// Le schéma ne change pas.
  Future<void> eraseAllData() => transaction(() async {
    // Les tables qui en référencent d'autres d'abord (clés étrangères).
    for (final TableInfo<Table, Object?> table in [
      budgetRevisions,
      budgets,
      paymentSuggestions,
      transactions,
      importBatches,
      openingBalanceRevisions,
      settings,
      categories,
    ]) {
      await delete(table).go();
    }
    await _insertPresetCategories();
  });

  Future<void> _insertPresetCategories() async {
    final timestamp = now();
    await batch((batch) {
      for (final (index, preset) in presetCategories.indexed) {
        batch.insert(
          categories,
          CategoriesCompanion.insert(
            id: preset.id,
            presetKey: Value(preset.key),
            name: preset.name,
            nameNormalized: preset.nameNormalized,
            type: preset.type,
            iconKey: preset.iconKey,
            colorKey: preset.colorKey,
            sortOrder: index,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
      }
    });
  }
}
