import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/time/period.dart';
import '../../core/widgets/pdg_widgets.dart';
import '../../features/budgets/presentation/budget_overview.dart';
import '../../features/budgets/presentation/new_budget_page.dart';
import 'app_router.dart';

/// Onglet Budgets (E12) sur [period] : ligne budget et alertes de E05.
void openBudgets(BuildContext context, PeriodKind period) {
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(budgetsTabPeriodProvider.notifier).show(period);
  context.go(AppRoutes.budgets);
}

/// « Créer un budget » de E05 : E13 sur [period], puis E12 sur la période du
/// budget créé, avec le toast **[V]** (§6, parcours F).
Future<void> createBudgetFromDashboard(
  BuildContext context,
  PeriodKind period,
) async {
  final outcome = await context.push<NewBudgetOutcome>(
    AppRoutes.newBudget(period),
  );
  if (outcome == null || !context.mounted) return;
  openBudgets(context, outcome.period);
  PdgToast.show(context, outcome.message);
}
