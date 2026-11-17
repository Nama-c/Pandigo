import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Ton du point d'un toast : lime (confirmation), ambre (avertissement),
/// corail (dépassement).
enum PdgToastTone { ok, warn, over }

/// Toast du prototype (`.toast`) : `toastBg` / `toastFg`, rayon 14, marges
/// 12 / 14, point de 10, texte 14/500, ombre de toast ; à 20 dp des bords,
/// 106 dp au-dessus du bas avec la barre d'onglets (100 sans), zone sûre en
/// plus. Visible [PdgMotion.toastVisible] : apparition, maintien, disparition
/// (animation `pdg-toast`).
abstract final class PdgToast {
  static OverlayEntry? _current;

  /// Affiche [message] ; remplace le toast en cours s'il y en a un.
  static void show(
    BuildContext context,
    String message, {
    PdgToastTone tone = PdgToastTone.ok,
    bool aboveTabBar = true,
  }) => showOn(
    Overlay.of(context, rootOverlay: true),
    message,
    tone: tone,
    aboveTabBar: aboveTabBar,
  );

  /// Comme [show], sur un [overlay] déjà connu : pour un toast affiché après
  /// une navigation qui a démonté l'écran d'origine (bienvenue après E03).
  static void showOn(
    OverlayState overlay,
    String message, {
    PdgToastTone tone = PdgToastTone.ok,
    bool aboveTabBar = true,
  }) {
    if (!overlay.mounted) return;
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastView(
        message: message,
        tone: tone,
        aboveTabBar: aboveTabBar,
        onDone: () {
          if (_current == entry) _current = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

/// Toast seul, sans animation ni position (catalogue, tests).
class PdgToastCard extends StatelessWidget {
  const PdgToastCard({
    super.key,
    required this.message,
    this.tone = PdgToastTone.ok,
  });

  final String message;
  final PdgToastTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final dot = switch (tone) {
      PdgToastTone.ok => c.spark,
      PdgToastTone.warn => c.statusWarn,
      PdgToastTone.over => c.statusOver,
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.toastBg,
          borderRadius: PdgRadius.control,
          boxShadow: c.toastShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: t.text(PdgTextSize.s14, weight: 500, color: c.toastFg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToastView extends StatefulWidget {
  const _ToastView({
    required this.message,
    required this.tone,
    required this.aboveTabBar,
    required this.onDone,
  });

  final String message;
  final PdgToastTone tone;
  final bool aboveTabBar;
  final VoidCallback onDone;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PdgMotion.toastVisible,
  );

  // Images clés de `pdg-toast` : 0 % masqué 12 dp plus bas, 10 % à 86 %
  // visible, 100 % masqué 6 dp plus bas.
  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 10),
    TweenSequenceItem(tween: ConstantTween(1), weight: 76),
    TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 14),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.ease));
  late final Animation<double> _dy = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 12, end: 0), weight: 10),
    TweenSequenceItem(tween: ConstantTween(0), weight: 76),
    TweenSequenceItem(tween: Tween(begin: 0, end: 6), weight: 14),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.ease));

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom =
        MediaQuery.paddingOf(context).bottom +
        (widget.aboveTabBar ? 106.0 : 100.0);
    return Positioned(
      left: 20,
      right: 20,
      bottom: bottom,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Opacity(
            opacity: _opacity.value,
            child: Transform.translate(
              offset: Offset(0, _dy.value),
              child: child,
            ),
          ),
          child: PdgToastCard(message: widget.message, tone: widget.tone),
        ),
      ),
    );
  }
}
