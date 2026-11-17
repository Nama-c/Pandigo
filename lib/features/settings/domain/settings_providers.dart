import 'package:riverpod/riverpod.dart';

import 'settings_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => throw UnimplementedError('settingsRepositoryProvider non branché'),
);
