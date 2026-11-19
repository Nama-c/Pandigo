import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_category.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// État d'affichage d'un budget. Calculé par le domaine des budgets (seuils
/// de 80 % et 100 %, [PdgBudgetRules]) ; les composants ne font que
/// l'afficher.
enum PdgBudgetStatus { ok, warn, over }

extension PdgBudgetStatusColors on PdgColors {
  /// Couleur pleine d'un statut : `statusOk`, `statusWarn`, `statusOver`.
  Color budgetStatus(PdgBudgetStatus s) => switch (s) {
    PdgBudgetStatus.ok => statusOk,
    PdgBudgetStatus.warn => statusWarn,
    PdgBudgetStatus.over => statusOver,
  };
}

/// Barre de budget du prototype (`.bar`) : piste `track` de 8 (rayon 4), ou
/// 10 (rayon 5) pour le résumé ; remplissage dans la couleur du statut.
///
/// - En dépassement (`ratio ≥ 1`) : partie pleine = limite / dépensé, trait
///   de séparation de 2 dp couleur [separatorColor], puis le surplus hachuré
///   `statusOver` / `hatch` à 135° (pas de 3 dp) : le dépassement ne repose
///   jamais sur la seule couleur.
/// - [todayFraction] : repère « aujourd'hui » de 2 dp en `text`, qui déborde
///   de 3 dp (4 dp pour le résumé) au-dessus et au-dessous ; masqué si null.
/// - [priorRatio] : part déjà dépensée avant l'opération, à 50 % d'opacité
///   (aperçu d'impact d'une saisie).
/// - [hatchOverflow] faux : la barre s'arrête pleine à 100 %, sans hachures
///   (résumé de E12, aperçus de E09 et E13, comme le prototype) ; le
///   dépassement y est dit en toutes lettres.
class PdgBudgetBar extends StatelessWidget {
  const PdgBudgetBar({
    super.key,
    required this.ratio,
    required this.status,
    this.todayFraction,
    this.priorRatio,
    this.summary = false,
    this.height,
    this.separatorColor,
    this.semanticLabel,
    this.hatchOverflow = true,
  });

  /// Dépensé / limite (1 = limite atteinte).
  final double ratio;
  final PdgBudgetStatus status;
  final double? todayFraction;
  final double? priorRatio;

  /// Barre du résumé : 10 dp, rayon 5, repère de 18 dp.
  final bool summary;

  /// Hauteur imposée (6 dans l'aperçu d'impact).
  final double? height;

  /// Couleur du trait de séparation ; `surface` (fond de carte) par défaut.
  final Color? separatorColor;
  final String? semanticLabel;
  final bool hatchOverflow;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final h = height ?? (summary ? 10.0 : PdgSize.progressBar);
    final overflow = summary ? 4.0 : 3.0;
    return Semantics(
      label: semanticLabel,
      container: semanticLabel != null,
      child: SizedBox(
        height: h + (todayFraction == null ? 0 : 2 * overflow),
        child: CustomPaint(
          size: Size.infinite,
          painter: _BudgetBarPainter(
            ratio: ratio,
            hatchOverflow: hatchOverflow,
            prior: priorRatio,
            color: c.budgetStatus(status),
            track: c.track,
            hatch: c.hatch,
            over: c.statusOver,
            separator: separatorColor ?? c.surface,
            today: todayFraction,
            todayColor: c.text,
            barHeight: h,
            overflow: todayFraction == null ? 0 : overflow,
            roundedToday: summary,
          ),
        ),
      ),
    );
  }
}

class _BudgetBarPainter extends CustomPainter {
  _BudgetBarPainter({
    required this.ratio,
    required this.hatchOverflow,
    required this.prior,
    required this.color,
    required this.track,
    required this.hatch,
    required this.over,
    required this.separator,
    required this.today,
    required this.todayColor,
    required this.barHeight,
    required this.overflow,
    required this.roundedToday,
  });

