import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_pressable.dart';

/// Interrupteur du prototype (`.sw`) : 46 × 28, rayon 14, `primary` activé,
/// `line2` désactivé ; pastille blanche de 22 avec ombre, à 3 ou 21 dp du bord.
///
/// Zone tactile d'au moins 44 dp de haut. Dans une ligne de réglage, préférer
/// rendre la ligne entière pressable ([PdgSettingsRow.toggle]).
class PdgSwitch extends StatelessWidget {
  const PdgSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final callback = onChanged;
    return PdgPressable(
      onPressed: callback == null ? null : () => callback(!value),
      toggled: value,
      button: false,
      semanticLabel: semanticLabel,
      child: SizedBox(
        height: PdgSize.touchMin,
        child: Center(widthFactor: 1, child: PdgSwitchTrack(value: value)),
      ),
    );
  }
}

/// Partie visuelle de l'interrupteur, sans interaction.
class PdgSwitchTrack extends StatelessWidget {
  const PdgSwitchTrack({super.key, required this.value});

  final bool value;

  static const double width = 46;
  static const double height = 28;
  static const double _thumb = 22;
  static const double _inset = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return AnimatedContainer(
      duration: PdgMotion.toggle,
      curve: PdgMotion.toggleCurve,
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: value ? c.primary : c.line2,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: PdgMotion.toggle,
            curve: PdgMotion.toggleCurve,
            top: _inset,
            left: value ? width - _thumb - _inset : _inset,
            child: Container(
              width: _thumb,
              height: _thumb,
              decoration: BoxDecoration(
                color: PdgBrand.white,
                shape: BoxShape.circle,
                boxShadow: c.switchThumbShadow,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
