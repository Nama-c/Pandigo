import 'package:riverpod/riverpod.dart';

import 'budget_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => throw UnimplementedError('budgetRepositoryProvider non branché'),
);
