import 'package:riverpod/riverpod.dart';

import 'transaction_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) =>
      throw UnimplementedError('transactionRepositoryProvider non branché'),
);
