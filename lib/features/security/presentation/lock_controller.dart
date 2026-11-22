import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/platform/system_screen_guard.dart';

import '../domain/security.dart';
import '../domain/security_providers.dart';

/// Pourquoi Pandigo est verrouillé : le sous-titre de E04.
enum LockReason {
  /// Démarrage à froid ou « Verrouiller maintenant » : « Déverrouillez pour
  /// continuer ».
  manual,

  /// Verrouillage automatique : « Verrouillé automatiquement · {délai} ».
  auto,
}

@immutable
final class LockState {
  const LockState._(this.locked, this.reason, this.delay);

  static const unlocked = LockState._(false, LockReason.manual, null);

  final bool locked;
  final LockReason reason;

  /// Délai qui a verrouillé Pandigo ([LockReason.auto]).
  final AutoLockDelay? delay;
}

/// Verrouillage de l'interface (ADR-0003, option X) : une surcouche au-dessus
/// du routeur, qui garde la pile et les saisies en cours. Démarrage à froid,
/// « Verrouiller maintenant » et verrouillage automatique selon le délai
/// (§3.17) ; seulement avec un code activé.
final lockControllerProvider = NotifierProvider<LockController, LockState>(
  LockController.new,
);

class LockController extends Notifier<LockState> {
  DateTime? _leftAt;

  SystemScreenGuard get _guard => ref.read(systemScreenGuardProvider);

  @override
  LockState build() {
    // Garde l'état de la protection à jour : un fournisseur que personne
    // n'écoute est mis en pause.
    ref.listen(securityStateProvider, (_, _) {});
    return LockState.unlocked;
  }

  SecurityState? get _security => ref.read(securityStateProvider).value;

  /// Verrouille si un code est activé ; [pinEnabled] le dit quand l'état
  /// n'est pas encore chargé (démarrage à froid).
  void lock({
    LockReason reason = LockReason.manual,
    AutoLockDelay? delay,
    bool? pinEnabled,
  }) {
    if ((pinEnabled ?? _security?.pinEnabled) != true) return;
    state = LockState._(true, reason, delay);
  }

  void unlock() {
    _leftAt = null;
    state = LockState.unlocked;
  }

  /// Écran du système ouvert par Pandigo (feuille de partage, code du
  /// téléphone) : quitter l'application pour lui ne la verrouille pas.
  Future<T> external<T>(Future<T> Function() body) => _guard.run(body);

  /// L'application passe en arrière-plan à [now].
  void appLeft(DateTime now) {
    if (_guard.active || state.locked) return;
    _leftAt = now;
    final security = _security;
    if (security != null &&
        security.pinEnabled &&
        security.autoLock == AutoLockDelay.immediate) {
      // Verrouillée tout de suite : le contenu est déjà masqué au retour.
      lock(reason: LockReason.auto, delay: AutoLockDelay.immediate);
    }
  }

  /// L'application revient au premier plan à [now].
  void appReturned(DateTime now) {
    final left = _leftAt;
    _leftAt = null;
    if (_guard.active || state.locked || left == null) return;
    final security = _security;
    if (security == null || !security.pinEnabled) return;
    if (security.autoLock.locksAfter(now.difference(left))) {
      lock(reason: LockReason.auto, delay: security.autoLock);
    }
  }
}
