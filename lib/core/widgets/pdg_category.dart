import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// Pastille de catégorie du prototype (`.ci`) : 38 × 38, rayon 11, fond à la
/// couleur de la catégorie à 16 %, icône de 19.
class PdgCategoryBadge extends StatelessWidget {
  const PdgCategoryBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = PdgSize.categoryIcon,
    this.iconSize = 19,
    this.background,
  });

  final PdgCategoryIcon icon;

  /// Couleur pleine de la catégorie (`context.pdg.category(...)`) ; `text4`
  /// pour une catégorie archivée.
  final Color color;
  final double size;
  final double iconSize;

  /// Fond ; par défaut [color] à 16 % (`surface2` pour une catégorie archivée).
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color:
            background ??
            color.withValues(alpha: PdgCategoryTint.iconBackground),
        borderRadius: BorderRadius.circular(11),
      ),
      child: PdgIcon.category(icon, size: iconSize, color: color),
    );
  }
}

/// Variantes de [PdgCategoryTile], d'après les écrans du prototype.
enum PdgCategoryTileVariant {
  /// Formulaire de transaction (E09) : 74 × 72, défilement horizontal.
  form(height: 72, gap: 6, iconSize: 22, labelSize: PdgTextSize.s11),

  /// Sélecteur de catégorie (E11) : hauteur 78, grille de 4, sans ombre.
  picker(height: 78, gap: 6, iconSize: 22, labelSize: PdgTextSize.s11),

  /// Nouveau budget (E13) : hauteur 76, grille de 4, mention possible.
  budget(height: 76, gap: 4, iconSize: 22, labelSize: PdgTextSize.s11),

  /// Catégories favorites de la configuration (E03) : hauteur 86, grille de
  /// 3, icône de 24, libellé 12, pastille de coche.
  preference(height: 86, gap: 8, iconSize: 24, labelSize: PdgTextSize.s12);

  const PdgCategoryTileVariant({
    required this.height,
    required this.gap,
    required this.iconSize,
    required this.labelSize,
  });

  final double height;
  final double gap;
  final double iconSize;
  final PdgTextSize labelSize;
}

/// Tuile de catégorie du prototype : rayon 14, bordure de 2 ; sélectionnée,
/// bordure dans la couleur de la catégorie et fond teinté à 12 %, libellé
/// `text` 600 ; sinon fond [background] (`surface` par défaut), libellé
/// `text2` 500. Indisponible ([unavailable]) : opacité 0,4 et appui ignoré,
/// avec une mention 9 `text4` (« déjà suivi »).
class PdgCategoryTile extends StatelessWidget {
  const PdgCategoryTile({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.variant = PdgCategoryTileVariant.form,
    this.width,
    this.background,
    this.unavailable = false,
    this.note,
  });

  final PdgCategoryIcon icon;
  final Color color;

  /// Nom court de la catégorie.
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final PdgCategoryTileVariant variant;

  /// Largeur fixe (74 dans le formulaire) ; sinon celle de la grille.
  final double? width;

  /// Fond non sélectionné ; `surface` par défaut.
  final Color? background;
  final bool unavailable;

