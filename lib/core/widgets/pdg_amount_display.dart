import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_shake.dart';

/// Montant en saisie du prototype (formulaire de transaction) :
/// montant `amountHero` 56/600 (`placeholder` quand il est vide), curseur
/// lime de 3 × 44 qui clignote chaque seconde, suffixe de devise 18/500
/// `text3`, écart de 8 ; dessous, une indication 12 `text3` (`statusOverText`
/// en erreur) sur 16 dp min., écart de 4. Secousse quand [errorCount] change.
///
/// Le montant arrive déjà formaté (séparateur U+202F, aucune décimale pour le
/// XOF) : le formatage relève de `core/money`.
class PdgAmountDisplay extends StatefulWidget {
  const PdgAmountDisplay({
    super.key,
    required this.amount,
    required this.currency,
    this.empty = false,
    this.showCaret = true,
    this.hint,
    this.error = false,
    this.errorCount = 0,
  });

  /// Montant formaté (« 3 500 », ou « 0 » quand [empty]).
  final String amount;

  /// Suffixe de devise (« FCFA »).
  final String currency;
  final bool empty;
  final bool showCaret;
  final String? hint;
  final bool error;

  /// Incrémenté à chaque erreur pour rejouer la secousse.
  final int errorCount;

  @override
  State<PdgAmountDisplay> createState() => _PdgAmountDisplayState();
}

class _PdgAmountDisplayState extends State<PdgAmountDisplay>
    with SingleTickerProviderStateMixin {
  // `pdg-caret` : visible la première demi-seconde, masqué la seconde.
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBlink();
  }

  @override
  void didUpdateWidget(PdgAmountDisplay old) {
    super.didUpdateWidget(old);
    _syncBlink();
  }

  void _syncBlink() {
    final animate =
        widget.showCaret && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_blink.isAnimating) {
      _blink.repeat();
    } else if (!animate) {
      _blink
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  // Métriques verticales de Space Grotesk (hhea, unités par em : 1000).
  static const _ascent = 0.984;
  static const _descent = 0.292;
  static const _caretHeight = 44.0;

  /// Distance entre la ligne de base et le bas du curseur centré sur une
  /// ligne de hauteur `fontSize × height`, interligne réparti comme en CSS.
  static double _caretDrop(TextStyle style) {
    final size = style.fontSize!;
    final line = size * (style.height ?? 1);
    final baseline =
        line / 2 - (_ascent + _descent) * size / 2 + _ascent * size;
    return line / 2 + _caretHeight / 2 - baseline;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final caret = AnimatedBuilder(
      animation: _blink,
      builder: (context, _) => Opacity(
        opacity: _blink.value < 0.5 ? 1 : 0,
        child: Container(width: 3, height: 44, color: c.spark),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PdgShake(
          trigger: widget.errorCount,
          child: Semantics(
            label: '${widget.amount} ${widget.currency}',
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: widget.amount,
                    style: t.amountHero.copyWith(
                      color: widget.empty ? c.placeholder : c.text,
                    ),
                  ),
                  if (widget.showCaret) ...[
                    const WidgetSpan(child: SizedBox(width: 8)),
                    // Bas du curseur sur la ligne de base, puis décalé pour le
                    // centrer sur la ligne du montant, comme en CSS.
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: Transform.translate(
                        offset: Offset(0, _caretDrop(t.amountHero)),
                        child: caret,
                      ),
                    ),
                  ],
                  const WidgetSpan(child: SizedBox(width: 8)),
                  TextSpan(
                    text: widget.currency,
                    style: t.text(PdgTextSize.s18, weight: 500, color: c.text3),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 16),
          child: widget.hint == null
              ? const SizedBox.shrink()
              : Semantics(
                  liveRegion: widget.error,
                  child: Text(
                    widget.hint!,
                    textAlign: TextAlign.center,
                    style: t.text(
                      PdgTextSize.s12,
                      color: widget.error ? c.statusOverText : c.text3,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
