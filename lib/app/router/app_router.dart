import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/pandigo_theme.dart';
import '../../core/time/period.dart';
import '../../core/widgets/pdg_widgets.dart';

import '../../features/app_update/domain/app_update_providers.dart';
import '../../features/app_update/presentation/update_card.dart';
import '../../features/app_update/presentation/update_offer_sheet.dart';
import '../../features/budgets/domain/budget.dart';
import '../../features/budgets/presentation/budget_overview.dart';
import '../../features/budgets/presentation/budgets_page.dart';
import '../../features/budgets/presentation/new_budget_page.dart';
import '../../features/categories/domain/category.dart';
import '../../features/categories/presentation/categories_page.dart';
import '../../features/categories/presentation/category_edit_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/data_portability/presentation/backup_page.dart';
import '../../features/data_portability/presentation/restore_page.dart';
import '../../features/import/presentation/import_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/onboarding/presentation/intro_page.dart';
import '../../features/onboarding/presentation/setup_page.dart';
import '../../features/onboarding/presentation/splash_page.dart';
import '../../features/payment_detection/domain/payment_detection_providers.dart';
import '../../features/payment_detection/presentation/payment_detection_page.dart';
import '../../features/payment_detection/presentation/suggestion_cards.dart';
import '../../features/security/domain/security_providers.dart';
import '../../features/security/presentation/biometric_enroll_page.dart';
import '../../features/security/presentation/lock_controller.dart';
import '../../features/security/presentation/pin_flow_page.dart';
import '../../features/security/presentation/security_page.dart';
import '../../features/settings/domain/settings_providers.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/statistics/presentation/statistics_page.dart';
import '../../features/transactions/domain/transaction_prefill.dart';
import '../../features/transactions/presentation/dashboard_cards.dart';
import '../../features/transactions/presentation/planned_page.dart';
import '../../features/transactions/presentation/transaction_detail_page.dart';
import '../../features/transactions/presentation/transaction_form_page.dart';
import '../../features/transactions/presentation/transactions_page.dart';
import '../../features/transactions/presentation/trash_page.dart';
import '../../features/voice/domain/voice_providers.dart';
import '../../features/voice/presentation/voice_page.dart';
import '../shell/app_shell.dart';
import 'backup_flows.dart';
import 'budget_flows.dart';
import 'category_flows.dart';
import 'export_flows.dart';
import 'payment_detection_flows.dart';
import 'security_flows.dart';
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

  /// Saisie vocale (E10).
  static const voiceEntry = '/transaction/voice';

  /// Nouveau budget (E13), sur une période (`?period=weekly|monthly`).
  static String newBudget(PeriodKind period) => Uri(
    path: '/budget/new',
    queryParameters: {'period': period.name},
  ).toString();

  /// Modification de la limite d'un budget (E13, D-62) ; le budget passe
  /// en `extra`.
  static const editBudget = '/budget/edit';

  /// Corbeille (D-27).
  static const trash = '/trash';

  /// Opérations à venir (D-65).
  static const planned = '/planned';

  /// Import de transactions depuis un fichier (ADR-0020).
  static const import = '/import';

  /// Paramètres (E15) et gestion des catégories (E16).
  static const settings = '/settings';
  static const categories = '/settings/categories';

  /// Sauvegarde chiffrée (ADR-0013) ; `?safety=1` avant une restauration
  /// (D-49).
  static String backup({bool safety = false}) => Uri(
    path: '/backup',
    queryParameters: {if (safety) 'safety': '1'},
  ).toString();

  /// Restauration d'une sauvegarde (ADR-0013, D-48).
  static const restore = '/restore';

  /// Confidentialité et sécurité (E19).
  static const security = '/settings/security';

  /// Détection des paiements (E24, Android uniquement).
  static const paymentDetection = '/settings/payment-detection';

  /// Notifications (D-67).
  static const notifications = '/settings/notifications';

  /// Code d'accès (E20), selon `?mode=setup|change|disable`.
  static String pin(PinFlowMode mode) => Uri(
    path: '/security/pin',
    queryParameters: {'mode': mode.name},
  ).toString();

  /// Activation de la biométrie (E21) ; `?setup=1` juste après la création
  /// du code.
  static String biometric({required bool afterSetup}) => Uri(
    path: '/security/biometric',
    queryParameters: {if (afterSetup) 'setup': '1'},
  ).toString();

  /// Créer ou modifier une catégorie (E17).
  static const newCategory = '/category/new';
  static String editCategory(String id) => '/category/$id/edit';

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
        builder: (context, state) => _screen(const _SplashGate()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => _screen(
          IntroPage(
            onFinished: () => context.push(AppRoutes.setup),
            onRestore: () => openRestore(context),
          ),
        ),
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
        pageBuilder: (context, state) {
          final prefill = state.extra as TransactionPrefill?;
          return PdgSheetPage<Object>(
            key: state.pageKey,
            child: Consumer(
              builder: (context, ref, _) => TransactionFormPage(
                prefill: prefill,
                onCreateCategory: (type, name) =>
                    createCategoryFromEntry(context, type, name),
                // Micro d'une nouvelle saisie : seulement si la dictée est
                // possible (D-52).
                onDictate:
                    prefill == null &&
                        (ref.watch(voiceAvailableProvider).value ?? false)
                    ? () => Navigator.of(
                        context,
                      ).pop<Object>(const DictateRequested())
                    : null,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.voiceEntry,
        pageBuilder: (context, state) => PdgSheetPage<VoiceResult>(
          key: state.pageKey,
          child: const VoicePage(pickCategory: pickCategoryFor),
        ),
      ),
      GoRoute(
        path: '/transaction/:id/edit',
        pageBuilder: (context, state) => PdgSheetPage<PdgToastMessage>(
          key: state.pageKey,
          child: TransactionFormPage(
            editId: state.pathParameters['id'],
            onCreateCategory: (type, name) =>
                createCategoryFromEntry(context, type, name),
          ),
        ),
      ),
      GoRoute(
        path: '/budget/new',
        pageBuilder: (context, state) => PdgSheetPage<NewBudgetOutcome>(
          key: state.pageKey,
          child: NewBudgetPage(
            period:
                PeriodKind.values
                    .asNameMap()[state.uri.queryParameters['period']] ??
                PeriodKind.monthly,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.editBudget,
        pageBuilder: (context, state) {
          final budget = state.extra! as Budget;
          return PdgSheetPage<NewBudgetOutcome>(
            key: state.pageKey,
            child: NewBudgetPage(period: budget.period, editing: budget),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.planned,
        builder: (context, state) =>
            _screen(PlannedPage(onOpen: (id) => openTransaction(context, id))),
      ),
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) => _screen(const TrashPage()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => _screen(
          SettingsPage(
            onOpenCategories: () => context.push(AppRoutes.categories),
            onOpenTrash: () => context.push(AppRoutes.trash),
            onOpenImport: () => context.push(AppRoutes.import),
            onExportHistory: () => exportHistory(context),
            onExportDiagnostics: () => exportDiagnostics(context),
            onOpenSecurity: () => context.push(AppRoutes.security),
            onOpenPaymentDetection: () => openPaymentDetection(context),
            onOpenNotifications: () => context.push(AppRoutes.notifications),
            onBackup: () => openBackup(context),
            onRestore: () => openRestore(context),
            // Tout est effacé : l'application repart comme au premier
            // lancement, sur la présentation (D-39).
            onDataErased: () {
              ProviderScope.containerOf(
                context,
                listen: false,
              ).invalidate(budgetsTabPeriodProvider);
              context.go(AppRoutes.onboarding);
            },
          ),
        ),
      ),
      GoRoute(
        path: '/backup',
        pageBuilder: (context, state) => PdgSheetPage<PdgToastMessage>(
          key: state.pageKey,
          child: BackupPage(safety: state.uri.queryParameters['safety'] == '1'),
        ),
      ),
      GoRoute(
        path: AppRoutes.restore,
        pageBuilder: (context, state) => PdgSheetPage<PdgToastMessage>(
          key: state.pageKey,
          child: RestorePage(
            onSafetyBackup: () =>
                context.push<PdgToastMessage>(AppRoutes.backup(safety: true)),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.security,
        builder: (context, state) => _screen(
          SecurityPage(
            openPin: (mode) => openPinFlow(context, mode),
            openBiometric: ({required afterSetup}) =>
                openBiometricEnroll(context, afterSetup: afterSetup),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => _screen(
          Consumer(
            builder: (context, ref, _) => NotificationsPage(
              // L'autorisation du système ne verrouille pas Pandigo au retour.
              systemScreen: (body) =>
                  ref.read(lockControllerProvider.notifier).external(body),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.paymentDetection,
        pageBuilder: (context, state) => PdgSheetPage<PdgToastMessage>(
          key: state.pageKey,
          child: Consumer(
            builder: (context, ref, _) => PaymentDetectionPage(
              // Le réglage du système ne verrouille pas Pandigo au retour.
              systemScreen: (body) =>
                  ref.read(lockControllerProvider.notifier).external(body),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/security/pin',
        pageBuilder: (context, state) => PdgSheetPage<PinFlowResult>(
          key: state.pageKey,
          child: PinFlowPage(
            mode: PinFlowMode.values.firstWhere(
              (m) => m.name == state.uri.queryParameters['mode'],
              orElse: () => PinFlowMode.setup,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/security/biometric',
        pageBuilder: (context, state) => PdgSheetPage<bool>(
          key: state.pageKey,
          child: BiometricEnrollPage(
            afterSetup: state.uri.queryParameters['setup'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.import,
        pageBuilder: (context, state) => PdgSheetPage<void>(
          key: state.pageKey,
          child: ImportPage(
            onPickCategory: pickCategoryFor,
            // L'onglet Historique remplace la pile : import et paramètres
            // se ferment.
            onShowHistory: () => context.go(AppRoutes.transactions),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (context, state) => _screen(
          CategoriesPage(
            openEditor: ({required type, editId}) =>
                openCategoryEditor(context, type: type, editId: editId),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.newCategory,
        pageBuilder: (context, state) {
          final query = state.uri.queryParameters;
          return PdgSheetPage<CategoryEditOutcome>(
            key: state.pageKey,
            child: CategoryEditPage(
              type: FlowType.fromStorage(query['type'] ?? 'expense'),
              fromEntry: query['entry'] == '1',
              initialName: query['name'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: '/category/:id/edit',
        pageBuilder: (context, state) => PdgSheetPage<CategoryEditOutcome>(
          key: state.pageKey,
          child: CategoryEditPage(
            type: FlowType.expense,
            editId: state.pathParameters['id'],
          ),
        ),
      ),
      // Après « new » : sinon « new » serait lu comme un identifiant.
      GoRoute(
        path: '/transaction/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return _screen(
            TransactionDetailPage(
              id: id,
              onEdit: () =>
                  context.push<PdgToastMessage>(AppRoutes.editTransaction(id)),
            ),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            _screen(AppShell(navigationShell: shell)),
        branches: [
          _branch(
            AppRoutes.home,
            (context) => DashboardPage(
              onOpenSettings: () => context.push(AppRoutes.settings),
              budgetLine: (period) => BudgetSummaryLine(
                period: period,
                onOpen: () => openBudgets(context, period),
                onCreate: () => createBudgetFromDashboard(context, period),
              ),
              budgetAlerts: (period) => BudgetAlertsCard(
                period: period,
                onOpen: () => openBudgets(context, period),
              ),
              spendingSplit: (period) => SpendingSplitCard(
                period: period,
                onAnalyse: () => context.go(AppRoutes.stats),
              ),
              recentTransactions: RecentTransactionsCard(
                onOpen: (id) => openTransaction(context, id),
                onSeeAll: () => context.go(AppRoutes.transactions),
                onAdd: () => addTransaction(context),
              ),
              updateNotice: const UpdateNoticeCard(),
              suggestions: PaymentSuggestionCards(
                onAccept: (suggestion) =>
                    acceptPaymentSuggestion(context, suggestion),
              ),
            ),
          ),
          _branch(
            AppRoutes.transactions,
            (context) => TransactionsPage(
              onOpen: (id) => openTransaction(context, id),
              onAdd: () => addTransaction(context),
              onOpenTrash: () => context.push(AppRoutes.trash),
              onOpenPlanned: () => context.push(AppRoutes.planned),
              onImport: () => context.push(AppRoutes.import),
              onExport: () => exportHistory(context),
            ),
          ),
          _branch(
            AppRoutes.budgets,
            (context) => BudgetsPage(
              onCreate: (period) =>
                  context.push<NewBudgetOutcome>(AppRoutes.newBudget(period)),
              onEdit: (budget) => context.push<NewBudgetOutcome>(
                AppRoutes.editBudget,
                extra: budget,
              ),
            ),
          ),
          _branch(AppRoutes.stats, (_) => const StatisticsPage()),
        ],
      ),
    ],
  );
}

/// Fond derrière la barre d'état sur chaque écran (bord à bord) : le
/// contenu qui défile ne passe pas sous l'heure. Les feuilles plein écran
/// ([PdgSheetPage]) le posent elles-mêmes.
Widget _screen(Widget child) => PdgStatusBarScrim(child: child);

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
  final container = ProviderScope.containerOf(context, listen: false);
  final detection = container.read(paymentDetectionSupportedProvider);
  final updates = container.read(updateCheckSupportedProvider);
  context.go(AppRoutes.home);
  if (overlay == null) return;
  Timer(welcomeToastDelay, () async {
    // Android : la détection des paiements est proposée à la première
    // ouverture (D-61), « Plus tard » possible ; son toast remplace alors
    // celui de bienvenue.
    final root = rootNavigator.currentContext;
    final PdgToastMessage? answer = detection && root != null && root.mounted
        ? await GoRouter.of(
            root,
          ).push<PdgToastMessage>(AppRoutes.paymentDetection)
        : null;
    // Puis la vérification des mises à jour (Android, D-70), désactivée tant
    // que l'utilisateur ne l'accepte pas.
    final after = rootNavigator.currentContext;
    if (updates && after != null && after.mounted) {
      if (await showUpdateOfferSheet(after) == true) {
        await container
            .read(appUpdateRepositoryProvider)
            .setEnabled(enabled: true);
        container.read(appUpdateCheckProvider).runIfDue(force: true).ignore();
      }
    }
    if (!overlay.mounted) return;
    PdgToast.showOn(
      overlay,
      answer?.text ?? message,
      tone: answer?.tone ?? PdgToastTone.ok,
    );
  });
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
      final security = ref.read(securityRepositoryProvider);
      if (!completed) {
        // Base neuve : un code laissé par une installation précédente (le
        // trousseau iOS survit à la désinstallation) est effacé (ADR-0012).
        await security.eraseSecrets();
      } else if ((await security.read()).pinEnabled) {
        // Démarrage à froid avec un code : verrouillé avant l'accueil (§3.17).
        ref.read(lockControllerProvider.notifier).lock(pinEnabled: true);
      }
      if (!context.mounted) return;
      context.go(completed ? AppRoutes.home : AppRoutes.onboarding);
    },
  );
}
