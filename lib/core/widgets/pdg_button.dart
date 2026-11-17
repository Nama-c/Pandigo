import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';
import 'pdg_spinner.dart';

enum PdgButtonVariant {
  /// `.btn-p` : fond `primary`, texte `onPrimary`.
  primary,

  /// `.btn-s` : fond `surface`, bordure `line2`, texte `text`.
  secondary,

  /// `.btn-t` : sans fond, texte `text3` 15/500, hauteur 48.
  text,

  /// `.btn-p` sur fond `statusOver` (« Mettre à la corbeille », « Supprimer
  /// définitivement »). Le texte prend, entre `onPrimary` et `onSpark`, la
  /// couleur la plus contrastée : le blanc du prototype n'atteint pas 4,5:1
  /// sur le corail du thème sombre (proposition).
  destructive,

  /// `.btn-t` en `statusOverText` (« Supprimer » du détail).
  destructiveText,
}

/// Bouton du prototype, pleine largeur.
///
/// - Hauteur 54 (48 pour [PdgButtonVariant.text]) ; [height] permet la variante
///   compacte de 48 des états vides.
/// - Désactivé quand [onPressed] est null (opacité 0,45, proposition : le
///   prototype ne désactive jamais un bouton).
/// - [loading] : indicateur à la place du libellé, appui ignoré.
class PdgButton extends StatelessWidget {
  const PdgButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PdgButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final PdgButtonVariant variant;

  /// Icône facultative avant le libellé (écart de 8).
  final PdgUiIcon? icon;
  final bool loading;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final (
      Color? bg,
      Color fg,
      BoxBorder? border,
      TextStyle style,
    ) = switch (variant) {
      PdgButtonVariant.primary => (c.primary, c.onPrimary, null, t.button),
      PdgButtonVariant.secondary => (
        c.surface,
        c.text,
        Border.all(color: c.line2),
        t.button.copyWith(color: c.text),
      ),
      PdgButtonVariant.text => (
        null,
        c.text3,
        null,
        t.text(PdgTextSize.s15, weight: 500, color: c.text3),
      ),
      PdgButtonVariant.destructive => (
        c.statusOver,
        _mostReadable(c.statusOver, [c.onPrimary, c.onSpark]),
        null,
        t.button,
      ),
      PdgButtonVariant.destructiveText => (
        null,
        c.statusOverText,
        null,
        t.text(PdgTextSize.s15, weight: 500, color: c.statusOverText),
      ),
    };
    final isText =
        variant == PdgButtonVariant.text ||
        variant == PdgButtonVariant.destructiveText;
    final h = height ?? (isText ? 48.0 : PdgSize.buttonHeight);

    final Widget content = loading
        ? PdgSpinner(size: 18, color: fg, trackColor: fg.withValues(alpha: 0.3))
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                PdgIcon(icon!, size: 18, color: fg, strokeWidth: 2.2),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  style: style.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return PdgPressable(
      onPressed: loading ? null : onPressed,
      dimWhenDisabled: !loading,
      semanticLabel: label,
      child: Container(
        height: h,
        width: double.infinity,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: PdgRadius.control,
          border: border,
        ),
        child: content,
      ),
    );
  }
}

/// Couleur de [candidates] la plus contrastée sur [background] (WCAG).
Color _mostReadable(Color background, List<Color> candidates) {
  double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  return candidates.reduce(
    (best, color) =>
        contrast(background, color) > contrast(background, best) ? color : best,
  );
}
