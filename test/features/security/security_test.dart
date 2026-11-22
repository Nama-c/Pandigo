import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/features/security/data/pin_hasher.dart';
import 'package:pandigo/features/security/data/secret_store.dart';
import 'package:pandigo/features/security/data/stored_security_repository.dart';
import 'package:pandigo/features/security/domain/security.dart';
import 'package:pandigo/features/security/domain/security_providers.dart';
import 'package:pandigo/features/security/presentation/lock_controller.dart';

import '../../core/database/test_database.dart';

/// Stockage de secrets en mémoire, pour les tests.
class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  group('essais et blocages (D-43)', () {
    final t0 = DateTime.utc(2026, 11, 22, 10);

    test('5 essais, puis 30 s, 1, 5 et 15 min, plafonné', () {
      var attempts = PinAttempts.initial;
      final lockouts = <Duration>[];
      var now = t0;
      for (var series = 0; series < 6; series++) {
        for (var i = 0; i < pinAttemptsPerSeries; i++) {
          expect(attempts.isLocked(now), isFalse);
          if (i < pinAttemptsPerSeries - 1) {
            attempts = attempts.fail(now);
            expect(attempts.attemptsLeft, pinAttemptsPerSeries - i - 1);
          } else {
            attempts = attempts.fail(now);
          }
        }
        expect(attempts.isLocked(now), isTrue);
        lockouts.add(attempts.remaining(now));
        now = attempts.lockedUntil!;
        expect(attempts.isLocked(now), isFalse);
        expect(attempts.attemptsLeft, pinAttemptsPerSeries);
      }
      expect(lockouts, [
        const Duration(seconds: 30),
        const Duration(minutes: 1),
        const Duration(minutes: 5),
        const Duration(minutes: 15),
        const Duration(minutes: 15),
        const Duration(minutes: 15),
      ]);
    });
  });

  test('délais de verrouillage automatique', () {
    const away = Duration(seconds: 59);
    expect(AutoLockDelay.immediate.locksAfter(Duration.zero), isTrue);
    expect(AutoLockDelay.oneMinute.locksAfter(away), isFalse);
    expect(
      AutoLockDelay.oneMinute.locksAfter(const Duration(minutes: 1)),
      isTrue,
    );
    expect(AutoLockDelay.never.locksAfter(const Duration(days: 3)), isFalse);
    expect(AutoLockDelay.initial, AutoLockDelay.oneMinute);
  });

  test('hash PBKDF2 de 150 000 itérations : stable et salé', () async {
    const hasher = PinHasher();
    final salt = List<int>.filled(16, 7);
    final a = await hasher.hash('1234', salt);
    expect(a, hasLength(32));
    expect(PinHasher.same(a, await hasher.hash('1234', salt)), isTrue);
    expect(PinHasher.same(a, await hasher.hash('1235', salt)), isFalse);
    expect(hasher.newSalt(), hasLength(16));
  });

  group('StoredSecurityRepository', () {
    late PandigoDatabase db;
    late MemorySecretStore secrets;
    late TestClock time;
    late StoredSecurityRepository repo;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      secrets = MemorySecretStore();
      repo = StoredSecurityRepository(
        secrets,
        db,
        clock: time.clock,
        hasher: const PinHasher(iterations: 1000),
      );
    });
    tearDown(() => db.close());

    test('sans code, puis création : 1 minute, biométrie éteinte', () async {
      expect(await repo.read(), SecurityState.disabled);
      await repo.setPin('2580');
      final state = await repo.read();
      expect(state.pinLength, PinLength.four);
      expect(state.autoLock, AutoLockDelay.oneMinute);
      expect(state.biometricEnabled, isFalse);
      // Le code n'est jamais stocké en clair.
      expect(secrets.values.values, isNot(contains('2580')));
    });

    test('vérification, blocage persistant, remise à zéro', () async {
      await repo.setPin('135790');
      expect((await repo.read()).pinLength, PinLength.six);
      for (var left = 4; left >= 1; left--) {
        expect(
          await repo.verify('000000'),
          isA<PinRejected>().having((r) => r.attemptsLeft, 'restants', left),
        );
      }
      final locked = await repo.verify('000000');
      expect(locked, isA<PinLockedOut>());
      // Pendant le blocage, même le bon code n'est pas vérifié.
      expect(await repo.verify('135790'), isA<PinLockedOut>());
      // Le compteur survit (un nouveau dépôt relit le stockage).
      final again = StoredSecurityRepository(
        secrets,
        db,
        clock: time.clock,
        hasher: const PinHasher(iterations: 1000),
      );
      expect((await again.readAttempts()).lockouts, 1);
      time.advance(const Duration(seconds: 30));
      expect(await again.verify('135790'), isA<PinAccepted>());
      expect(await again.readAttempts(), PinAttempts.initial);
    });

    test('modification, désactivation, réglages, effacement', () async {
      await repo.setPin('2580');
      await repo.setBiometricEnabled(enabled: true);
      await repo.setAutoLock(AutoLockDelay.fifteenMinutes);
      await repo.setPin('147258');
      var state = await repo.read();
      expect(state.pinLength, PinLength.six);
      // Une modification garde les réglages.
      expect(state.biometricEnabled, isTrue);
      expect(state.autoLock, AutoLockDelay.fifteenMinutes);
      expect(await repo.verify('147258'), isA<PinAccepted>());

      await repo.disablePin();
      state = await repo.read();
      expect(state.pinEnabled, isFalse);
      expect(state.biometricEnabled, isFalse);
      expect(secrets.values, isEmpty);

      await repo.setPin('2580');
      await repo.eraseSecrets();
      expect((await repo.read()).pinEnabled, isFalse);
    });

    test('flux de l\'état', () async {
      final states = <bool>[];
      final sub = repo.watch().listen((s) => states.add(s.pinEnabled));
      await pumpEventQueue();
      await repo.setPin('2580');
      await pumpEventQueue();
      await repo.disablePin();
      await pumpEventQueue();
      await sub.cancel();
      expect(states, [false, true, false]);
    });
  });

  group('verrouillage (§3.17)', () {
    late PandigoDatabase db;
    late TestClock time;
    late ProviderContainer container;
    late StoredSecurityRepository repo;

    setUp(() async {
      time = TestClock();
      db = memoryDatabase(time);
      repo = StoredSecurityRepository(
        MemorySecretStore(),
        db,
        clock: time.clock,
        hasher: const PinHasher(iterations: 1000),
      );
      container = ProviderContainer(
        overrides: [securityRepositoryProvider.overrideWithValue(repo)],
      );
      container.listen(lockControllerProvider, (_, _) {});
      await container.read(securityStateProvider.future);
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    LockController lock() => container.read(lockControllerProvider.notifier);
    bool locked() => container.read(lockControllerProvider).locked;
    Future<void> settle() async {
      await pumpEventQueue();
      await container.read(securityStateProvider.future);
    }

    test('sans code : jamais verrouillé', () {
      lock().lock();
      lock().appLeft(time.current);
      lock().appReturned(time.current.add(const Duration(hours: 1)));
      expect(locked(), isFalse);
    });

    test('après 1 minute d\'absence, pas avant', () async {
      await repo.setPin('2580');
      await settle();
      final t = time.current;
      lock().appLeft(t);
      lock().appReturned(t.add(const Duration(seconds: 59)));
      expect(locked(), isFalse);
      lock().appLeft(t);
      lock().appReturned(t.add(const Duration(minutes: 1)));
      expect(locked(), isTrue);
      expect(container.read(lockControllerProvider).reason, LockReason.auto);
      expect(
        container.read(lockControllerProvider).delay,
        AutoLockDelay.oneMinute,
      );
    });

    test('immédiatement : verrouillé dès la sortie', () async {
      await repo.setPin('2580');
      await repo.setAutoLock(AutoLockDelay.immediate);
      await settle();
      lock().appLeft(time.current);
      expect(locked(), isTrue);
    });

    test('jamais : seulement au démarrage et à la demande', () async {
      await repo.setPin('2580');
      await repo.setAutoLock(AutoLockDelay.never);
      await settle();
      lock().appLeft(time.current);
      lock().appReturned(time.current.add(const Duration(days: 1)));
      expect(locked(), isFalse);
      lock().lock();
      expect(locked(), isTrue);
      expect(container.read(lockControllerProvider).reason, LockReason.manual);
      lock().unlock();
      expect(locked(), isFalse);
    });

    test('un écran du système ouvert par Pandigo ne verrouille pas', () async {
      await repo.setPin('2580');
      await repo.setAutoLock(AutoLockDelay.immediate);
      await settle();
      await lock().external(() async {
        lock().appLeft(time.current);
        lock().appReturned(time.current.add(const Duration(minutes: 5)));
      });
      expect(locked(), isFalse);
    });
  });
}
