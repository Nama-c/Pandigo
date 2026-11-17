import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'preset_categories.dart';

part 'pandigo_database.g.dart';

/// Base SQLite unique de Pandigo (ADR-0004), schéma version 1.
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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _insertPresetCategories();
    },
    onUpgrade: (m, from, to) async {
      // Aucune migration avant la version 2 (ADR-0014).
      throw StateError('migration $from → $to inconnue');
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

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
