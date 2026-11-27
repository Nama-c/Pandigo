import 'package:riverpod/riverpod.dart';

import '../error/diagnostics_providers.dart';
import '../time/time_providers.dart';
import 'data_reset.dart';
import 'pandigo_database.dart';
import 'trash_purge.dart';

/// Base ouverte au démarrage, après ses migrations (ADR-0014, ADR-0019).
///
/// Réservée aux implémentations des repositories : aucun écran ne la lit.
final databaseProvider = Provider<PandigoDatabase>(
  (ref) => throw UnimplementedError('databaseProvider non branché'),
);

/// Purge de la corbeille, au démarrage et au retour au premier plan.
final trashPurgeProvider = Provider<TrashPurge>(
  (ref) => TrashPurge(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    log: ref.watch(diagnosticsLogProvider),
  ),
);

/// « Effacer toutes les données » des paramètres (D-39).
final dataResetProvider = Provider<DataReset>(
  (ref) =>
      DataReset(ref.watch(databaseProvider), ref.watch(diagnosticsLogProvider)),
);
