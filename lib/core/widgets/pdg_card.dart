import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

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
