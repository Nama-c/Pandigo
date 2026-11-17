import 'package:riverpod/riverpod.dart';

import '../../budgets/domain/budget_providers.dart';
import '../../categories/domain/category_providers.dart';
import '../../settings/domain/settings_providers.dart';
import 'complete_setup.dart';

/// Cas d'usage de fin de configuration, sur les repositories branchés.
final completeSetupProvider = Provider<CompleteSetup>(
  (ref) => CompleteSetup(
    settings: ref.watch(settingsRepositoryProvider),
    categories: ref.watch(categoryRepositoryProvider),
    budgets: ref.watch(budgetRepositoryProvider),
  ),
);
