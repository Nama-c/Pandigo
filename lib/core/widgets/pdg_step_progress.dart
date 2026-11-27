import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/pandigo_theme.dart';

/// Barre de progression à étapes du prototype (présentation, configuration) :
/// [total] segments de 4 dp, rayon 2, écart de 6 ; les segments jusqu'à
/// l'étape [current] (à partir de 1) en `primary`, les autres en `line2`.
class PdgStepProgress extends StatelessWidget {
  const PdgStepProgress({
    super.key,
    required this.current,
    this.total = 3,
    required this.semanticLabel,
  }) : assert(current >= 1 && current <= total);

  final int current;
  final int total;

  /// Nom de la progression (« Configuration »).
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return Semantics(
      label: semanticLabel,
      value: AppLocalizations.of(context).stepProgress(current, total),
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 4,
                decoration: BoxDecoration(
                  color: i <= current ? c.primary : c.line2,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
