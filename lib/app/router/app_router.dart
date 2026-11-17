import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/pdg_widgets.dart';

import '../../features/budgets/presentation/budgets_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/onboarding/presentation/intro_page.dart';
import '../../features/onboarding/presentation/setup_page.dart';
import '../../features/onboarding/presentation/splash_page.dart';
import '../../features/settings/domain/settings_providers.dart';
import '../../features/statistics/presentation/statistics_page.dart';
import '../../features/transactions/presentation/transaction_detail_page.dart';
import '../../features/transactions/presentation/transaction_form_page.dart';
import '../../features/transactions/presentation/transactions_page.dart';
import '../../features/transactions/presentation/trash_page.dart';
import '../shell/app_shell.dart';
import 'sheet_page.dart';
import 'transaction_flows.dart';

/// Chemins de l'application (ADR-0003, d'après le handoff §6).
abstract final class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const setup = '/setup';
  static const home = '/home';
  static const transactions = '/transactions';
  static const budgets = '/budgets';
  static const stats = '/stats';

  /// Formulaire de transaction (E09), en création.
  static const newTransaction = '/transaction/new';

  /// Corbeille (D-27).
  static const trash = '/trash';

  /// Détail d'une transaction (E07).
  static String transaction(String id) => '/transaction/$id';

  /// Formulaire de transaction (E09), en modification.
  static String editTransaction(String id) => '/transaction/$id/edit';
}

/// Routeur de Pandigo : une coquille à quatre branches, chaque onglet gardant
/// sa pile (ARCHITECTURE.md §6). Les pages poussées et les feuilles plein
/// écran s'ajouteront au-dessus de la coquille, avec les transitions du thème,
/// identiques sur iOS et Android.
GoRouter buildRouter({String initialLocation = AppRoutes.splash}) {
  final rootNavigator = GlobalKey<NavigatorState>(debugLabel: 'racine');
  return GoRouter(
    navigatorKey: rootNavigator,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const _SplashGate(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) =>
            IntroPage(onFinished: () => context.push(AppRoutes.setup)),
      ),
      GoRoute(
        path: AppRoutes.setup,
        pageBuilder: (context, state) => PdgSheetPage<void>(
          key: state.pageKey,
          child: SetupPage(
            // Retour à l'étape 1 : la présentation, à sa page 3.
            onBack: () => context.pop(),
            onFinished: (message) =>
                _enterHome(context, rootNavigator, message),
          ),
        ),
      ),
      // Le formulaire se ferme avec le message du toast, affiché par l'écran
      // d'origine.
      GoRoute(
        path: AppRoutes.newTransaction,
        pageBuilder: (context, state) => PdgSheetPage<String>(
          key: state.pageKey,
          child: const TransactionFormPage(),
        ),
      ),
      GoRoute(
        path: '/transaction/:id/edit',
        pageBuilder: (context, state) => PdgSheetPage<String>(
          key: state.pageKey,
          child: TransactionFormPage(editId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) => const TrashPage(),
      ),
      // Après « new » : sinon « new » serait lu comme un identifiant.
      GoRoute(
        path: '/transaction/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return TransactionDetailPage(
            id: id,
            onEdit: () => context.push<String>(AppRoutes.editTransaction(id)),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          _branch(AppRoutes.home, (_) => const DashboardPage()),
          _branch(
            AppRoutes.transactions,
            (context) => TransactionsPage(
              onOpen: (id) => openTransaction(context, id),
              onAdd: () => addTransaction(context),
              onOpenTrash: () => context.push(AppRoutes.trash),
            ),
          ),
          _branch(AppRoutes.budgets, (_) => const BudgetsPage()),
          _branch(AppRoutes.stats, (_) => const StatisticsPage()),
        ],
      ),
    ],
  );
}

/// Un onglet : on passe de l'un à l'autre sans animation, comme le prototype.
StatefulShellBranch _branch(String path, WidgetBuilder page) =>
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: path,
          pageBuilder: (context, state) =>
              NoTransitionPage(child: Builder(builder: page)),
        ),
      ],
    );

/// Délai du toast de bienvenue après l'arrivée sur l'accueil (prototype :
/// 800 ms, après le squelette de 750 ms).
const welcomeToastDelay = Duration(milliseconds: 800);

/// Fin de la première utilisation : l'accueil remplace la pile, puis le toast
/// de bienvenue s'affiche sur la surcouche racine, qui survit à la navigation.
void _enterHome(
  BuildContext context,
  GlobalKey<NavigatorState> rootNavigator,
  String message,
) {
  final overlay = rootNavigator.currentState?.overlay;
  context.go(AppRoutes.home);
  if (overlay == null) return;
  Timer(welcomeToastDelay, () => PdgToast.showOn(overlay, message));
}

/// Splash (E01), puis : première utilisation → présentation ; sinon accueil.
/// Le déverrouillage (E04) s'insérera ici à l'étape 11.
class _SplashGate extends ConsumerWidget {
  const _SplashGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) => SplashPage(
    onDone: () async {
      final completed = await ref
          .read(settingsRepositoryProvider)
          .watchOnboardingCompleted()
          .first;
      if (!context.mounted) return;
      context.go(completed ? AppRoutes.home : AppRoutes.onboarding);
    },
  );
}
