import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Illustrations de la présentation (E02), construites avec les composants
/// réels. Les montants sont des exemples fixes, propres à l'illustration ; ils
/// ne sont jamais enregistrés. Décoratives pour les lecteurs d'écran : le
/// titre et le texte de la page portent le sens.
class IntroIllustration extends StatelessWidget {
  const IntroIllustration({required this.page, super.key});

  /// Page, de 0 à 2.
  final int page;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: _Rise(
      // Une nouvelle page rejoue l'entrée (`pdg-rise`, 0,6 s).
      key: ValueKey(page),
      child: switch (page) {
        0 => const _Welcome(),
        1 => const _Understand(),
        _ => const _Record(),
      },
    ),
  );
}

/// `pdg-rise` : invisible jusqu'à 40 %, puis fondu et montée de 8 dp.
class _Rise extends StatefulWidget {
  const _Rise({required this.child, super.key});

  final Widget child;

  @override
  State<_Rise> createState() => _RiseState();
}

class _RiseState extends State<_Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();
  late final Animation<double> _value = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.4, 1, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _value,
    builder: (context, child) => Opacity(
      opacity: _value.value,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - _value.value)),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// Carte d'illustration : `surface`, rayon 16, bordure `line`, ombre de carte.
class _Card extends StatelessWidget {
  const _Card({required this.child, required this.padding, this.width});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return Container(
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
        boxShadow: c.cardShadow,
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------- Page 1

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    Widget amountCard(String label, String amount, Color color) => _Card(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.text(PdgTextSize.s12, color: c.text3)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$amount ',
                  style: t.display(
                    PdgDisplaySize.s18,
                    weight: 600,
                    tabular: true,
                    color: color,
                  ),
                ),
                TextSpan(
                  text: 'FCFA',
                  style: t.text(PdgTextSize.s12, color: c.text3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    Widget pill(String label, Color dot) => _Card(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Dot(color: dot),
          const SizedBox(width: 8),
          Text(label, style: t.text(PdgTextSize.s12, weight: 500)),
        ],
      ),
    );
    return SizedBox(
      width: 330,
      height: 340,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 5,
            child: PdgBrandArcs(
              size: 330,
              innerColor: c.line2,
              outerColor: c.line,
              innerStroke: 0.5,
            ),
          ),
          const Positioned(left: 111, top: 116, child: PdgLogo(size: 108)),
          Positioned(
            left: 0,
            top: 34,
            child: amountCard(
              l10n.introDemoIncomeLabel,
              l10n.introDemoIncomeAmount,
              c.income,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 46,
            child: amountCard(
              l10n.introDemoExpenseLabel,
              l10n.introDemoExpenseAmount,
              c.text,
            ),
          ),
          Positioned(
            right: 8,
            top: 18,
            child: pill(l10n.introDemoFoodBudget, c.statusWarn),
          ),
          Positioned(
            left: 22,
            bottom: 30,
            child: pill(l10n.introDemoRemaining, c.spark),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

// ---------------------------------------------------------------- Page 2

class _Understand extends StatelessWidget {
  const _Understand();

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    Widget budget(
      String label,
      String status,
      Color statusColor,
      double ratio,
      PdgBudgetStatus state,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(label, style: t.text(PdgTextSize.s13, weight: 500)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                status,
                textAlign: TextAlign.end,
                style: t.text(PdgTextSize.s13, color: statusColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        PdgBudgetBar(ratio: ratio, status: state, height: 6),
      ],
    );
    return _Card(
      width: 310,
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MiniSegmented(
            labels: [l10n.introDemoWeek, l10n.introDemoMonth],
            selected: 1,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.introDemoRemainingLabel.toUpperCase(),
                      style: t.overline,
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${l10n.introDemoRemainingAmount} ',
                            style: t.display(
                              PdgDisplaySize.s26,
                              weight: 600,
                              tabular: true,
                            ),
                          ),
                          TextSpan(
                            text: 'FCFA',
                            style: t.text(PdgTextSize.s13, color: c.text3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox.square(
                dimension: 56,
                child: CustomPaint(
                  painter: _RingPainter(
                    ratio: 0.63,
                    color: c.statusOk,
                    track: c.track,
                  ),
                  child: Center(
                    child: Text(
                      l10n.introDemoRingPercent,
                      style: t.display(
                        PdgDisplaySize.s13,
                        weight: 600,
                        tabular: true,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, (flex, color)) in [
                    (44, c.category(PdgCategoryColor.orange)),
                    (16, c.category(PdgCategoryColor.pink)),
                    (13, c.category(PdgCategoryColor.teal)),
                    (10, c.category(PdgCategoryColor.blue)),
                    (17, c.categoryRest),
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: flex,
                      child: ColoredBox(color: color),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          budget(
            l10n.introDemoTransport,
            l10n.introDemoTransportStatus,
            c.text2,
            0.48,
            PdgBudgetStatus.ok,
          ),
          const SizedBox(height: 14),
          budget(
            l10n.introDemoFood,
            l10n.introDemoFoodStatus,
            c.statusWarn,
            0.82,
            PdgBudgetStatus.warn,
          ),
          const SizedBox(height: 14),
          budget(
            l10n.introDemoLeisure,
            l10n.introDemoLeisureStatus,
            c.statusOver,
            1.13,
            PdgBudgetStatus.over,
          ),
        ],
      ),
    );
  }
}

/// Sélecteur segmenté inerte de l'illustration : piste `surface2`, hauteur
/// 28, texte 12.
class _MiniSegmented extends StatelessWidget {
  const _MiniSegmented({required this.labels, required this.selected});

  final List<String> labels;
  final int selected;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 28,
                alignment: Alignment.center,
                decoration: i == selected
                    ? BoxDecoration(
                        color: c.segOn,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: c.segOnShadow,
                      )
                    : null,
                child: Text(
                  label,
                  style: t.text(
                    PdgTextSize.s12,
                    weight: i == selected ? 600 : 500,
                    color: i == selected ? c.segOnFg : c.text3,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Anneau conique de 56 dp, épaisseur 6 (`inset: 6px`).
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.ratio,
    required this.color,
    required this.track,
  });

  final double ratio;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const thickness = 6.0;
    final rect = (Offset.zero & size).deflate(thickness / 2);
    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    canvas.drawArc(rect, 0, 2 * math.pi, false, stroke(track));
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * ratio,
      false,
      stroke(color),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.ratio != ratio || old.color != color || old.track != track;
}

// ---------------------------------------------------------------- Page 3

class _Record extends StatelessWidget {
  const _Record();

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final sentence = t.text(PdgTextSize.s20, weight: 500, height: 1.4);
    InlineSpan entity(String text) => WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: c.chipBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text, style: sentence.copyWith(color: c.chipFg)),
      ),
    );
    return SizedBox(
      width: 310,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Card(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Blink(child: _Dot(color: c.statusOver)),
                    const SizedBox(width: 8),
                    Text(
                      l10n.introDemoListening,
                      style: t.text(
                        PdgTextSize.s13,
                        weight: 600,
                        color: c.text2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    style: sentence,
                    children: [
                      TextSpan(text: '${l10n.introDemoSentenceStart} '),
                      entity(l10n.introDemoSentenceAmount),
                      TextSpan(text: ' ${l10n.introDemoSentenceMiddle} '),
                      entity(l10n.introDemoSentenceItem),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(child: _Wave()),
                    const SizedBox(width: 12),
                    _RecordButton(color: c.primary),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                PdgCategoryBadge(
                  icon: PdgCategoryIcon.food,
                  color: c.category(PdgCategoryColor.orange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.introDemoRowTitle,
                        style: t.text(PdgTextSize.s14, weight: 500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.introDemoRowSubtitle,
                        style: t.text(PdgTextSize.s12, color: c.text3),
                      ),
                    ],
                  ),
                ),
                Text(
                  l10n.introDemoRowAmount,
                  style: t.display(
                    PdgDisplaySize.s16,
                    weight: 600,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              children: [
                PdgIcon(
                  PdgUiIcon.check,
                  size: 15,
                  color: c.income,
                  strokeWidth: 2.4,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.introDemoConfirm,
                    style: t.text(PdgTextSize.s13, color: c.text3),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: c.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PdgIcon(PdgUiIcon.keyboard, size: 14, color: c.text2),
                      const SizedBox(width: 6),
                      Text(
                        l10n.introDemoKeyboard,
                        style: t.text(
                          PdgTextSize.s12,
                          weight: 500,
                          color: c.text2,
                        ),
                      ),
                    ],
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

/// Point d'enregistrement qui clignote (`pdg-blink`, 1,2 s par paliers).
class _Blink extends StatefulWidget {
  const _Blink({required this.child});

  final Widget child;

  @override
  State<_Blink> createState() => _BlinkState();
}

class _BlinkState extends State<_Blink> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) =>
        Opacity(opacity: _controller.value < 0.5 ? 1 : 0.25, child: child),
    child: widget.child,
  );
}

/// Onde de 16 barres (`pdg-wave`, 0,9 s, décalages du prototype).
class _Wave extends StatefulWidget {
  const _Wave();

  @override
  State<_Wave> createState() => _WaveState();
}

class _WaveState extends State<_Wave> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.pdg.accent;
    return SizedBox(
      height: 32,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          children: [
            for (var i = 0; i < 16; i++) ...[
              if (i > 0) const SizedBox(width: 3),
              () {
                final height = 6.0 + (i * 37 + 11) % 18;
                final phase = (_controller.value + ((i * 97) % 900) / 900) % 1;
                // 0,3 → 1 → 0,3, en douceur.
                final scale =
                    0.3 + 0.7 * (0.5 - 0.5 * math.cos(2 * math.pi * phase));
                return Container(
                  width: 3,
                  height: height * scale,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }(),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bouton micro de 48 dp, `primary`, avec l'onde de pulsation (`pdg-rec`).
class _RecordButton extends StatefulWidget {
  const _RecordButton({required this.color});

  final Color color;

  @override
  State<_RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<_RecordButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final p = Curves.easeOut.transform(_controller.value);
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.45 * (1 - p)),
              spreadRadius: 18 * p,
            ),
          ],
        ),
        child: child,
      );
    },
    child: const Center(
      child: PdgIcon(PdgUiIcon.mic, size: 22, color: PdgBrand.white),
    ),
  );
}
