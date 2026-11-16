import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Zone pressable du design system : retour au toucher par l'opacité
/// ([PdgState.pressedOpacity]), sans ondulation (ADR-0016).
///
/// Désactivée quand [onPressed] est null : opacité [PdgState.disabledOpacity]
/// si [dimWhenDisabled], et `Semantics(enabled: false)`.
class PdgPressable extends StatefulWidget {
  const PdgPressable({
    super.key,
    required this.onPressed,
    required this.child,
    this.semanticLabel,
    this.button = true,
    this.toggled,
    this.selected,
    this.inMutuallyExclusiveGroup = false,
    this.dimWhenDisabled = true,
  });

  final VoidCallback? onPressed;
  final Widget child;

  /// Libellé lu par les lecteurs d'écran ; à défaut, celui des descendants.
  final String? semanticLabel;
  final bool button;
  final bool? toggled;
  final bool? selected;
  final bool inMutuallyExclusiveGroup;
  final bool dimWhenDisabled;

  @override
  State<PdgPressable> createState() => _PdgPressableState();
}

class _PdgPressableState extends State<PdgPressable> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final opacity = !_enabled
        ? (widget.dimWhenDisabled ? PdgState.disabledOpacity : 1.0)
        : (_pressed ? PdgState.pressedOpacity : 1.0);
    return Semantics(
      button: widget.button,
      enabled: _enabled,
      toggled: widget.toggled,
      selected: widget.selected,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
      label: widget.semanticLabel,
      onTap: widget.onPressed,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        excludeFromSemantics: true,
        child: Opacity(opacity: opacity, child: widget.child),
      ),
    );
  }
}
