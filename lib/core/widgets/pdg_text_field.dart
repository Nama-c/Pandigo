import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/pandigo_theme.dart';

/// Champ texte du prototype (`.field`) : hauteur 50, rayon 14, `surface`,
/// bordure 1 `line2`, `primary` au focus, `statusOver` en erreur ; texte 15
/// (16 pour [large]) ; indication `text4` ; erreur 13 `statusOverText` sous le
/// champ (écart de 8). [label] facultatif au-dessus, en surtitre.
///
/// Le `TextField` Flutter ne sert qu'au moteur d'édition : aucune décoration
/// Material n'est visible.
///
/// Un toucher hors du champ le quitte et ferme le clavier : le pavé numérique
/// d'iOS n'a pas de touche de validation.
class PdgTextField extends StatefulWidget {
  const PdgTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.enabled = true,
    this.autofocus = false,
    this.large = false,
    this.filled = false,
    this.height,
    this.semanticLabel,
    this.amount = false,
    this.suffix,
    this.counter,
    this.obscureText = false,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Surtitre au-dessus du champ (« Nom »).
  final String? label;
  final String? hint;

  /// Message d'erreur ; non null = état d'erreur.
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;

  /// Longueur maximale, sans compteur visible.
  final int? maxLength;
  final bool enabled;
  final bool autofocus;

  /// Texte masqué (phrase secrète de la sauvegarde) ; ni correction ni
  /// suggestions du clavier.
  final bool obscureText;

  /// Variante 52 dp et texte 16 (nom de catégorie).
  final bool large;

  /// Variante `surface2` sans bordure (écran de vérification).
  final bool filled;
  final double? height;

  /// Champ de montant (`.field num` de E03 et E13) : Space Grotesk 26/600 à
  /// chiffres tabulaires, hauteur 60.
  final bool amount;

  /// Suffixe fixe à droite, 15 `text3` (« FCFA »), à 16 dp du bord.
  final String? suffix;

  /// Libellé d'accessibilité quand [label] est absent.
  final String? semanticLabel;

  /// Compteur sous le champ, à droite, 12 `text4` (« 6/24 », E17), sur la
  /// ligne de l'erreur.
  final String? counter;

  @override
  State<PdgTextField> createState() => _PdgTextFieldState();
}

class _PdgTextFieldState extends State<PdgTextField> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(PdgTextField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final hasError = widget.errorText != null;
    final borderColor = hasError
        ? c.statusOver
        : _focus.hasFocus
        ? c.primary
        : (widget.filled ? c.surface2.withValues(alpha: 0) : c.line2);
    // letterSpacing explicite : sinon TextField hérite des 0,5 du thème
    // Material (bodyLarge).
    final color = widget.enabled ? c.text : c.text2;
    final textStyle =
        (widget.amount
                ? t.display(
                    PdgDisplaySize.s26,
                    weight: 600,
                    tabular: true,
                    color: color,
                  )
                : t.text(
                    widget.large ? PdgTextSize.s16 : PdgTextSize.s15,
                    color: color,
                  ))
            .copyWith(letterSpacing: 0);

    final field = AnimatedContainer(
      duration: PdgMotion.toggle,
      height:
          widget.height ??
          (widget.amount ? 60 : (widget.large ? 52 : PdgSize.fieldHeight)),
      padding: EdgeInsets.only(
        left: 14,
        right: widget.suffix == null ? 14 : 16,
      ),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: widget.filled ? c.surface2 : c.surface,
        borderRadius: PdgRadius.control,
        border: Border.all(color: borderColor),
      ),
      // Material transparent : requis par TextField, sans aucun rendu visible.
      child: Material(
        type: MaterialType.transparency,
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          onTapOutside: (_) => _focus.unfocus(),
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          obscureText: widget.obscureText,
          autocorrect: !widget.obscureText,
          enableSuggestions: !widget.obscureText,
          inputFormatters: [
            ...?widget.inputFormatters,
            if (widget.maxLength != null)
              LengthLimitingTextInputFormatter(widget.maxLength),
          ],
          style: textStyle,
          cursorColor: c.text,
          decoration: InputDecoration.collapsed(
            hintText: widget.hint,
            hintStyle: textStyle.copyWith(color: c.text4),
          ),
        ),
      ),
    );
    final suffix = widget.suffix;
    final fieldWithSuffix = suffix == null
        ? field
        : Stack(
            alignment: Alignment.centerRight,
            children: [
              field,
              Positioned(
                right: 16,
                child: ExcludeSemantics(
                  child: Text(
                    suffix,
                    style: t.text(PdgTextSize.s15, color: c.text3),
                  ),
                ),
              ),
            ],
          );

    return Semantics(
      label: widget.label ?? widget.semanticLabel,
      textField: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.label != null) ...[
            ExcludeSemantics(
              child: Text(widget.label!.toUpperCase(), style: t.overline),
            ),
            const SizedBox(height: 8),
          ],
          fieldWithSuffix,
          if (widget.counter != null) ...[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: hasError
                        ? Semantics(
                            liveRegion: true,
                            child: Text(
                              widget.errorText!,
                              style: t.text(
                                PdgTextSize.s13,
                                height: 1.4,
                                color: c.statusOverText,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 12),
                  ExcludeSemantics(
                    child: Text(
                      widget.counter!,
                      style: t.text(PdgTextSize.s12, color: c.text4),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (hasError) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                widget.errorText!,
                style: t.text(PdgTextSize.s13, color: c.statusOverText),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
