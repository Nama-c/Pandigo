import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Petit stockage de secrets clé / valeur.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Trousseau iOS et Keystore Android (`flutter_secure_storage`), liés à
/// l'appareil et jamais synchronisés (ADR-0012).
final class SystemSecretStore implements SecretStore {
  const SystemSecretStore();

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      synchronizable: false,
    ),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
