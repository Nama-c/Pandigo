import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_card.dart';
import 'pdg_pressable.dart';

/// Option d'une [PdgRadioList].
class PdgRadioOption<T> {
  const PdgRadioOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

/// Liste à choix unique du prototype (devise, délai de verrouillage) : carte
/// à marges horizontales de 16, lignes de 60 dp min. séparées par `line`,
/// libellé 15/500, sous-libellé 13 `text3` ; anneau de 22 (bordure 2,
/// `line2` ou `primary`) et point de 10 `primary` pour l'option choisie.
class PdgRadioList<T> extends StatelessWidget {
  const PdgRadioList({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticLabel,
  });

  final List<PdgRadioOption<T>> options;
  final T? selected;
  final ValueChanged<T>? onChanged;

  /// Nom du groupe (par exemple « Devise »).
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final callback = onChanged;
    return Semantics(
      label: semanticLabel,
      container: true,
      explicitChildNodes: true,
      child: PdgCard(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (final (i, o) in options.indexed)
              PdgPressable(
                onPressed: callback == null ? null : () => callback(o.value),
                button: false,
                selected: o.value == selected,
                inMutuallyExclusiveGroup: true,
                semanticLabel: [o.label, ?o.subtitle].join(', '),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  decoration: i == 0
                      ? null
                      : BoxDecoration(
                          border: Border(top: BorderSide(color: c.line)),
                        ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.label, style: t.body),
                            if (o.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(o.subtitle!, style: t.subtle),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      PdgRadioMark(selected: o.value == selected),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Marque radio seule : anneau de 22, point de 10.
class PdgRadioMark extends StatelessWidget {
  const PdgRadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return AnimatedContainer(
      duration: PdgMotion.toggle,
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? c.primary : c.line2, width: 2),
      ),
      child: AnimatedContainer(
        duration: PdgMotion.toggle,
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? c.primary : c.primary.withValues(alpha: 0),
        ),
      ),
    );
  }
}