  final double ratio;
  final bool hatchOverflow;
  final double? prior;
  final Color color;
  final Color track;
  final Color hatch;
  final Color over;
  final Color separator;
  final double? today;
  final Color todayColor;
  final double barHeight;
  final double overflow;
  final bool roundedToday;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // Largeur nulle pendant une mise en page intermédiaire : rien à dessiner.
    if (w <= 2) return;
    final bar = Rect.fromLTWH(0, overflow, w, barHeight);
    final radius = Radius.circular(barHeight / 2);
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(bar, radius))
      ..drawRect(bar, Paint()..color = track);

    final paint = Paint();
    if (ratio >= 1 && hatchOverflow) {
      // Partie pleine = limite / dépensé, séparation de 2, surplus hachuré.
      final solid = w / ratio;
      canvas.drawRect(
        Rect.fromLTWH(0, bar.top, solid, barHeight),
        paint..color = color,
      );
      canvas.drawRect(
        Rect.fromLTWH(solid, bar.top, 2, barHeight),
        paint..color = separator,
      );
      final hatchRect = Rect.fromLTRB(solid + 2, bar.top, w, bar.bottom);
      canvas
        ..save()
        ..clipRect(hatchRect)
        ..drawRect(hatchRect, paint..color = hatch);
      // repeating-linear-gradient(135deg, over 0 3px, hatch 3px 6px) : bandes
      // perpendiculaires à la direction 135°, période 6 dp mesurée sur cet axe.
      final stripe = Paint()
        ..color = over
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      const period = 6 * math.sqrt2;
      for (
        var x = hatchRect.left - barHeight;
        x < hatchRect.right + barHeight;
        x += period
      ) {
        // Ligne à 45° (de bas-gauche à haut-droite), décalée de 1,5 dp.
        final o = x + 1.5 * math.sqrt2;
        canvas.drawLine(
          Offset(o, bar.bottom),
          Offset(o + barHeight, bar.top),
          stripe,
        );
      }
      canvas.restore();
    } else {
      final filled = w * ratio.clamp(0.0, 1.0);
      final p = prior;
      if (p != null && p > 0) {
        final priorW = w * p.clamp(0.0, ratio);
        canvas
          ..drawRect(
            Rect.fromLTWH(0, bar.top, priorW, barHeight),
            paint..color = color.withValues(alpha: color.a * 0.5),
          )
          ..drawRect(
            Rect.fromLTWH(priorW, bar.top, filled - priorW, barHeight),
            paint..color = color,
          );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, bar.top, filled, barHeight),
            radius,
          ),
          paint..color = color,
        );
      }
    }
    canvas.restore();

    final t = today;
    if (t != null) {
      final x = (w * t.clamp(0.0, 1.0) - 1).clamp(0.0, w - 2);
      final marker = Rect.fromLTWH(x, 0, 2, barHeight + 2 * overflow);
      canvas.drawRRect(
        RRect.fromRectAndRadius(marker, Radius.circular(roundedToday ? 1 : 0)),
        Paint()..color = todayColor,
      );
    }
  }

  @override
  bool shouldRepaint(_BudgetBarPainter old) =>
      old.ratio != ratio ||
      old.prior != prior ||
      old.color != color ||
      old.track != track ||
      old.today != today ||
      old.separator != separator ||
      old.barHeight != barHeight ||
      old.hatchOverflow != hatchOverflow;
}

/// Carte de budget du prototype (E12) : carte de marges 16, écart de 12,
/// bordure de 1 `statusOverLine` en dépassement ; en-tête : pastille de
/// catégorie, nom 15/600, montants `subtle` à chiffres fixes, pourcentage
/// Space Grotesk 17/600 (`statusOver`, `statusWarn` ou `text2`) ; barre de
/// budget ; ligne d'état 13 (`statusOverText`, `statusWarn` ou `text3`).
class PdgBudgetCard extends StatelessWidget {
  const PdgBudgetCard({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.amounts,
    required this.percent,
    required this.status,
    required this.ratio,
    required this.statusLine,
    this.todayFraction,
    this.onPressed,
  });

  final PdgCategoryIcon icon;
  final Color color;
  final String label;

  /// « 8 200 / 10 000 FCFA ».
  final String amounts;

  /// « 82 % ».
  final String percent;
  final PdgBudgetStatus status;
  final double ratio;

