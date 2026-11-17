import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Onglet E12. Jusqu'à l'étape 7, il n'affiche que son grand titre
/// (D-21).
class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PdgScaffold(
      withTabBar: true,
      children: [PdgLargeTitle(title: l10n.budgetsTitle)],
    );
  }
}
