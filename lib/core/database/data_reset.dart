import '../error/diagnostics_log.dart';
import 'pandigo_database.dart';

/// Réinitialisation complète de Pandigo (D-39) : la base revient à son état
/// de première ouverture (catégories prédéfinies seules) et le journal de
/// diagnostic est vidé. Irréversible : l'écran demande de taper « EFFACER »
/// avant de l'appeler.
final class DataReset {
  DataReset(this._db, this._log);

  final PandigoDatabase _db;
  final DiagnosticsLog _log;

  Future<void> eraseAll() async {
    await _db.eraseAllData();
    await _log.clear();
  }
}
