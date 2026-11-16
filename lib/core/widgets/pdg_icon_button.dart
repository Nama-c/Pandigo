import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// Bouton icône du prototype (`.ib`) : 44 × 44, rayon 14, `surface` et ombre
/// de carte ; variante [primary] sur fond `primary` avec icône blanche.
///
/// Le libellé est obligatoire : c'est la seule information pour un lecteur
/// d'écran.
class PdgIconButton extends StatelessWidget {
  const PdgIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.primary = false,
    this.iconSize = 20,
    this.iconColor,
    this.strokeWidth = 2,
  });

  final PdgUiIcon icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool primary;
  final double iconSize;

  /// Par défaut `onPrimary` en variante primaire, `text` sinon.
  final Color? iconColor;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      child: Container(
        width: PdgSize.iconButton,
        height: PdgSize.iconButton,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? c.primary : c.surface,
          borderRadius: PdgRadius.control,
          boxShadow: primary ? null : c.cardShadow,
        ),
        child: PdgIcon(
          icon,
          size: iconSize,
          color: iconColor ?? (primary ? c.onPrimary : c.text),
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}
