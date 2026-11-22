import 'package:meta/meta.dart';

/// Longueur du code d'accès : 4 ou 6 chiffres **[V]** (§3.15).
enum PinLength {
  four(4),
  six(6);

  const PinLength(this.digits);

  final int digits;

  static PinLength? fromDigits(int digits) {
    for (final length in values) {
      if (length.digits == digits) return length;
    }
    return null;
  }
}

/// Délai de verrouillage automatique **[V]** (§3.17, E22).
enum AutoLockDelay {
  immediate(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5)),
  fifteenMinutes(Duration(minutes: 15)),

  /// Code demandé seulement au démarrage.
  never(null);

  const AutoLockDelay(this.duration);

  /// Absence au-delà de laquelle Pandigo se verrouille ; `null` : jamais.
  final Duration? duration;

  /// Valeur à l'activation d'un code : « Après 1 minute » (D-44).
  static const initial = oneMinute;

  /// Pandigo se verrouille-t-il après une absence de [away] ?
  bool locksAfter(Duration away) {
    final d = duration;
    return d != null && away >= d;
  }
}

/// Essais par série avant un blocage (§3.15).
const pinAttemptsPerSeries = 5;

/// Blocages successifs après chaque série de 5 échecs (D-43) : 30 s, puis
/// 1, 5 et 15 min, ce dernier pour toutes les séries suivantes.
const pinLockouts = [
  Duration(seconds: 30),
  Duration(minutes: 1),
  Duration(minutes: 5),
  Duration(minutes: 15),
];

/// Compteur d'essais du code (D-43), conservé dans le stockage sécurisé
/// pour survivre au redémarrage (ADR-0012).
@immutable
final class PinAttempts {
  const PinAttempts({this.failures = 0, this.lockouts = 0, this.lockedUntil});

  /// Aucun échec : l'état après un code correct.
  static const initial = PinAttempts();

  /// Échecs de la série en cours (0 à 4).
  final int failures;

  /// Blocages déjà subis depuis le dernier code correct.
  final int lockouts;

  /// Fin du blocage en cours, ou `null`.
  final DateTime? lockedUntil;

  bool isLocked(DateTime now) {
    final until = lockedUntil;
    return until != null && now.isBefore(until);
  }

  /// Temps de blocage restant à [now] (zéro sans blocage).
  Duration remaining(DateTime now) {
    final until = lockedUntil;
    if (until == null || !now.isBefore(until)) return Duration.zero;
    return until.difference(now);
  }

  /// Essais restants dans la série.
  int get attemptsLeft => pinAttemptsPerSeries - failures;

  /// Un code incorrect à [now] : au 5ᵉ de la série, blocage de la durée
  /// suivante de [pinLockouts] et nouvelle série.
  PinAttempts fail(DateTime now) {
    final next = failures + 1;
    if (next < pinAttemptsPerSeries) {
      return PinAttempts(failures: next, lockouts: lockouts);
    }
    final duration = pinLockouts[lockouts.clamp(0, pinLockouts.length - 1)];
    return PinAttempts(lockouts: lockouts + 1, lockedUntil: now.add(duration));
  }

  @override
  bool operator ==(Object other) =>
      other is PinAttempts &&
      other.failures == failures &&
      other.lockouts == lockouts &&
      other.lockedUntil == lockedUntil;

  @override
  int get hashCode => Object.hash(failures, lockouts, lockedUntil);

  @override
  String toString() =>
      'PinAttempts($failures échec(s), $lockouts blocage(s), $lockedUntil)';
}

/// Résultat de la vérification d'un code.
sealed class PinCheck {
  const PinCheck();
}

/// Code correct : le compteur repart à zéro.
final class PinAccepted extends PinCheck {
  const PinAccepted();
}

/// Code incorrect : « Code incorrect · N essais restants ».
final class PinRejected extends PinCheck {
  const PinRejected(this.attemptsLeft);
  final int attemptsLeft;
}

/// Trop d'essais : pavé inactif jusqu'à [until] (D-43). Aussi renvoyé si
/// un code est saisi pendant un blocage, sans le compter.
final class PinLockedOut extends PinCheck {
  const PinLockedOut(this.until);
  final DateTime until;
}

/// État de la protection, pour E19 et le verrouillage.
@immutable
final class SecurityState {
  const SecurityState({
    required this.pinLength,
    required this.biometricEnabled,
    required this.autoLock,
  });

  /// Aucun code : Pandigo s'ouvre librement.
  static const disabled = SecurityState(
    pinLength: null,
    biometricEnabled: false,
    autoLock: AutoLockDelay.initial,
  );

  /// Longueur du code, ou `null` sans code.
  final PinLength? pinLength;

  /// Biométrie activée : n'a de sens qu'avec un code (§3.16).
  final bool biometricEnabled;
  final AutoLockDelay autoLock;

  bool get pinEnabled => pinLength != null;

  @override
  bool operator ==(Object other) =>
      other is SecurityState &&
      other.pinLength == pinLength &&
      other.biometricEnabled == biometricEnabled &&
      other.autoLock == autoLock;

  @override
  int get hashCode => Object.hash(pinLength, biometricEnabled, autoLock);
}
