import 'package:riverpod/riverpod.dart';

import '../../../core/time/period.dart';
import '../../../core/time/time_providers.dart';
import 'budget.dart';
import 'budget_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => throw UnimplementedError('budgetRepositoryProvider non branché'),
);

/// Budgets d'un type de période et leur consommation sur la période qui
/// contient aujourd'hui ; relu au passage de minuit.
final budgetUsageProvider = StreamProvider.autoDispose
    .family<List<BudgetUsage>, PeriodKind>((ref, kind) {
      final today = ref.watch(todayProvider).value;
      if (today == null) return const Stream.empty();
      return ref.watch(budgetRepositoryProvider).watchUsage(kind, today: today);
    });
