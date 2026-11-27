import 'package:riverpod/riverpod.dart';

import 'diagnostics_log.dart';

/// Journal de diagnostic local, branché au démarrage (ADR-0015, ADR-0019).
final diagnosticsLogProvider = Provider<DiagnosticsLog>(
  (ref) => throw UnimplementedError('diagnosticsLogProvider non branché'),
);
