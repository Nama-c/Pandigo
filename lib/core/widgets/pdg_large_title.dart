import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Titre d'écran du prototype (`.ttl`, 32/700) avec, au-dessus, un surtitre
/// facultatif 14 `text3` (écart de 2) et, à droite, une action alignée en bas
/// (par exemple un [PdgIconButton]).
class PdgLargeTitle extends StatelessWidget {
  const PdgLargeTitle({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null) ...[
                Text(eyebrow!, style: t.text(PdgTextSize.s14, color: c.text3)),
                const SizedBox(height: 2),
              ],
              Semantics(header: true, child: Text(title, style: t.titleLarge)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}
