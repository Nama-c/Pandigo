import 'security.dart';

/// Code d'accès et réglages de verrouillage (ADR-0012).
///
/// Le hash du code (PBKDF2-HMAC-SHA256, 150 000 itérations, sel de 16
/// octets), sa longueur et le compteur d'essais sont dans le stockage
/// sécurisé du système ; la biométrie et le délai de verrouillage sont des
/// réglages liés à l'appareil (DATA_MODEL.md §2.6). Le code verrouille
/// l'interface seulement : il ne chiffre pas les données.
abstract interface class SecurityRepository {
  /// État courant de la protection.
  Future<SecurityState> read();

  /// L'état, puis chacun de ses changements.
  Stream<SecurityState> watch();

  /// Crée ou remplace le code ; remet le compteur d'essais à zéro. À la
  /// création, le verrouillage automatique vaut [AutoLockDelay.initial]
  /// (D-44).
  Future<void> setPin(String pin);

  /// Vérifie [pin] et tient le compteur d'essais (D-43). Pendant un
  /// blocage, rien n'est vérifié ni compté.
  Future<PinCheck> verify(String pin);

  /// Compteur d'essais en cours (blocage éventuel compris).
  Future<PinAttempts> readAttempts();

  /// Retire le code ; la biométrie est désactivée avec lui (§3.15).
  Future<void> disablePin();

  Future<void> setBiometricEnabled({required bool enabled});

  Future<void> setAutoLock(AutoLockDelay delay);

  /// Efface tous les secrets : réinitialisation des données (D-39, D-46)
  /// et premier lancement sur une base neuve (ADR-0012 : le trousseau iOS
  /// survit à la désinstallation).
  Future<void> eraseSecrets();
}

/// Capteur biométrique enrôlé sur l'appareil.
enum BiometricKind { face, fingerprint }

/// Moyens d'authentification de l'appareil.
typedef DeviceSecurity = ({
  /// Biométrie enrôlée, ou `null`.
  BiometricKind? biometric,

  /// Une sécurité est configurée (biométrie ou code du téléphone) : la
  /// récupération du code est possible (Q-04, D-46).
  bool deviceSecure,
});

/// Biométrie et code de l'appareil (`local_auth`, ADR-0012).
abstract interface class DeviceAuth {
  Future<DeviceSecurity> capabilities();

  /// Biométrie seule : déverrouillage (E04) et activation (E21). `false`
  /// si l'utilisateur annule ou si elle échoue.
  Future<bool> authenticateBiometric(String reason);

  /// Biométrie ou code du téléphone : seulement pour un code oublié
  /// (ADR-0012, D-46).
  Future<DeviceAuthResult> authenticateDevice(String reason);
}

/// Issue d'une authentification de l'appareil.
enum DeviceAuthResult {
  success,

  /// Annulée ou refusée : l'utilisateur peut réessayer.
  failed,

  /// Aucune sécurité configurée sur le téléphone : seule issue, effacer les
  /// données (D-46).
  unavailable,
}
