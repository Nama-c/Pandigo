import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_pressable.dart';

/// Puce de filtre du prototype (`.chip`) : hauteur 36, rayon 10, marges 14,
/// `surface` / `text2` 13/500 ; active : `chipBg` / `chipFg` en 600.
/// [height] et [horizontalPadding] servent aux puces de date de E09 (46 et
/// 10).
class PdgChip extends StatelessWidget {
  const PdgChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.leading,
    this.height = PdgSize.chipHeight,
    this.horizontalPadding = 14,
  });

  final double height;
  final double horizontalPadding;

  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  /// Élément facultatif avant le libellé (icône), écart de 6.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      selected: selected,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PdgSize.touchMin),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: AnimatedContainer(
            duration: PdgMotion.segmented,
            curve: PdgMotion.segmentedCurve,
            height: height,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            decoration: BoxDecoration(
              color: selected ? c.chipBg : c.surface,
              borderRadius: PdgRadius.chip,
              boxShadow: c.cardShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 6)],
                Text(
                  label,
                  style: t.chip.copyWith(
                    color: selected ? c.chipFg : c.text2,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