  /// Mention sous le libellé (« déjà suivi »).
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final showShadow = variant != PdgCategoryTileVariant.picker;
    final tile = AnimatedContainer(
      duration: PdgMotion.toggle,
      width: width,
      height: variant.height,
      decoration: BoxDecoration(
        color: selected
            ? color.withValues(alpha: PdgCategoryTint.selectedTile)
            : (background ?? c.surface),
        borderRadius: PdgRadius.control,
        border: Border.all(
          width: 2,
          color: selected ? color : color.withValues(alpha: 0),
        ),
        boxShadow: showShadow ? c.cardShadow : null,
      ),
      child: Stack(
        children: [
          // Coche à 6 dp du bord extérieur (4 dans la bordure de 2).
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: variant == PdgCategoryTileVariant.preference
                    ? 2
                    : 0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PdgIcon.category(icon, size: variant.iconSize, color: color),
                  SizedBox(height: variant.gap),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.text(
                      variant.labelSize,
                      weight: selected ? 600 : 500,
                      color: selected ? c.text : c.text2,
                    ),
                  ),
                  if (note != null)
                    Text(
                      note!,
                      maxLines: 1,
                      style: t.text(PdgTextSize.s9, color: c.text4),
                    ),
                ],
              ),
            ),
          ),
          if (variant == PdgCategoryTileVariant.preference)
            Positioned(
              top: 4,
              right: 4,
              child: AnimatedOpacity(
                duration: PdgMotion.toggle,
                opacity: selected ? 1 : 0,
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: const PdgIcon(
                    PdgUiIcon.check,
                    size: 11,
                    color: PdgBrand.white,
                    strokeWidth: 3.2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return PdgPressable(
      onPressed: unavailable ? null : onPressed,
      dimWhenDisabled: false,
      selected: selected,
      semanticLabel: [label, ?note].join(', '),
      child: Opacity(opacity: unavailable ? 0.4 : 1, child: tile),
    );
  }
}

/// Tuile d'action en pointillés du prototype (« Toutes », « Nouvelle… ») :
/// rayon 14, bordure pointillée de 2 `line2`, fond transparent, icône de 22,
/// libellé 11.
class PdgDashedTile extends StatelessWidget {
  const PdgDashedTile({
    super.key,
    required this.label,
    required this.onPressed,
    this.categoryIcon,
    this.uiIcon,
    this.color,
    this.labelColor,
    this.emphasized = false,
    this.width,
    this.height = 72,
  }) : assert((categoryIcon == null) != (uiIcon == null));

  final String label;
  final VoidCallback? onPressed;
  final PdgCategoryIcon? categoryIcon;
  final PdgUiIcon? uiIcon;

  /// Couleur de l'icône ; `accent` par défaut.
  final Color? color;

  /// Couleur du libellé ; `text2` par défaut (`accent` si [emphasized]).
  final Color? labelColor;

  /// Libellé en 600 et en `accent` (« Nouvelle catégorie »).
  final bool emphasized;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final iconColor = color ?? c.accent;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: label,
      child: CustomPaint(
        foregroundPainter: _DashedRRectPainter(color: c.line2),
        child: SizedBox(
          width: width,
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (categoryIcon != null)
                  PdgIcon.category(categoryIcon!, size: 22, color: iconColor)
                else
                  PdgIcon(
                    uiIcon!,
                    size: 22,
                    color: iconColor,
                    strokeWidth: 2.2,
                  ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.text(
                    PdgTextSize.s11,
                    weight: emphasized ? 600 : 500,
                    color: labelColor ?? (emphasized ? c.accent : c.text2),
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

/// Puce de catégorie du prototype (budget de la configuration, saisie
/// vocale) : hauteur 40, rayon 12, bordure de 1,5 dans la couleur de la
/// catégorie et fond teinté à 14 % quand elle est sélectionnée, sinon
/// `surface` ; icône de 16, libellé 13 en 600 / 500, marges 12, écart de 8.
class PdgCategoryChip extends StatelessWidget {
  const PdgCategoryChip({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final PdgCategoryIcon icon;
  final Color color;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      selected: selected,
      semanticLabel: label,
      child: SizedBox(
        height: PdgSize.touchMin,
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: PdgMotion.toggle,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: 0.14) : c.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                width: 1.5,
                color: selected ? color : color.withValues(alpha: 0),
              ),
              boxShadow: c.cardShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PdgIcon.category(icon, size: 16, color: color),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: t.text(
                    PdgTextSize.s13,
                    weight: selected ? 600 : 500,
                    color: c.text,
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

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color});

  final Color color;

  static const _width = 2.0;
  static const _dash = 6.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(_width / 2),
      const Radius.circular(PdgRadius.md),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    for (final PathMetric metric
        in (Path()..addRRect(rrect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => old.color != color;
}
