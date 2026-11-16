import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Secousse d'erreur du prototype (`.shake`, animation `pdg-shake`) :
/// [PdgMotion.pinShake], décalages horizontaux -2, 4, -8, 8, -8, 8, -8, 4, -2.
///
/// Rejoue l'animation chaque fois que [trigger] change (par exemple un
/// compteur d'erreurs). Immobile si le système demande de réduire les
/// animations.
class PdgShake extends StatefulWidget {
  const PdgShake({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  @override
  State<PdgShake> createState() => _PdgShakeState();
}

class _PdgShakeState extends State<PdgShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PdgMotion.pinShake,
  );

  // Images clés : 10 % / 90 % → -2, 20 % / 80 % → 4,
  // 30 % / 50 % / 70 % → -8, 40 % / 60 % → 8.
  static final _offset = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: -2), weight: 10),
    TweenSequenceItem(tween: Tween(begin: -2, end: 4), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 4, end: -8), weight: 10),
    TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 8, end: -8), weight: 10),
    TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 8, end: -8), weight: 10),
    TweenSequenceItem(tween: Tween(begin: -8, end: 4), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 4, end: -2), weight: 10),
    TweenSequenceItem(tween: Tween(begin: -2, end: 0), weight: 10),
  ]);

  @override
  void didUpdateWidget(PdgShake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(_offset.evaluate(_controller), 0),
        child: child,
      ),
    );
  }
}
