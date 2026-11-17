import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Onglet E05. Jusqu'à l'étape 8, il n'affiche que son grand titre
/// (D-21).
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PdgScaffold(
      withTabBar: true,
      children: [
        PdgLargeTitle(
          eyebrow: l10n.dashboardGreeting,
          title: l10n.dashboardTitle,
        ),
      ],
    );
  }
}
