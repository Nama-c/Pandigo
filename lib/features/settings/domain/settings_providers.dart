import 'package:riverpod/riverpod.dart';

import 'settings_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => throw UnimplementedError('settingsRepositoryProvider non branché'),
);

/// Apparence choisie, ou `null` tant qu'aucune ne l'est (le thème est alors
/// sombre, D-19). Réémise à chaque changement : le thème s'applique en direct.
final themePreferenceProvider = StreamProvider<ThemePreference?>(
  (ref) => ref.watch(settingsRepositoryProvider).watchThemePreference(),
);
