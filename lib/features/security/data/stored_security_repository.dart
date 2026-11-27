import 'dart:async';

import 'package:clock/clock.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../domain/security.dart';
import '../domain/security_repository.dart';
import 'pin_hasher.dart';
import 'secret_store.dart';

/// Code et compteur d'essais dans le stockage sécurisé, délai de verrouillage
/// et biométrie dans la table `settings` (DATA_MODEL.md §2.6, ADR-0012).
final class StoredSecurityRepository implements SecurityRepository {
  StoredSecurityRepository(
    this._secrets,
    this._db, {
    required this._clock,
    this._hasher = const PinHasher(),
  });

  final SecretStore _secrets;
  final PandigoDatabase _db;
  final Clock _clock;
  final PinHasher _hasher;

  static const _hashKey = 'pin_hash';
  static const _saltKey = 'pin_salt';
  static const _iterationsKey = 'pin_iterations';
  static const _lengthKey = 'pin_length';
  static const _attemptsKey = 'pin_attempts';
  static const _secretKeys = [
    _hashKey,
    _saltKey,
    _iterationsKey,
    _lengthKey,
    _attemptsKey,
  ];

  final _changes = StreamController<void>.broadcast();

  static const autoLockKey = 'auto_lock_delay';
  static const biometricKey = 'biometric_enabled';

  @override
  Future<SecurityState> read() async {
    final length = PinLength.fromDigits(
      int.tryParse(await _secrets.read(_lengthKey) ?? '') ?? 0,
    );
    if (length == null || await _secrets.read(_hashKey) == null) {
      return SecurityState.disabled;
    }
    final delay = await _setting(autoLockKey);
    return SecurityState(
      pinLength: length,
      biometricEnabled: await _setting(biometricKey) == 'true',
      autoLock: AutoLockDelay.values.firstWhere(
        (d) => d.name == delay,
        orElse: () => AutoLockDelay.initial,
      ),
    );
  }

  @override
  Stream<SecurityState> watch() async* {
    yield await read();
    yield* _changes.stream.asyncMap((_) => read());
  }

  void _changed() => _changes.add(null);

  @override
  Future<void> setPin(String pin) async {
    final length = PinLength.fromDigits(pin.length);
    if (length == null || !RegExp(r'^\d+$').hasMatch(pin)) {
      throw ArgumentError('code de 4 ou 6 chiffres attendu');
    }
    final creating = !(await read()).pinEnabled;
    final salt = _hasher.newSalt();
    final hash = await _hasher.hash(pin, salt);
    await _secrets.write(_saltKey, PinHasher.encode(salt));
    await _secrets.write(_hashKey, PinHasher.encode(hash));
    await _secrets.write(_iterationsKey, '${_hasher.iterations}');
    await _secrets.write(_lengthKey, '${length.digits}');
    await _secrets.delete(_attemptsKey);
    if (creating) {
      await _set(autoLockKey, AutoLockDelay.initial.name);
      await _set(biometricKey, 'false');
    }
    _changed();
  }

  @override
  Future<PinCheck> verify(String pin) async {
    final now = _clock.now();
    final attempts = await readAttempts();
    final until = attempts.lockedUntil;
    if (until != null && attempts.isLocked(now)) return PinLockedOut(until);

    final hash = await _secrets.read(_hashKey);
    final salt = await _secrets.read(_saltKey);
    if (hash == null || salt == null) return const PinRejected(0);
    final iterations = int.tryParse(await _secrets.read(_iterationsKey) ?? '');
    final candidate = await _hasher.hash(
      pin,
      PinHasher.decode(salt),
      iterations: iterations,
    );
    if (PinHasher.same(candidate, PinHasher.decode(hash))) {
      await _secrets.delete(_attemptsKey);
      return const PinAccepted();
    }
    final next = attempts.fail(now);
    await _writeAttempts(next);
    final lockedUntil = next.lockedUntil;
    return lockedUntil != null
        ? PinLockedOut(lockedUntil)
        : PinRejected(next.attemptsLeft);
  }

  @override
  Future<PinAttempts> readAttempts() async {
    final raw = await _secrets.read(_attemptsKey);
    if (raw == null) return PinAttempts.initial;
    final parts = raw.split(',');
    if (parts.length != 3) return PinAttempts.initial;
    final until = int.tryParse(parts[2]);
    return PinAttempts(
      failures: int.tryParse(parts[0]) ?? 0,
      lockouts: int.tryParse(parts[1]) ?? 0,
      lockedUntil: until == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(until, isUtc: true),
    );
  }

  Future<void> _writeAttempts(PinAttempts attempts) => _secrets.write(
    _attemptsKey,
    '${attempts.failures},${attempts.lockouts},'
    '${attempts.lockedUntil?.toUtc().millisecondsSinceEpoch ?? ''}',
  );

  @override
  Future<void> disablePin() async {
    for (final key in _secretKeys) {
      await _secrets.delete(key);
    }
    await _set(biometricKey, 'false');
    _changed();
  }

  @override
  Future<void> setBiometricEnabled({required bool enabled}) async {
    await _set(biometricKey, '$enabled');
    _changed();
  }

  @override
  Future<void> setAutoLock(AutoLockDelay delay) async {
    await _set(autoLockKey, delay.name);
    _changed();
  }

  @override
  Future<void> eraseSecrets() async {
    for (final key in _secretKeys) {
      await _secrets.delete(key);
    }
    _changed();
  }

  Future<String?> _setting(String key) async => (await (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _set(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: key,
          value: value,
          updatedAt: nowMillis(_clock),
        ),
      );
}
