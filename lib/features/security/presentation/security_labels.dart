import 'package:flutter/foundation.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_icons.dart';
import '../domain/security.dart';
import '../domain/security_repository.dart';

/// Clé des libellés biométriques (Q-21, proposition) : Face ID ou Touch ID
/// sur iOS, « Empreinte digitale » sur Android (§3.16).
String bioKey(BiometricKind kind) => kind == BiometricKind.face
    ? 'face'
    : defaultTargetPlatform == TargetPlatform.iOS
    ? 'touch'
    : 'fingerprint';

/// Visage pour Face ID, empreinte sinon.
PdgUiIcon bioIcon(BiometricKind kind) =>
    kind == BiometricKind.face ? PdgUiIcon.faceId : PdgUiIcon.fingerprint;

/// « Trop d'essais. Réessayez dans 30 secondes. » : le temps restant,
/// arrondi à la seconde sous une minute, à la minute au-delà (D-43).
String lockoutMessage(AppLocalizations l10n, Duration remaining) {
  final seconds = (remaining.inMilliseconds / 1000).ceil();
  if (seconds < 60) return l10n.pinLockedSeconds(seconds < 1 ? 1 : seconds);
  return l10n.pinLockedMinutes((seconds / 60).ceil());
}

/// Valeur de sélection d'un délai pour les messages (`oneMinute`…).
String delayKey(AutoLockDelay delay) => delay.name;
