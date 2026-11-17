import 'package:riverpod/misc.dart';

import '../core/database/database_providers.dart';
import '../core/database/pandigo_database.dart';
import '../core/error/diagnostics_log.dart';
import '../core/error/diagnostics_providers.dart';
import '../core/time/time_providers.dart';
import '../features/balance/data/drift_balance_repository.dart';
import '../features/balance/domain/balance_providers.dart';
import '../features/budgets/data/drift_budget_repository.dart';
import '../features/budgets/domain/budget_providers.dart';
import '../features/categories/data/drift_category_repository.dart';
import '../features/categories/domain/category_providers.dart';
import '../features/settings/data/drift_settings_repository.dart';
import '../features/settings/domain/settings_providers.dart';
import '../features/transactions/data/drift_transaction_repository.dart';
import '../features/transactions/domain/transaction_providers.dart';

/// Branchements des fournisseurs déclarés dans le domaine sur leurs
/// implémentations (ADR-0019). Une fonctionnalité nouvelle ajoute ici le sien.
List<Override> pandigoOverrides({
  required PandigoDatabase database,
  required DiagnosticsLog log,
}) => [
  databaseProvider.overrideWithValue(database),
  diagnosticsLogProvider.overrideWithValue(log),
  categoryRepositoryProvider.overrideWith(
    (ref) => DriftCategoryRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  transactionRepositoryProvider.overrideWith(
    (ref) => DriftTransactionRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  budgetRepositoryProvider.overrideWith(
    (ref) => DriftBudgetRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  balanceRepositoryProvider.overrideWith(
    (ref) => DriftBalanceRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
  settingsRepositoryProvider.overrideWith(
    (ref) => DriftSettingsRepository(
      ref.watch(databaseProvider),
      clock: ref.watch(clockProvider),
    ),
  ),
];
