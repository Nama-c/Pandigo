import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/budgets/presentation/budgets_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/statistics/presentation/statistics_page.dart';
import '../../features/transactions/presentation/transactions_page.dart';
import '../shell/app_shell.dart';

/// Chemins de l'application (ADR-0003, d'après le handoff §6).
abstract final class AppRoutes {
  static const home = '/home';
  static const transactions = '/transactions';
  static const budgets = '/budgets';
  static const stats = '/stats';
}

/// Routeur de Pandigo : une coquille à quatre branches, chaque onglet gardant
/// sa pile (ARCHITECTURE.md §6). Les pages poussées et les feuilles plein
/// écran s'ajouteront au-dessus de la coquille, avec les transitions du thème,
/// identiques sur iOS et Android.
GoRouter buildRouter({String initialLocation = AppRoutes.home}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(navigationShell: shell),
      branches: [
        _branch(AppRoutes.home, const DashboardPage()),
        _branch(AppRoutes.transactions, const TransactionsPage()),
        _branch(AppRoutes.budgets, const BudgetsPage()),
        _branch(AppRoutes.stats, const StatisticsPage()),
      ],
    ),
  ],
);

/// Un onglet : on passe de l'un à l'autre sans animation, comme le prototype.
StatefulShellBranch _branch(String path, Widget page) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      pageBuilder: (context, state) => NoTransitionPage(child: page),
    ),
  ],
);
