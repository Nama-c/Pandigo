import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/pandigo_theme.dart';

/// Indicateur de chargement du prototype (`.spin`) : anneau `line2` de 2 dp
/// dont le quart supérieur est en `accent`, une rotation en
/// [PdgMotion.spinner].
class PdgSpinner extends StatefulWidget {
  const PdgSpinner({
    super.key,
    this.size = 16,
    this.color,
    this.trackColor,
    this.semanticLabel,
  });

  final double size;

  /// Couleur de l'arc ; par défaut `accent`.
  final Color? color;

  /// Couleur de l'anneau ; par défaut `line2`.
  final Color? trackColor;

  /// Par défaut « Chargement ».
  final String? semanticLabel;

  @override
  State<PdgSpinner> createState() => _PdgSpinnerState();
}

class _PdgSpinnerState extends State<PdgSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PdgMotion.spinner,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return Semantics(
      label: widget.semanticLabel ?? AppLocalizations.of(context).loading,
      child: RotationTransition(
        turns: _controller,
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _SpinnerPainter(
            arc: widget.color ?? c.accent,
            track: widget.trackColor ?? c.line2,
          ),
        ),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter({required this.arc, required this.track});

  final Color arc;
  final Color track;

  static const _stroke = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    canvas.drawOval(rect, paint..color = track);
    // Bordure supérieure CSS : le quart centré sur le haut.
    canvas.drawArc(
      rect,
      -math.pi * 3 / 4,
      math.pi / 2,
      false,
      paint..color = arc,
    );
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) =>
      old.arc != arc || old.track != track;
}
