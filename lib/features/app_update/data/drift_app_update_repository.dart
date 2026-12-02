import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../domain/app_update.dart';

/// Réglage et résultat de la vérification dans `settings` : réglages de
/// l'appareil, hors sauvegarde (D-70).
final class DriftAppUpdateRepository implements AppUpdateRepository {
  DriftAppUpdateRepository(this._db, {required this._clock});

  final PandigoDatabase _db;
  final Clock _clock;

  static const enabledKey = 'update_check_enabled';
  static const lastCheckKey = 'update_last_check';
  static const latestKey = 'update_latest_version';
  static const dismissedKey = 'update_dismissed_version';
  static const _keys = [enabledKey, lastCheckKey, latestKey, dismissedKey];

  SimpleSelectStatement<Settings, SettingRow> get _query =>
      _db.select(_db.settings)..where((s) => s.key.isIn(_keys));

  UpdateCheckState _toState(List<SettingRow> rows) {
    final values = {for (final row in rows) row.key: row.value};
    final last = int.tryParse(values[lastCheckKey] ?? '');
    return UpdateCheckState(
      enabled: values[enabledKey] == 'true',
      lastCheck: last == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(last, isUtc: true).toLocal(),
      latest: AppVersion.tryParse(values[latestKey] ?? ''),
      dismissed: AppVersion.tryParse(values[dismissedKey] ?? ''),
    );
  }

  @override
  Stream<UpdateCheckState> watch() => _query.watch().map(_toState);

  @override
  Future<UpdateCheckState> read() async => _toState(await _query.get());

  @override
  Future<void> setEnabled({required bool enabled}) =>
      _set({enabledKey: '$enabled'});

  @override
  Future<void> recordCheck(DateTime at, AppVersion latest) => _set({
    lastCheckKey: '${at.toUtc().millisecondsSinceEpoch}',
    latestKey: '$latest',
  });

  @override
  Future<void> dismiss(AppVersion version) => _set({dismissedKey: '$version'});

  Future<void> _set(Map<String, String> values) => _db.transaction(() async {
    for (final MapEntry(:key, :value) in values.entries) {
      await _db
          .into(_db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: key,
              value: value,
              updatedAt: nowMillis(_clock),
            ),
          );
    }
  });
}