  /// « Bientôt atteint · 1 800 FCFA restants ».
  final String statusLine;
  final double? todayFraction;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final isOver = status == PdgBudgetStatus.over;
    final pctColor = switch (status) {
      PdgBudgetStatus.over => c.statusOver,
      PdgBudgetStatus.warn => c.statusWarn,
      PdgBudgetStatus.ok => c.text2,
    };
    final lineColor = switch (status) {
      PdgBudgetStatus.over => c.statusOverText,
      PdgBudgetStatus.warn => c.statusWarn,
      PdgBudgetStatus.ok => c.text3,
    };
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: PdgRadius.card,
        boxShadow: c.cardShadow,
        border: Border.all(
          color: isOver
              ? c.statusOverLine
              : c.statusOverLine.withValues(alpha: 0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PdgCategoryBadge(icon: icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.text(PdgTextSize.s15, weight: 600)),
                    const SizedBox(height: 2),
                    Text(
                      amounts,
                      style: t.subtle.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                percent,
                style: t.display(
                  PdgDisplaySize.s17,
                  weight: 600,
                  tabular: true,
                  color: pctColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PdgBudgetBar(
            ratio: ratio,
            status: status,
            todayFraction: isOver ? null : todayFraction,
          ),
          const SizedBox(height: 12),
          Text(statusLine, style: t.text(PdgTextSize.s13, color: lineColor)),
        ],
      ),
    );
    return PdgPressable(
      onPressed: onPressed,
      dimWhenDisabled: false,
      button: onPressed != null,
      semanticLabel: [label, amounts, percent, statusLine].join(', '),
      child: card,
    );
  }
}

/// Anneau de consommation du tableau de bord : [PdgSize.ringGauge] (46),
/// épaisseur 5, arc dans la couleur du statut depuis midi, piste `track` ;
/// pourcentage au centre en Space Grotesk 12/600.
class PdgRingGauge extends StatelessWidget {
  const PdgRingGauge({
    super.key,
    required this.ratio,
    required this.status,
    required this.label,
  });

  final double ratio;
  final PdgBudgetStatus status;

  /// « 62% ».
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return SizedBox.square(
      dimension: PdgSize.ringGauge,
      child: CustomPaint(
        painter: _RingPainter(
          segments: [(ratio.clamp(0.0, 1.0), c.budgetStatus(status))],
          track: c.track,
          thickness: 5,
        ),
        child: Center(
          child: Text(
            label,
            style: t.display(PdgDisplaySize.s12, weight: 600, tabular: true),
          ),
        ),
      ),
    );
  }
}

/// Élément de légende du prototype : carré de 8 (rayon 2), libellé et, à
/// droite, une valeur facultative en 600 à chiffres fixes.
class PdgLegendItem extends StatelessWidget {
  const PdgLegendItem({
    super.key,
    required this.color,
    required this.label,
    this.value,
    this.labelColor,
    this.size = PdgTextSize.s13,
    this.marker = const Size(8, 8),
  });

  final Color color;
  final String label;
  final String? value;

  /// `text2` par défaut (`text3` pour les légendes de graphique).
  final Color? labelColor;
  final PdgTextSize size;

  /// Taille du repère (2 × 10 pour « Aujourd'hui », 14 × 3 pour une courbe).
  final Size marker;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Row(
      mainAxisSize: value == null ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Container(
          width: marker.width,
          height: marker.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(
              marker.height < 4 ? 2 : (marker.width <= 2 ? 0 : 2),
            ),
          ),
        ),
        SizedBox(width: value == null ? 6 : 8),
        if (value == null)
          Text(label, style: t.text(size, color: labelColor ?? c.text2))
        else ...[
          Expanded(
            child: Text(
              label,
              style: t.text(size, color: labelColor ?? c.text2),
            ),
          ),
          Text(value!, style: t.text(size, weight: 600, tabular: true)),
        ],
      ],
    );
  }
}

/// Barre empilée du tableau de bord : hauteur 14, rayon 5, écart de 2 entre
/// les segments, largeurs proportionnelles aux valeurs ; sans valeur, la
/// piste `track` seule.
class PdgStackedBar extends StatelessWidget {
  const PdgStackedBar({super.key, required this.segments, this.semanticLabel});

