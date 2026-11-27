import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_button.dart';
import 'pdg_card.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// État vide du prototype.
///
/// - Standard (historique, budgets) : carte 36 / 24, pastille de 56 rayon 18
///   `chipBg` / `chipFg`, icône de 26, titre Space Grotesk 18/600, texte
///   `subtle` interligne 1,5 sur 260 dp max., bouton primaire de 48.
/// - [compact] (catégories personnalisées) : bordure pointillée `line2` de
///   1,5 sans ombre, marges 24 / 20, pastille de 48 rayon 16, icône de 22,
///   titre Inter 16/600, bouton de 44 rayon 12 en 14/600.
class PdgEmptyState extends StatelessWidget {
  const PdgEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.compact = false,
    this.secondaryLabel,
    this.onSecondary,
    this.illustration,
  });

  final PdgUiIcon icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  /// Lien texte `accent` de 44 sous le bouton (« ou importer un fichier »),
  /// variante standard seulement.
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Remplace la pastille et son icône (budgets : [PdgBudgetEmptyGlyph]).
  final Widget? illustration;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        illustration ??
            Container(
              width: compact ? 48 : 56,
              height: compact ? 48 : 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.chipBg,
                borderRadius: BorderRadius.circular(compact ? 16 : 18),
              ),
              child: PdgIcon(icon, size: compact ? 22 : 26, color: c.chipFg),
            ),
        SizedBox(height: compact ? 10 : 12),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: compact
                ? t.text(PdgTextSize.s16, weight: 600)
                : t.display(PdgDisplaySize.s18, weight: 600),
          ),
        ),
        SizedBox(height: compact ? 10 : 12),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: compact ? 270 : 260),
          child: Text(
            body,
            textAlign: TextAlign.center,
            style: t.subtle.copyWith(height: 1.5),
          ),
        ),
        if (actionLabel != null) ...[
          SizedBox(height: compact ? 14 : 18),
          if (compact)
            _CompactButton(label: actionLabel!, onPressed: onAction)
          else
            PdgButton(label: actionLabel!, height: 48, onPressed: onAction),
        ],
        if (!compact && secondaryLabel != null) ...[
          const SizedBox(height: 12),
          PdgPressable(
            onPressed: onSecondary,
            semanticLabel: secondaryLabel,
            child: SizedBox(
              height: PdgSize.touchMin,
              child: Center(
                child: Text(
                  secondaryLabel!,
                  style: t.text(PdgTextSize.s15, weight: 500, color: c.accent),
                ),
              ),
            ),
          ),
        ],
      ],
    );
    if (!compact) {
      return PdgCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: content,
      );
    }
    return CustomPaint(
      // Au premier plan : le fond de la carte recouvrirait la bordure.
      foregroundPainter: _DashedBorderPainter(color: c.line2),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: PdgRadius.card,
        ),
        child: content,
      ),
    );
  }
}

/// État d'erreur de chargement du prototype : carte 28 / 20, pastille ronde
/// de 56 `statusOverBg` et icône `statusOver` de 26, titre Space Grotesk
/// 18/600, texte rassurant `subtle` sur 270 dp max., bouton « Réessayer » de 48.
class PdgErrorState extends StatelessWidget {
  const PdgErrorState({
    super.key,
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
    this.icon = PdgUiIcon.databaseError,
  });

  final String title;
  final String body;
  final String retryLabel;
  final VoidCallback? onRetry;
  final PdgUiIcon icon;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.statusOverBg,
              shape: BoxShape.circle,
            ),
            child: PdgIcon(icon, size: 26, color: c.statusOver),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: t.display(PdgDisplaySize.s18, weight: 600),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 270),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: t.subtle.copyWith(height: 1.5),
            ),
          ),
          const SizedBox(height: 18),
          PdgButton(label: retryLabel, height: 48, onPressed: onRetry),
        ],
      ),
    );
  }
}

class _CompactButton extends StatelessWidget {
  const _CompactButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: label,
      // Largeur ajustée au libellé (le prototype n'étire pas ce bouton).
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: t.text(PdgTextSize.s14, weight: 600, color: c.onPrimary),
          ),
        ),
      ),
    );
  }
}

/// Bordure pointillée de 1,5 dp, rayon 16 (le prototype : `1.5px dashed`).
class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color});

  final Color color;

  static const _dash = 4.5;
  static const _gap = 3.0;
  static const _width = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(_width / 2),
      const Radius.circular(PdgRadius.lg),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
