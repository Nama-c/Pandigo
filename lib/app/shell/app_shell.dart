import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/pandigo_theme.dart';
import '../../core/widgets/pdg_widgets.dart';
import '../../features/transactions/presentation/entry_sheet.dart';
import '../router/app_router.dart';

/// Coquille des quatre onglets (E05, E06, E12, E14) avec la barre d'onglets
/// flottante (C01), toujours au-dessus de l'onglet affiché.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ColoredBox(
      color: context.pdg.bg,
      child: Stack(
        children: [
          Positioned.fill(child: navigationShell),
          PdgTabBar(
            semanticLabel: l10n.navigationMain,
            addLabel: l10n.navigationAddTransaction,
            currentIndex: navigationShell.currentIndex,
            onSelected: (index) => navigationShell.goBranch(
              index,
              // Toucher l'onglet actif ramène à sa racine.
              initialLocation: index == navigationShell.currentIndex,
            ),
            onAdd: () => _addTransaction(context),
            tabs: [
              PdgTab(icon: PdgUiIcon.home, label: l10n.tabHome),
              PdgTab(icon: PdgUiIcon.list, label: l10n.tabHistory),
              PdgTab(icon: PdgUiIcon.pieChart, label: l10n.tabBudgets),
              PdgTab(icon: PdgUiIcon.barChart, label: l10n.tabStatistics),
            ],
          ),
        ],
      ),
    );
  }

  /// FAB + : feuille E08, puis formulaire E09 ; au retour, le toast
  /// s'affiche au-dessus de l'onglet d'origine (§3.2).
  Future<void> _addTransaction(BuildContext context) async {
    final mode = await showEntrySheet(context);
    if (mode != EntryMode.manual || !context.mounted) return;
    final message = await context.push<String>(AppRoutes.newTransaction);
    if (message == null || !context.mounted) return;
    PdgToast.show(context, message);
  }
}
