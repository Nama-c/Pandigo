import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/pandigo_database.dart';
import '../../../core/error/result.dart';
import '../domain/backup.dart';
import '../domain/file_sharing.dart';
import 'backup_codec.dart';

/// Sauvegarde : export logique des tables (DATA_MODEL.md §8), chiffré par
/// [BackupCodec] ; restauration par remplacement dans une seule
/// transaction SQL (ADR-0013).
final class DriftBackupRepository implements BackupRepository {
  DriftBackupRepository(
    this._db, {
    required this._clock,
    required this._appInfo,
    this._codec = const BackupCodec(),
  });

  final PandigoDatabase _db;
  final Clock _clock;
  final AppInfoReader _appInfo;
  final BackupCodec _codec;

  /// Tables sauvegardées, dans l'ordre d'insertion (les référencées
  /// d'abord). `payment_suggestions` reste sur l'appareil.
  static const tables = [
    'categories',
    'import_batches',
    'transactions',
    'opening_balance_revisions',
    'budgets',
    'budget_revisions',
    'settings',
  ];

  /// Réglages sauvegardés (DATA_MODEL.md §2.6) ; les autres sont liés à
  /// l'appareil (verrouillage, biométrie, détection, purge).
  static const savedSettings = [
    'onboarding_completed',
    'main_currency',
    'theme_mode',
    'budget_alerts_enabled',
  ];

  @override
  Future<({List<int> bytes, int transactions})> create(
    String passphrase,
  ) async {
    final data = <String, List<Map<String, Object?>>>{};
    await _db.transaction(() async {
      for (final table in tables) {
        final where = table == 'settings'
            ? ' WHERE "key" IN (${savedSettings.map((_) => '?').join(', ')})'
            : '';
        final rows = await _db
            .customSelect(
              'SELECT * FROM $table$where',
              variables: [
                if (table == 'settings')
                  for (final key in savedSettings) Variable<String>(key),
              ],
            )
            .get();
        data[table] = [for (final row in rows) row.data];
      }
    });
    final bytes = await _codec.seal(
      payload: {
        'schemaVersion': _db.schemaVersion,
        'tables': data,
        'counts': {for (final e in data.entries) e.key: e.value.length},
      },
      schemaVersion: _db.schemaVersion,
      appVersion: (await _appInfo.read()).version,
      createdAt: _clock.now(),
      passphrase: passphrase,
    );
    return (
      bytes: bytes,
      transactions: data['transactions']!
          .where((r) => r['deleted_at'] == null)
          .length,
    );
  }

