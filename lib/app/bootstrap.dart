import 'dart:io';
import 'dart:ui';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/database/migration_guard.dart';
import '../core/database/pandigo_database.dart';
import '../core/database/trash_purge.dart';
import '../core/error/diagnostics_log.dart';
import '../core/error/file_diagnostics_log.dart';
import 'app.dart';
import 'dependencies.dart';
import 'lifecycle.dart';

/// Démarrage de Pandigo (ARCHITECTURE.md §3 et §15, ADR-0014, ADR-0015).
///
/// Ordre : journal local et capture des erreurs, ouverture de la base et
/// migrations, purge de la corbeille, puis interface.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait uniquement, sur les deux plateformes (D-66) ; le manifeste
  // Android et l'Info.plist iOS le déclarent aussi, dès le lancement.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  const clock = Clock();
  final support = await getApplicationSupportDirectory();
  final log = RotatingFileDiagnosticsLog(
    directory: Directory('${support.path}/diagnostics'),
    clock: clock,
  );
  _captureErrors(log);
  log.record(DiagnosticEvent('app.start'));

  final database = PandigoDatabase.open(
    now: () => clock.now().toUtc().millisecondsSinceEpoch,
  );
  final guard = MigrationGuard(
    File('${support.path}/pandigo.sqlite'),
    targetVersion: database.schemaVersion,
  );
  await openDatabase(database, log, guard: guard);
  await purgeTrash(TrashPurge(database, clock: clock, log: log), log);

  runApp(
    ProviderScope(
      overrides: pandigoOverrides(database: database, log: log),
      child: const AppLifecycleHooks(child: PandigoApp()),
    ),
  );
}

/// Ouvre la base : la première requête exécute la création ou les migrations,
/// avant toute purge (ADR-0006). Un échec est journalisé puis propagé.
///
/// Avec [guard], le fichier est copié avant une migration ; en cas d'échec,
/// la copie est rétablie (ADR-0014).
@visibleForTesting
Future<void> openDatabase(
  PandigoDatabase database,
  DiagnosticsLog log, {
  MigrationGuard? guard,
}) async {
  final backedUp = await guard?.backupIfNeeded() ?? false;
  try {
    await database.customSelect('SELECT 1').get();
    if (backedUp) await guard!.discard();
    log.record(
      DiagnosticEvent(
        'database.opened',
        data: {'schemaVersion': database.schemaVersion, 'migrated': backedUp},
      ),
    );
  } catch (error, stackTrace) {
    if (backedUp) {
      await database.close();
      await guard!.restore();
    }
    log.record(
      DiagnosticEvent(
        'database.open_failed',
        level: DiagnosticSeverity.error,
        error: error,
        stackTrace: stackTrace,
      ),
    );
    rethrow;
  }
}

/// Purge la corbeille si elle n'a pas eu lieu aujourd'hui. Un échec, déjà
/// journalisé par la purge, n'empêche pas l'application de s'ouvrir.
@visibleForTesting
Future<void> purgeTrash(TrashPurge purge, DiagnosticsLog log) async {
  try {
    await purge.runIfDue();
  } on Object {
    // Journalisé par TrashPurge ; la prochaine ouverture réessaiera.
  }
}

/// Erreurs inattendues : écrites dans le journal local, jamais envoyées
/// (ADR-0015).
void _captureErrors(DiagnosticsLog log) {
  final presentError = FlutterError.onError;
  FlutterError.onError = (details) {
    log.record(
      DiagnosticEvent(
        'flutter.error',
        level: DiagnosticSeverity.error,
        error: details.exception,
        stackTrace: details.stack,
      ),
    );
    presentError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    log.record(
      DiagnosticEvent(
        'platform.error',
        level: DiagnosticSeverity.error,
        error: error,
        stackTrace: stackTrace,
      ),
    );
    return true;
  };
}
