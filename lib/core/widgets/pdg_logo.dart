import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Logo de Pandigo (`design/assets/brand/pandigo_mark.svg`) : carré indigo
/// arrondi, « P » blanc dont la boucle est un anneau de budget, point lime en
/// bout d'arc.
///
/// [animated] : l'arc se dessine en [PdgMotion.splashArcDraw]
/// (`cubic-bezier(.6,0,.2,1)`), puis le point apparaît avec un rebond
/// (`pdg-pop`, 1,3 s), comme sur le splash (E01). Décoratif : [semanticLabel]
/// ne sert que là où le logo porte un sens (présentation, page 1).
class PdgLogo extends StatefulWidget {
  const PdgLogo({
    super.key,
    this.size = 112,
    this.animated = false,
    this.semanticLabel,
  });

  final double size;
  final bool animated;
  final String? semanticLabel;

  /// Durée totale de l'animation (celle du point).
  static const Duration animationDuration = Duration(milliseconds: 1300);

  @override
  State<PdgLogo> createState() => _PdgLogoState();
}

class _PdgLogoState extends State<PdgLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PdgLogo.animationDuration,
    value: widget.animated ? 0 : 1,
  );

  static const _arcCurve = Cubic(0.6, 0, 0.2, 1);
  static const _dotCurve = Cubic(0.3, 1.4, 0.5, 1);

  @override
  void initState() {
    super.initState();
    if (widget.animated) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = PdgLogo.animationDuration.inMilliseconds;
    final arcShare = PdgMotion.splashArcDraw.inMilliseconds / total;
    final logo = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final arc = _arcCurve.transform((t / arcShare).clamp(0.0, 1.0));
        // `pdg-pop` : invisible jusqu'à 70 %, puis montée avec rebond.
        final dot = t < 0.7
            ? 0.0
            : _dotCurve.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _LogoPainter(arc: arc, dot: dot),
        );
      },
    );
    return Semantics(
      label: widget.semanticLabel,
      image: widget.semanticLabel != null,
      excludeSemantics: true,
      child: SizedBox.square(dimension: widget.size, child: logo),
    );
  }
}

/// Arc du « P » dans la grille 100 × 100 du logo.
Path pdgLogoArcPath() => Path()
  ..moveTo(39, 43)
  ..arcToPoint(
    const Offset(47.5, 57.7),
    radius: const Radius.circular(17),
    largeArc: true,
  );

/// Second arc des décors de la marque (splash, présentation).
Path pdgLogoOuterArcPath() => Path()
  ..moveTo(30, 43)
  ..arcToPoint(
    const Offset(43, 65.5),
    radius: const Radius.circular(26),
    largeArc: true,
  );

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.arc, required this.dot});

  final double arc;
  final double dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 100, 100),
        const Radius.circular(24),
      ),
      Paint()..color = PdgBrand.indigo,
    );
    final white = Paint()..color = PdgBrand.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(27, 25, 12, 51),
        const Radius.circular(6),
      ),
      white,
    );
    if (arc > 0) {
      final metric = pdgLogoArcPath().computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * arc),
        Paint()
          ..color = PdgBrand.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round,
      );
    }
    if (dot > 0) {
      canvas.drawCircle(
        const Offset(47.5, 57.7),
        5.5 * math.max(0, dot),
        Paint()..color = PdgBrand.lime,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.arc != arc || old.dot != dot;
}

/// Pictogramme de l'état vide des budgets (E12) : l'arc du logo en `track`
/// (épaisseur 9 dans la grille 100 × 100) et son point lime, 56 dp.
class PdgBudgetEmptyGlyph extends StatelessWidget {
  const PdgBudgetEmptyGlyph({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 56,
      child: CustomPaint(painter: _EmptyGlyphPainter(context.pdg.track)),
    ),
  );
}

class _EmptyGlyphPainter extends CustomPainter {
  const _EmptyGlyphPainter(this.track);

  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.drawPath(
      pdgLogoArcPath(),
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(47.5, 57.7),
      5,
      Paint()..color = PdgBrand.lime,
    );
  }

  @override
  bool shouldRepaint(_EmptyGlyphPainter old) => old.track != track;
}

/// Anneaux décoratifs de la marque, très discrets : deux arcs du logo agrandis
/// (`deco1` et `deco2` sur le splash, `line2` et `line` sur la présentation).
class PdgBrandArcs extends StatelessWidget {
  const PdgBrandArcs({
    super.key,
    required this.size,
    required this.innerColor,
    required this.outerColor,
    this.innerStroke = 0.6,
    this.outerStroke = 0.4,
  });

  final double size;
  final Color innerColor;
  final Color outerColor;

  /// Épaisseurs dans la grille 100 × 100.
  final double innerStroke;
  final double outerStroke;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _ArcsPainter(
        inner: innerColor,
        outer: outerColor,
        innerStroke: innerStroke,
        outerStroke: outerStroke,
      ),
    ),
  );
}

class _ArcsPainter extends CustomPainter {
  const _ArcsPainter({
    required this.inner,
    required this.outer,
    required this.innerStroke,
    required this.outerStroke,
  });

  final Color inner;
  final Color outer;
  final double innerStroke;
  final double outerStroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawPath(pdgLogoArcPath(), stroke(inner, innerStroke));
    canvas.drawPath(pdgLogoOuterArcPath(), stroke(outer, outerStroke));
  }

  @override
  bool shouldRepaint(_ArcsPainter old) =>
      old.inner != inner ||
      old.outer != outer ||
      old.innerStroke != innerStroke ||
      old.outerStroke != outerStroke;
}
