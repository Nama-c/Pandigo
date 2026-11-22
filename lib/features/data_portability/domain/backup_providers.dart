import 'package:riverpod/riverpod.dart';

import 'backup.dart';

/// Branché sur l'implémentation au démarrage (ADR-0019).
final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => throw UnimplementedError('backupRepositoryProvider non branché'),
);