  /// Valeur et couleur de chaque segment, dans l'ordre d'affichage.
  final List<(double, Color)> segments;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final total = segments.fold<double>(0, (s, e) => s + e.$1);
    return Semantics(
      label: semanticLabel,
      container: semanticLabel != null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 14,
          child: total <= 0
              ? ColoredBox(color: c.track)
              : Row(
                  // Étirés sur les 14 dp : un ColoredBox vide n'a sinon
                  // aucune hauteur.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, (v, color)) in segments.indexed)
                      if (v > 0) ...[
                        if (i > 0) const SizedBox(width: 2),
                        Expanded(
                          flex: math.max(1, (v / total * 1000).round()),
                          child: ColoredBox(color: color),
                        ),
                      ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Anneau de répartition des statistiques : 168, épaisseur 22, segments
/// proportionnels depuis midi, dans le sens horaire ; au centre, un surtitre,
/// le total en Space Grotesk 22/600 et l'unité 12 `text3`. Sans valeur, la
/// piste `track`.
class PdgDonut extends StatelessWidget {
  const PdgDonut({
    super.key,
    required this.segments,
    required this.title,
    required this.value,
    required this.unit,
  });

  final List<(double, Color)> segments;

  /// « Total ».
  final String title;

  /// « 182 500 ».
  final String value;

  /// « FCFA ».
  final String unit;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final total = segments.fold<double>(0, (s, e) => s + e.$1);
    return Semantics(
      label: '$title $value $unit',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: PdgSize.donut,
        child: CustomPaint(
          painter: _RingPainter(
            segments: [
              if (total > 0)
                for (final (v, color) in segments) (v / total, color),
            ],
            track: c.track,
            thickness: 22,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title.toUpperCase(), style: t.overline),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: t.display(
                    PdgDisplaySize.s22,
                    weight: 600,
                    tabular: true,
                  ),
                ),
                const SizedBox(height: 2),
                Text(unit, style: t.text(PdgTextSize.s12, color: c.text3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Anneau segmenté (dégradé conique CSS sans transition) : segments en
/// fractions du tour, depuis midi, dans le sens horaire, sur une piste.
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.segments,
    required this.track,
    required this.thickness,
  });

  final List<(double, Color)> segments;
  final Color track;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    canvas.drawOval(rect, paint..color = track);
    var start = -math.pi / 2;
    for (final (fraction, color) in segments) {
      if (fraction <= 0) continue;
      final sweep = 2 * math.pi * fraction.clamp(0.0, 1.0);
      canvas.drawArc(rect, start, sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) {
    if (old.track != track ||
        old.thickness != thickness ||
        old.segments.length != segments.length) {
      return true;
    }
    for (var k = 0; k < segments.length; k++) {
      if (old.segments[k] != segments[k]) return true;
    }
    return false;
  }
}

/// Ligne d'alerte de budget du tableau de bord : hauteur min. 58, point de
/// 10 dans la couleur du statut, titre 14/500, sous-titre 12
/// (`statusOverText` en dépassement, `statusWarn` sinon), chevron ;
/// séparateur `line` au-dessus sauf pour la première ligne.
class PdgAlertRow extends StatelessWidget {
  const PdgAlertRow({
    super.key,
    required this.status,
    required this.title,
    required this.subtitle,
    required this.onPressed,
    this.divider = true,
  }) : assert(status != PdgBudgetStatus.ok, 'Une alerte est warn ou over');

  final PdgBudgetStatus status;
  final String title;
  final String subtitle;
  final VoidCallback? onPressed;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: '$title, $subtitle',
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: c.budgetStatus(status),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.text(PdgTextSize.s14, weight: 500)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: t.text(
                      PdgTextSize.s12,
                      color: status == PdgBudgetStatus.over
                          ? c.statusOverText
                          : c.statusWarn,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            PdgIcon(
              PdgUiIcon.chevronRight,
              size: 16,
              color: c.text4,
              strokeWidth: 2.4,
            ),
          ],
        ),
      ),
    );
  }
}
