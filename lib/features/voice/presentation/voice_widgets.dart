import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/voice_parser.dart';

/// Onde de E10 (prototype `.wv`) : 28 barres de 3 dp espacées de 4, `accent`.
/// Au repos, aplatie (12 %) et estompée ; pendant l'écoute, chaque barre
/// oscille en 0,9 s, décalée, amplifiée par le niveau sonore.
class VoiceWave extends StatefulWidget {
  const VoiceWave({required this.active, required this.level, super.key});

  final bool active;
  final ValueListenable<double> level;

  @override
  State<VoiceWave> createState() => _VoiceWaveState();
}

class _VoiceWaveState extends State<VoiceWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(VoiceWave old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!widget.active) {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return ExcludeSemantics(
      child: SizedBox(
        height: 44,
        child: AnimatedBuilder(
          animation: Listenable.merge([_wave, widget.level]),
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 28; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                _bar(c, i),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(PdgColors c, int i) {
    final height = 10.0 + ((i * 37 + 11) % 27);
    double scale;
    if (widget.active) {
      final phase = (_wave.value + ((i * 97) % 900) / 900) % 1;
      final wave = 0.3 + 0.7 * (0.5 - 0.5 * math.cos(2 * math.pi * phase));
      scale = wave * (0.45 + 0.55 * widget.level.value);
    } else {
      scale = 0.12;
    }
    return Opacity(
      opacity: widget.active ? 1 : 0.45,
      child: Container(
        width: 3,
        height: math.max(2, height * scale),
        decoration: BoxDecoration(
          color: c.accent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

enum VoiceButtonKind { mic, stop, busy }

/// Bouton central de 76 dp : micro (`primary`), stop (carré, halo pulsé de
/// 0 à 18 dp en 1,2 s) ou indicateur d'activité sur `surface`.
class VoiceButton extends StatefulWidget {
  const VoiceButton({
    required this.kind,
    required this.semanticLabel,
    this.onPressed,
    super.key,
  });

  final VoiceButtonKind kind;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _halo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(VoiceButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.kind == VoiceButtonKind.stop) {
      if (!_halo.isAnimating) _halo.repeat();
    } else {
      _halo
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _halo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    if (widget.kind == VoiceButtonKind.busy) {
      return Semantics(
        label: widget.semanticLabel,
        child: Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
          child: const PdgSpinner(size: 22),
        ),
      );
    }
    return PdgPressable(
      onPressed: widget.onPressed,
      semanticLabel: widget.semanticLabel,
      child: AnimatedBuilder(
        animation: _halo,
        builder: (context, child) => Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.primary,
            shape: BoxShape.circle,
            boxShadow: [
              if (widget.kind == VoiceButtonKind.stop)
                BoxShadow(
                  color: c.primary.withValues(alpha: 0.45 * (1 - _halo.value)),
                  spreadRadius: 18 * _halo.value,
                ),
            ],
          ),
          child: child,
        ),
        child: widget.kind == VoiceButtonKind.mic
            ? PdgIcon(PdgUiIcon.mic, size: 30, color: c.onPrimary)
            : Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: c.onPrimary,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
      ),
    );
  }
}

/// Transcription de E10 : texte de [size] ; passages compris ([spans])
/// surlignés en `chipBg` / `chipFg` (prototype `.ent`) ; pendant l'écoute,
/// le dernier mot, provisoire, est grisé.
class VoiceTranscript extends StatelessWidget {
  const VoiceTranscript({
    required this.text,
    this.spans = const [],
    this.size = 26,
    this.provisionalLast = false,
    this.color,
    super.key,
  });

  final String text;
  final List<VoiceSpan> spans;
  final double size;
  final bool provisionalLast;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final base = t
        .text(
          switch (size) {
            >= 26 => PdgTextSize.s26,
            >= 22 => PdgTextSize.s22,
            >= 16 => PdgTextSize.s16,
            _ => PdgTextSize.s15,
          },
          weight: size >= 22 ? 500 : 400,
          height: size >= 22 ? 1.35 : 1.45,
          color: color ?? c.text,
        )
        .copyWith(letterSpacing: size >= 22 ? -0.01 * size : null);
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final span in spans) {
      if (span.start < cursor || span.end > text.length) continue;
      if (span.start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, span.start)));
      }
      children.add(
        TextSpan(
          text: text.substring(span.start, span.end),
          style: TextStyle(color: c.chipFg, backgroundColor: c.chipBg),
        ),
      );
      cursor = span.end;
    }
    var rest = text.substring(cursor);
    if (provisionalLast && spans.isEmpty) {
      final cut = rest.trimRight().lastIndexOf(' ');
      if (cut > 0) {
        children
          ..add(TextSpan(text: rest.substring(0, cut + 1)))
          ..add(
            TextSpan(
              text: rest.substring(cut + 1),
              style: TextStyle(color: c.text3),
            ),
          );
        rest = '';
      } else if (rest.isNotEmpty) {
        children.add(
          TextSpan(
            text: rest,
            style: TextStyle(color: c.text3),
          ),
        );
        rest = '';
      }
    }
    if (rest.isNotEmpty) children.add(TextSpan(text: rest));
    return Semantics(
      liveRegion: true,
      child: Text.rich(TextSpan(style: base, children: children)),
    );
  }
}