  @override
  Result<DateTime, BackupFailure> inspect(List<int> bytes) {
    switch (_codec.readHeader(bytes)) {
      case Ok(:final value):
        if (value.header.schemaVersion > _db.schemaVersion) {
          return const Err(BackupTooNew());
        }
        return Ok(value.header.createdAt);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<OpenedBackup, BackupFailure>> open(
    List<int> bytes,
    String passphrase,
  ) async {
    final inspected = inspect(bytes);
    if (inspected case Err(:final failure)) return Err(failure);
    final opened = await _codec.open(bytes, passphrase);
    final ({BackupHeader header, Map<String, Object?> payload}) content;
    switch (opened) {
      case Ok(:final value):
        content = value;
      case Err(:final failure):
        return Err(failure);
    }
    final rows = _readTables(content.payload);
    if (rows == null) return const Err(BackupInvalidContent());
    final backup = _OpenedBackup(rows, content.header.createdAt);
    // Validation complète par le schéma (types, références, unicité,
    // déclencheurs) : un remplacement à blanc, annulé (ADR-0013, §13.3).
    try {
      await _db.transaction(() async {
        await _replace(rows);
        throw const _DryRun();
      });
    } on _DryRun {
      return Ok(backup);
    } on Object {
      return const Err(BackupInvalidContent());
    }
  }

  @override
  Future<Result<void, BackupFailure>> restore(OpenedBackup backup) async {
    if (backup is! _OpenedBackup) return const Err(BackupInvalidContent());
    try {
      await _db.transaction(() => _replace(backup.rows));
      return const Ok(null);
    } on Object {
      return const Err(BackupInvalidContent());
    }
  }

  @override
  Future<bool> hasData() async {
    final row = await _db.customSelect('''
      SELECT
        (SELECT count(*) FROM transactions) +
        (SELECT count(*) FROM budgets) +
        (SELECT count(*) FROM opening_balance_revisions) +
        (SELECT count(*) FROM categories WHERE preset_key IS NULL) AS n
      ''').getSingle();
    return row.read<int>('n') > 0;
  }

  /// Tables de la charge utile, mises à niveau vers le schéma courant et
  /// vérifiées (nombre de lignes, colonnes connues) ; `null` si incohérent.
  Map<String, List<Map<String, Object?>>>? _readTables(
    Map<String, Object?> payload,
  ) {
    try {
      final version = payload['schemaVersion']! as int;
      final source = payload['tables']! as Map<String, Object?>;
      final counts = payload['counts']! as Map<String, Object?>;
      final result = <String, List<Map<String, Object?>>>{};
      for (final table in tables) {
        final list = (source[table] as List<Object?>?) ?? const [];
        // Version 1 : ni lots d'import ni colonne `import_batch_id`.
        if (version < 2 && table == 'import_batches' && list.isNotEmpty) {
          return null;
        }
        if ((counts[table] as int? ?? 0) != list.length) return null;
        result[table] = [
          for (final row in list) Map<String, Object?>.from(row! as Map),
        ];
      }
      result['settings'] = [
        for (final row in result['settings']!)
          if (savedSettings.contains(row['key'])) row,
      ];
      return result;
    } on Object {
      return null;
    }
  }

  /// Vide les données sauvegardées (et les suggestions, liées à des
  /// transactions qui disparaissent), puis insère [rows]. Les réglages liés
  /// à l'appareil restent.
  Future<void> _replace(Map<String, List<Map<String, Object?>>> rows) async {
    await _db.customStatement('DELETE FROM payment_suggestions');
    for (final table in tables.reversed) {
      if (table == 'settings') {
        await _db.customStatement(
          'DELETE FROM settings WHERE "key" IN '
          '(${savedSettings.map((_) => '?').join(', ')})',
          savedSettings,
        );
      } else {
        await _db.customStatement('DELETE FROM $table');
      }
    }
    for (final table in tables) {
      final columns = await _columns(table);
      for (final row in rows[table]!) {
        if (row.keys.any((k) => !columns.contains(k))) {
          throw const FormatException('colonne inconnue');
        }
        final keys = row.keys.toList();
        await _db.customStatement(
          'INSERT INTO $table (${keys.map((k) => '"$k"').join(', ')}) '
          'VALUES (${keys.map((_) => '?').join(', ')})',
          [for (final k in keys) row[k]],
        );
      }
    }
    // Une sauvegarde vient d'une application configurée : on arrive sur
    // l'accueil, même depuis la première ouverture (D-48).
    await _db.customStatement(
      'INSERT INTO settings ("key", value, updated_at) VALUES (?, ?, ?) '
      'ON CONFLICT ("key") DO UPDATE SET value = excluded.value',
      ['onboarding_completed', 'true', _clock.now().millisecondsSinceEpoch],
    );
  }

  Future<Set<String>> _columns(String table) async {
    final rows = await _db.customSelect('PRAGMA table_info($table)').get();
    return {for (final row in rows) row.read<String>('name')};
  }
}

final class _OpenedBackup implements OpenedBackup {
  _OpenedBackup(this.rows, DateTime createdAt)
    : summary = BackupSummary(
        createdAt: createdAt,
        transactions: rows['transactions']!
            .where((r) => r['deleted_at'] == null)
            .length,
        customCategories: rows['categories']!
            .where((r) => r['preset_key'] == null)
            .length,
        budgets: rows['budgets']!.where((r) => r['deleted_at'] == null).length,
      );

  final Map<String, List<Map<String, Object?>>> rows;

  @override
  final BackupSummary summary;
}

final class _DryRun implements Exception {
  const _DryRun();
}
