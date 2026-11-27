import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_pressable.dart';

/// Carte du prototype (`.card`) : `surface`, rayon 16, ombre de carte
/// (aucune en sombre).
class PdgCard extends StatelessWidget {
  const PdgCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(PdgSpace.cardPadding),
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Fond ; par défaut `surface`.
  final Color? color;

  /// Bordure facultative (par exemple `statusOverLine` en dépassement).
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: PdgRadius.card,
        boxShadow: c.cardShadow,
        border: border,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// En-tête d'une carte du tableau de bord : titre Space Grotesk 18/600
/// (`.h2`) et, à droite, un lien `accent` 14/500 (« Analyser »,
/// « Tout voir ») avec une cible de 44.
class PdgSectionHeader extends StatelessWidget {
  const PdgSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: t.titleMedium),
          ),
        ),
        if (actionLabel != null)
          PdgPressable(
            onPressed: onAction,
            semanticLabel: actionLabel,
            child: SizedBox(
              height: PdgSize.touchMin,
              child: Center(
                child: Text(
                  actionLabel!,
                  style: t.text(PdgTextSize.s14, weight: 500, color: c.accent),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
