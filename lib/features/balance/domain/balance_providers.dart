import 'package:riverpod/riverpod.dart';

import 'balance_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final balanceRepositoryProvider = Provider<BalanceRepository>(
  (ref) => throw UnimplementedError('balanceRepositoryProvider non branché'),
);
