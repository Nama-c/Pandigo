import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_pressable.dart';

/// Option d'un [PdgSegmented].
class PdgSegment<T> {
  const PdgSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// Sélecteur segmenté du prototype (`.seg`) : piste `segTrack`, rayon 12,
/// marge et écart de 4 ; segments de 36, rayon 9, 14/500 `text3` ; segment
/// actif `segOn` / `segOnFg` en 600 avec l'ombre du segment actif.
/// Transition de 200 ms.
class PdgSegmented<T> extends StatelessWidget {
  const PdgSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
    this.trackColor,
  });

  final List<PdgSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// Libellé du groupe (par exemple « Période »).
  final String? semanticLabel;

  /// Piste ; `segTrack` par défaut, `surface2` dans une carte (E15).
  final Color? trackColor;

  static const double _segmentHeight = 36;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Semantics(
      label: semanticLabel,
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: trackColor ?? c.segTrack,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            for (final (i, s) in segments.indexed) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(child: _segment(c, t, s, s.value == selected)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segment(PdgColors c, PdgTextStyles t, PdgSegment<T> s, bool active) {
    final callback = onChanged;
    return PdgPressable(
      onPressed: callback == null ? null : () => callback(s.value),
      selected: active,
      inMutuallyExclusiveGroup: true,
      semanticLabel: s.label,
      child: AnimatedContainer(
        duration: PdgMotion.segmented,
        curve: PdgMotion.segmentedCurve,
        height: _segmentHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? c.segOn : c.segOn.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(9),
          boxShadow: active ? c.segOnShadow : null,
        ),
        child: AnimatedDefaultTextStyle(
          duration: PdgMotion.segmented,
          curve: PdgMotion.segmentedCurve,
          style: t.segment.copyWith(
            color: active ? c.segOnFg : c.text3,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
          child: Text(s.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
