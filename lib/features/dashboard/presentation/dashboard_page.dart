import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Onglet E05. Jusqu'à l'étape 8, il n'affiche que son grand titre (D-21)
/// et l'engrenage des paramètres (E15, étape 6).
class DashboardPage extends StatelessWidget {
  const DashboardPage({required this.onOpenSettings, super.key});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PdgScaffold(
      withTabBar: true,
      children: [
        PdgLargeTitle(
          eyebrow: l10n.dashboardGreeting,
          title: l10n.dashboardTitle,
          trailing: PdgIconButton(
            icon: PdgUiIcon.settings,
            semanticLabel: l10n.dashboardSettings,
            iconColor: context.pdg.text2,
            onPressed: onOpenSettings,
          ),
        ),
      ],
    );
  }
}
