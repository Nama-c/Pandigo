import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Une paire de barres de [PdgBarPairChart].
class PdgBarPair {
  const PdgBarPair({
    required this.label,
    required this.income,
    required this.expense,
    this.current = false,
  });

  /// « nov. », « sam. ».
  final String label;
  final double income;
  final double expense;

  /// Période en cours : libellé en `text` 600.
  final bool current;
}

/// Barres appariées revenus / dépenses des statistiques : zone de 150 dp,
/// barres de [barWidth] (16 sur 6 mois, 12 sur 7 jours) écartées de 3, hauteur
/// max. 140 à l'échelle de la plus grande valeur, haut arrondi à 3 ; revenus
/// `income`, dépenses `expenseBar` ; ligne de base `line2` ; libellés 11
/// `text3` (période en cours en `text` 600), répartis sur la largeur.
class PdgBarPairChart extends StatelessWidget {
  const PdgBarPairChart({
    super.key,
    required this.pairs,
    this.barWidth = 16,
    required this.semanticLabel,
  });

  final List<PdgBarPair> pairs;
  final double barWidth;

  /// Résumé lu par les lecteurs d'écran.
  final String semanticLabel;

  static const double _area = 150;
  static const double _maxBar = 140;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final maxV = pairs.fold<double>(
      1,
      (m, p) => math.max(m, math.max(p.income, p.expense)),
    );
    double h(double v) => (v / maxV * _maxBar).roundToDouble();
    Widget bar(double height, Color color) => Container(
      width: barWidth,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
    );
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: _area,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final p in pairs)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      bar(h(p.income), c.income),
                      const SizedBox(width: 3),
                      bar(h(p.expense), c.expenseBar),
                    ],
                  ),
              ],
            ),
          ),
          // Le prototype remonte les libellés de 6 dp (margin-top: -6px)
          // sous l'écart de 14 de la carte : 8 dp au total.
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final p in pairs)
                  SizedBox(
                    width: barWidth * 2 + 3,
                    child: Text(
                      p.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: t.text(
                        PdgTextSize.s11,
                        weight: p.current ? 600 : 400,
                        color: p.current ? c.text : c.text3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Courbe cumulée des dépenses du mois (statistiques, période « Mois »), sur
/// une zone de 150 dp de haut : lignes de repère `line` à 10 et 70, base
/// `line2` à 130 ; période précédente en pointillés `text4` (2 dp, 4 / 4) ;
/// période en cours : aire `expenseBar` à 14 %, ligne `statusOk` de 2,5,
/// point final de rayon 5 (`surface`, contour `statusOk`) ; libellés 11 du
/// premier jour, du jour courant (`text` 600) et du dernier jour.
class PdgTrendChart extends StatelessWidget {
  const PdgTrendChart({
    super.key,
    required this.days,
    required this.current,
    required this.previous,
    required this.maxValue,
    required this.semanticLabel,
  });

  /// Nombre de jours de l'axe (30 dans le prototype).
  final int days;

  /// Cumul de la période en cours, un point par jour depuis le jour 1.
  final List<double> current;

  /// Cumul de la période précédente : (jour, valeur).
  final List<(int, double)> previous;

  /// Valeur du haut de l'échelle (130 → 10 dp).
  final double maxValue;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: 150,
        child: CustomPaint(
          size: Size.infinite,
          painter: _TrendPainter(
            days: days,
            current: current,
            previous: previous,
            maxValue: maxValue,
            line: c.line,
            line2: c.line2,
            prevColor: c.text4,
            area: c.expenseBar.withValues(alpha: 0.14),
            stroke: c.statusOk,
            dot: c.surface,
            labelStyle: t.text(PdgTextSize.s11, color: c.text3),
            currentLabelStyle: t.text(PdgTextSize.s11, weight: 600),
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.days,
    required this.current,
    required this.previous,
    required this.maxValue,
    required this.line,
    required this.line2,
    required this.prevColor,
    required this.area,
    required this.stroke,
    required this.dot,
    required this.labelStyle,
    required this.currentLabelStyle,
  });

  final int days;
  final List<double> current;
  final List<(int, double)> previous;
  final double maxValue;
  final Color line;
  final Color line2;
  final Color prevColor;
  final Color area;
  final Color stroke;
  final Color dot;
  final TextStyle labelStyle;
  final TextStyle currentLabelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    double x(int day) => (day - 1) * w / (days - 1);
    double y(double v) => 130 - v / maxValue * 120;

    final grid = Paint()..strokeWidth = 1;
    canvas
      ..drawLine(const Offset(0, 10.5), Offset(w, 10.5), grid..color = line)
      ..drawLine(const Offset(0, 70.5), Offset(w, 70.5), grid..color = line)
      ..drawLine(const Offset(0, 130.5), Offset(w, 130.5), grid..color = line2);

    // Période précédente, en pointillés 4 / 4.
    if (previous.length > 1) {
      final path = Path()..moveTo(x(previous.first.$1), y(previous.first.$2));
      for (final (d, v) in previous.skip(1)) {
        path.lineTo(x(d), y(v));
      }
      final dash = Paint()
        ..color = prevColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final PathMetric m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 8) {
          canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), dash);
        }
      }
    }

    if (current.isNotEmpty) {
      final pts = [
        for (final (i, v) in current.indexed) Offset(x(i + 1), y(v)),
      ];
      final linePath = Path()..addPolygon(pts, false);
      final areaPath = Path()
        ..moveTo(0, 130)
        ..addPolygon(pts, false)
        ..lineTo(pts.last.dx, 130)
        ..close();
      canvas
        ..drawPath(areaPath, Paint()..color = area)
        ..drawPath(
          linePath,
          Paint()
            ..color = stroke
            ..strokeWidth = 2.5
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        )
        ..drawCircle(pts.last, 5, Paint()..color = dot)
        ..drawCircle(
          pts.last,
          5,
          Paint()
            ..color = stroke
            ..strokeWidth = 2.5
            ..style = PaintingStyle.stroke,
        );

      _label(canvas, '1', labelStyle, 0, TextAlign.left);
      _label(canvas, '$days', labelStyle, w, TextAlign.right);
      _label(
        canvas,
        '${current.length}',
        currentLabelStyle,
        pts.last.dx,
        TextAlign.center,
      );
    }
  }

  // Libellé posé sur la ligne de base y = 146, comme le SVG du prototype.
  void _label(
    Canvas canvas,
    String text,
    TextStyle style,
    double x,
    TextAlign align,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final dx = switch (align) {
      TextAlign.right => x - tp.width,
      TextAlign.center => x - tp.width / 2,
      _ => x,
    };
    tp.paint(canvas, Offset(dx, 146 - baseline));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}
