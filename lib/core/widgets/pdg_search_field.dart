import 'package:flutter/material.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';

/// Champ de recherche du prototype : icône loupe de 18 en `text3`, écart de
/// 10, texte 15, indication `text4`.
///
/// - Par défaut (E06, `label.card`) : hauteur 46, rayon 14, `surface`, ombre
///   de carte, marges 14.
/// - [filled] (E11) : hauteur 44, rayon 12, `surface2`, marges 12.
///
/// Un toucher hors du champ le quitte et ferme le clavier.
class PdgSearchField extends StatefulWidget {
  const PdgSearchField({
    super.key,
    required this.hint,
    required this.semanticLabel,
    this.controller,
    this.onChanged,
    this.filled = false,
  });

  final String hint;
  final String semanticLabel;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final bool filled;

  @override
  State<PdgSearchField> createState() => _PdgSearchFieldState();
}

class _PdgSearchFieldState extends State<PdgSearchField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final style = t
        .text(PdgTextSize.s15, color: c.text)
        .copyWith(letterSpacing: 0);
    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: Container(
        height: widget.filled ? 44 : 46,
        padding: EdgeInsets.symmetric(horizontal: widget.filled ? 12 : 14),
        decoration: BoxDecoration(
          color: widget.filled ? c.surface2 : c.surface,
          borderRadius: BorderRadius.circular(widget.filled ? 12 : 14),
          boxShadow: widget.filled ? null : c.cardShadow,
        ),
        child: Row(
          children: [
            PdgIcon(PdgUiIcon.search, size: 18, color: c.text3),
            const SizedBox(width: 10),
            Expanded(
              // Material transparent : requis par TextField, sans rendu.
              child: Material(
                type: MaterialType.transparency,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  onChanged: widget.onChanged,
                  onTapOutside: (_) => _focus.unfocus(),
                  textInputAction: TextInputAction.search,
                  style: style,
                  cursorColor: c.text,
                  decoration: InputDecoration.collapsed(
                    hintText: widget.hint,
                    hintStyle: style.copyWith(color: c.text4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
