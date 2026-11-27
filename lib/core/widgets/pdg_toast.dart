import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_pressable.dart';

/// Ton du point d'un toast : lime (confirmation), ambre (avertissement),
/// corail (dépassement), `text4` (neutre : mise à la corbeille, corbeille
/// vidée).
enum PdgToastTone { ok, warn, over, neutral }

/// Action d'un toast (« Annuler ») : le toast reste alors
/// [PdgMotion.toastWithAction] à l'écran.
typedef PdgToastAction = ({String label, VoidCallback onPressed});

/// Message d'un toast et son ton : ce qu'un écran plein écran renvoie à
/// son écran d'origine, qui l'affiche (formulaire de transaction, E13).
typedef PdgToastMessage = ({String text, PdgToastTone tone});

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
    PdgToastAction? action,
  }) => showOn(
    Overlay.of(context, rootOverlay: true),
    message,
    tone: tone,
    aboveTabBar: aboveTabBar,
    action: action,
  );

  /// Retire le toast affiché, s'il y en a un.
  static void hide() {
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
  }

  /// Comme [show], sur un [overlay] déjà connu : pour un toast affiché après
  /// une navigation qui a démonté l'écran d'origine (bienvenue après E03).
  static void showOn(
    OverlayState overlay,
    String message, {
    PdgToastTone tone = PdgToastTone.ok,
    bool aboveTabBar = true,
    PdgToastAction? action,
  }) {
    if (!overlay.mounted) return;
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastView(
        message: message,
        tone: tone,
        aboveTabBar: aboveTabBar,
        action: action,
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
    this.action,
  });

  final String message;
  final PdgToastTone tone;

  /// Bouton à droite : hauteur 32, bordure 1,5 `toastFg`, rayon 9, 13/600
  /// (700 dans le prototype ; Inter n'est embarquée qu'en 400, 500, 600),
  /// cible de 44.
  final PdgToastAction? action;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final dot = switch (tone) {
      PdgToastTone.ok => c.spark,
      PdgToastTone.warn => c.statusWarn,
      PdgToastTone.over => c.statusOver,
      PdgToastTone.neutral => c.text4,
    };
    final action = this.action;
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
            if (action != null) ...[
              const SizedBox(width: 10),
              PdgPressable(
                onPressed: action.onPressed,
                semanticLabel: action.label,
                child: SizedBox(
                  height: PdgSize.touchMin,
                  child: Center(
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: c.toastFg, width: 1.5),
                      ),
                      child: Text(
                        action.label,
                        style: t.text(
                          PdgTextSize.s13,
                          weight: 600,
                          color: c.toastFg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
    this.action,
  });

  final String message;
  final PdgToastTone tone;
  final bool aboveTabBar;
  final VoidCallback onDone;
  final PdgToastAction? action;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.action == null
        ? PdgMotion.toastVisible
        : PdgMotion.toastWithAction,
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
      // Sans action, le toast laisse passer les touchers.
      child: IgnorePointer(
        ignoring: widget.action == null,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Opacity(
            opacity: _opacity.value,
            child: Transform.translate(
              offset: Offset(0, _dy.value),
              child: child,
            ),
          ),
          child: PdgToastCard(
            message: widget.message,
            tone: widget.tone,
            action: widget.action == null
                ? null
                : (
                    label: widget.action!.label,
                    onPressed: () {
                      widget.onDone();
                      widget.action!.onPressed();
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
