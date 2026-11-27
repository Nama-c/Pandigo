import 'package:clock/clock.dart';

import '../error/diagnostics_log.dart';
import '../time/civil_date.dart';
import 'pandigo_database.dart';
import 'predicates.dart';

/// Purge de la corbeille (ADR-0006, D-02, D-16).
///
/// Supprime définitivement les transactions et les budgets supprimés depuis
/// 30 jours ou plus, dans une seule transaction SQL. Elle ne lit que les lignes
/// marquées : une transaction active n'est jamais touchée. Au plus une fois par
/// jour civil, au démarrage (après les migrations) et au retour au premier
/// plan ; la date de la dernière purge est le réglage `last_purge_on`.
final class TrashPurge {
  TrashPurge(this._db, {required this._clock, required this._log});

  /// Clé du réglage qui garde le jour de la dernière purge (DATA_MODEL.md §2.6).
  static const lastPurgeKey = 'last_purge_on';

  final PandigoDatabase _db;
  final Clock _clock;
  final DiagnosticsLog _log;

  /// Purge si elle n'a pas encore eu lieu aujourd'hui ; renvoie le nombre de
  /// lignes supprimées, ou `null` si elle avait déjà eu lieu.
  Future<int?> runIfDue() => _logged(() async {
    final today = _clock.today().toIso();
    final last = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(lastPurgeKey))).getSingleOrNull();
    if (last != null && last.value.compareTo(today) >= 0) return null;
    return _purge();
  });

  /// Purge sans condition de date ; renvoie le nombre de lignes supprimées.
  Future<int> run() => _logged(_purge);

  Future<int> _purge() async {
    final now = _clock.now().toUtc().millisecondsSinceEpoch;
    final started = _clock.now();
    final (transactions, budgets) = await _db.transaction(() async {
      final transactions = await (_db.delete(
        _db.transactions,
      )..where((t) => t.isPurgeable(now))).go();
      final budgets = await (_db.delete(
        _db.budgets,
      )..where((b) => b.isPurgeable(now))).go();
      await _db
          .into(_db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: lastPurgeKey,
              value: _clock.today().toIso(),
              updatedAt: now,
            ),
          );
      return (transactions, budgets);
    });
    _log.record(
      DiagnosticEvent(
        'trash.purged',
        data: {
          'transactions': transactions,
          'budgets': budgets,
          'elapsed': _clock.now().difference(started),
        },
      ),
    );
    return transactions + budgets;
  }

  /// Tout échec, lecture du réglage comprise, est journalisé puis propagé.
  Future<T> _logged<T>(Future<T> Function() body) async {
    try {
      return await body();
    } catch (error, stackTrace) {
      _log.record(
        DiagnosticEvent(
          'trash.purge_failed',
          level: DiagnosticSeverity.error,
          error: error,
          stackTrace: stackTrace,
        ),
      );
      rethrow;
    }
  }
}
