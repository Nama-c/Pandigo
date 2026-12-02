import 'package:riverpod/riverpod.dart';

import '../../../core/time/time_providers.dart';
import 'app_update.dart';

/// Branché sur l'implémentation au démarrage (ADR-0019).
final appUpdateRepositoryProvider = Provider<AppUpdateRepository>(
  (ref) => throw UnimplementedError('appUpdateRepositoryProvider non branché'),
);

/// Branché sur la lecture des publications ; remplacé dans les tests.
final releaseSourceProvider = Provider<ReleaseSource>(
  (ref) => throw UnimplementedError('releaseSourceProvider non branché'),
);

/// Version installée.
final currentAppVersionProvider = FutureProvider<AppVersion?>(
  (ref) => throw UnimplementedError('currentAppVersionProvider non branché'),
);

/// L'option existe sur cet appareil : Android, où l'application se
/// télécharge aussi depuis le site (D-70).
final updateCheckSupportedProvider = Provider<bool>((ref) => false);

final updateCheckStateProvider = StreamProvider<UpdateCheckState>(
  (ref) => ref.watch(appUpdateRepositoryProvider).watch(),
);

/// Version à signaler sur le tableau de bord, ou `null`.
final availableUpdateProvider = Provider<AppVersion?>((ref) {
  if (!ref.watch(updateCheckSupportedProvider)) return null;
  final state = ref.watch(updateCheckStateProvider).value;
  final current = ref.watch(currentAppVersionProvider).value;
  if (state == null) return null;
  return updateToShow(state, current);
});

final appUpdateCheckProvider = Provider<AppUpdateCheck>(AppUpdateCheck.new);

/// Lit la dernière version publiée, au plus une fois par jour, si l'option
/// est activée. Appelée au lancement, au retour dans l'application et à
/// l'activation de l'option ([force]).
final class AppUpdateCheck {
  AppUpdateCheck(this._ref);

  final Ref _ref;
  bool _running = false;

  Future<void> runIfDue({bool force = false}) async {
    if (_running || !_ref.read(updateCheckSupportedProvider)) return;
    _running = true;
    try {
      final repository = _ref.read(appUpdateRepositoryProvider);
      final state = await repository.read();
      final now = _ref.read(clockProvider).now();
      if (!state.enabled) return;
      if (!force && !isUpdateCheckDue(lastCheck: state.lastCheck, now: now)) {
        return;
      }
      final latest = await _ref.read(releaseSourceProvider).latestVersion();
      // Sans réponse, on réessaiera au prochain retour dans l'application.
      if (latest == null) return;
      await repository.recordCheck(now, latest);
    } finally {
      _running = false;
    }
  }
}
