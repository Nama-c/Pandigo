import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/pdg_widgets.dart';
import '../../features/data_portability/presentation/export_actions.dart';
import '../../features/security/presentation/lock_controller.dart';

/// Un seul export à la fois : un second appui pendant l'export est ignoré.
bool _exporting = false;

/// « Exporter l'historique », depuis E06 ou E15 (parcours H) : le toast
/// s'affiche sur l'écran d'origine au retour de la feuille de partage.
Future<void> exportHistory(BuildContext context) =>
    _run(context, exportHistoryCsv);

/// « Exporter un rapport de diagnostic », depuis E15 (D-42).
Future<void> exportDiagnostics(BuildContext context) =>
    _run(context, exportDiagnosticReport);

Future<void> _run(
  BuildContext context,
  Future<PdgToastMessage> Function(ProviderContainer, AppLocalizations) action,
) async {
  if (_exporting) return;
  _exporting = true;
  try {
    final container = ProviderScope.containerOf(context, listen: false);
    final l10n = AppLocalizations.of(context);
    // La feuille de partage est un écran du système : y aller ne verrouille
    // pas Pandigo.
    final message = await container
        .read(lockControllerProvider.notifier)
        .external(() => action(container, l10n));
    if (!context.mounted) return;
    PdgToast.show(context, message.text, tone: message.tone);
  } finally {
    _exporting = false;
  }
}
