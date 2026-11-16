import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Bloc de chargement du prototype (`.skel`) : dégradé `skeleton` →
/// `skeletonHighlight` → `skeleton` sur deux fois la largeur, qui défile en
/// [PdgMotion.skeletonShimmer] ; rayon 12 par défaut. Immobile quand le
/// système demande de réduire les animations.
///
/// Les blocs reprennent la forme de l'écran final ; l'écran qui les assemble
/// porte le libellé « Chargement » (`Semantics`).
class PdgSkeleton extends StatefulWidget {
  const PdgSkeleton({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<PdgSkeleton> createState() => _PdgSkeletonState();
}

class _PdgSkeletonState extends State<PdgSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PdgMotion.skeletonShimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return ExcludeSemantics(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: CustomPaint(
          painter: _ShimmerPainter(
            progress: _controller,
            base: c.skeleton,
            highlight: c.skeletonHighlight,
            radius: widget.radius,
          ),
        ),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({
    required this.progress,
    required this.base,
    required this.highlight,
    required this.radius,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color base;
  final Color highlight;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    // CSS : background-size 200 %, position de 200 % à -200 %, motif répété.
    // Décalage du motif = -largeur × position, soit de -2L à +2L.
    final w = size.width;
    final offset = -w * (2 - 4 * progress.value);
    final shader = LinearGradient(
      colors: [base, highlight, base],
      tileMode: TileMode.repeated,
    ).createShader(Rect.fromLTWH(offset, 0, 2 * w, size.height));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      Paint()..shader = shader,
    );
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) =>
      old.base != base || old.highlight != highlight || old.radius != radius;
}
