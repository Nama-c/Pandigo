import 'package:riverpod/riverpod.dart';

import 'security.dart';
import 'security_repository.dart';

/// Branché sur l'implémentation au démarrage (ADR-0019).
final securityRepositoryProvider = Provider<SecurityRepository>(
  (ref) => throw UnimplementedError('securityRepositoryProvider non branché'),
);

/// Branché sur `local_auth` au démarrage ; remplacé dans les tests.
final deviceAuthProvider = Provider<DeviceAuth>(
  (ref) => throw UnimplementedError('deviceAuthProvider non branché'),
);

/// État de la protection, en direct (E15, E19, verrouillage).
final securityStateProvider = StreamProvider<SecurityState>(
  (ref) => ref.watch(securityRepositoryProvider).watch(),
);

/// Biométrie et sécurité du téléphone, lues une fois par ouverture des
/// écrans qui en dépendent.
final deviceSecurityProvider = FutureProvider.autoDispose<DeviceSecurity>(
  (ref) => ref.watch(deviceAuthProvider).capabilities(),
);
