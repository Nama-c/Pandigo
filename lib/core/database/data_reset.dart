import '../error/diagnostics_log.dart';
import 'pandigo_database.dart';

/// Réinitialisation complète de Pandigo (D-39) : la base revient à son état
/// de première ouverture (catégories prédéfinies seules) et le journal de
/// diagnostic est vidé. Irréversible : l'écran demande de taper « EFFACER »
/// avant de l'appeler.
///
/// [also] efface ce qui vit hors de la base, déclaré par les
/// fonctionnalités (les secrets du code d'accès, D-46).
final class DataReset {
  DataReset(this._db, this._log, {this._also = const []});

  final PandigoDatabase _db;
  final DiagnosticsLog _log;
  final List<Future<void> Function()> _also;

  Future<void> eraseAll() async {
    await _db.eraseAllData();
    for (final erase in _also) {
      await erase();
    }
    await _log.clear();
  }
}
