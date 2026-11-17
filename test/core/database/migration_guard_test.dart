import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/bootstrap.dart';
import 'package:pandigo/core/database/migration_guard.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:sqlite3/sqlite3.dart';

/// Copie de sécurité avant migration (ADR-0014).
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('pandigo_guard_');
    file = File('${dir.path}/pandigo.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Base « ancienne » : version 1, une table et une ligne, sans le schéma
  /// réel de Pandigo (la migration 1 → 2 y échoue donc).
  Future<void> writeOldDatabase() async {
    sqlite3.open(file.path)
      ..execute('CREATE TABLE marker (value TEXT)')
      ..execute("INSERT INTO marker VALUES ('original')")
      ..execute('PRAGMA user_version = 1')
      ..close();
  }

  Future<List<String>> markers() async {
    final db = sqlite3.open(file.path);
    final rows = db.select('SELECT value FROM marker');
    db.close();
    return [for (final row in rows) row['value'] as String];
  }

  test('lit la version dans l\'en-tête SQLite', () async {
    expect(MigrationGuard.readUserVersion(file), isNull);
    await writeOldDatabase();
    expect(MigrationGuard.readUserVersion(file), 1);
    File('${dir.path}/texte.txt').writeAsStringSync('pas une base');
    expect(
      MigrationGuard.readUserVersion(File('${dir.path}/texte.txt')),
      isNull,
    );
  });

  test('pas de copie pour une base absente ou à jour', () async {
    final guard = MigrationGuard(file, targetVersion: 2);
    expect(await guard.backupIfNeeded(), isFalse);
    await writeOldDatabase();
    expect(
      await MigrationGuard(file, targetVersion: 1).backupIfNeeded(),
      isFalse,
    );
  });

  test('copie, puis rétablit l\'original', () async {
    await writeOldDatabase();
    final guard = MigrationGuard(file, targetVersion: 2);
    expect(await guard.backupIfNeeded(), isTrue);
    expect(File('${file.path}.pre-v2').existsSync(), isTrue);

    sqlite3.open(file.path)
      ..execute("UPDATE marker SET value = 'abîmée'")
      ..close();
    await guard.restore();
    expect(await markers(), ['original']);
    expect(File('${file.path}.pre-v2').existsSync(), isFalse);
  });

  test(
    'migration ratée au démarrage : le fichier d\'origine est rétabli',
    () async {
      await writeOldDatabase();
      final log = MemoryDiagnosticsLog();
      final database = PandigoDatabase(NativeDatabase(file), now: () => 0);
      final guard = MigrationGuard(file, targetVersion: database.schemaVersion);
      await expectLater(
        openDatabase(database, log, guard: guard),
        throwsA(anything),
      );
      expect(log.events.last.name, 'database.open_failed');
      expect(MigrationGuard.readUserVersion(file), 1);
      expect(await markers(), ['original']);
      expect(File('${file.path}.pre-v2').existsSync(), isFalse);
    },
  );
}
