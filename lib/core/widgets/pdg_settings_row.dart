import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';
import 'pdg_switch.dart';

/// Ligne de réglage du prototype (`.srow`) : hauteur min. 54, libellé 15
/// `text`, sous-libellé 13 `text3` (écart de 2), séparateur `line` facultatif.
///
/// À droite : une valeur (14 `text3`) suivie d'un chevron, un chevron seul, ou
/// un interrupteur ([PdgSettingsRow.toggle], la ligne entière bascule).
/// Désactivée quand [onPressed] est null (opacité 0,45 du prototype).
class PdgSettingsRow extends StatelessWidget {
  const PdgSettingsRow({
    super.key,
    required this.label,
    required this.onPressed,
    this.subtitle,
    this.value,
    this.chevron = true,
    this.divider = true,
    this.minHeight = 54,
    this.trailingIcon,
    this.destructive = false,
  }) : toggleValue = null,
       info = false;

  /// Ligne d'information, sans action ni grisé (« Devise · FCFA (XOF) »).
  const PdgSettingsRow.info({
    super.key,
    required this.label,
    this.subtitle,
    this.value,
    this.divider = true,
    this.minHeight = 54,
  }) : toggleValue = null,
       info = true,
       destructive = false,
       chevron = false,
       trailingIcon = null,
       onPressed = null;

  PdgSettingsRow.toggle({
    super.key,
    required this.label,
    required bool value,
    required ValueChanged<bool>? onChanged,
    this.subtitle,
    this.divider = true,
    this.minHeight = 54,
  }) : toggleValue = value,
       info = false,
       destructive = false,
       trailingIcon = null,
       value = null,
       chevron = false,
       onPressed = onChanged == null ? null : _Toggle(onChanged, value).call;

  final String label;
  final String? subtitle;

  /// Valeur affichée à droite (par exemple « 1 minute »).
  final String? value;
  final bool chevron;
  final bool divider;
  final double minHeight;
  final VoidCallback? onPressed;
  final bool? toggleValue;
  final bool info;

  /// Icône d'action à droite, en `accent`, à la place du chevron
  /// (« Importer des transactions »).
  final PdgUiIcon? trailingIcon;

  /// Action destructive (« Effacer toutes les données ») : libellé en
  /// `statusOverText`.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final toggle = toggleValue;
    return PdgPressable(
      onPressed: onPressed,
      toggled: toggle,
      button: toggle == null && !info,
      dimWhenDisabled: !info,
      semanticLabel: [label, ?subtitle, ?value].join(', '),
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        // Le prototype n'a pas de marge (`padding: 0`) : ses textes tiennent
        // toujours en 54 dp. 8 dp gardent cette hauteur et laissent de l'air
        // à un sous-libellé qui passe à la ligne.
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: divider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.text(
                      PdgTextSize.s15,
                      color: destructive ? c.statusOverText : null,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: t.subtle),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (toggle != null)
              PdgSwitchTrack(value: toggle)
            else if (trailingIcon != null)
              PdgIcon(trailingIcon!, size: 18, color: c.accent)
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value != null)
                    Text(
                      value!,
                      style: t.text(PdgTextSize.s14, color: c.text3),
                    ),
                  if (value != null && chevron) const SizedBox(width: 6),
                  if (chevron)
                    PdgIcon(
                      PdgUiIcon.chevronRight,
                      size: 16,
                      color: c.text4,
                      strokeWidth: 2.4,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Toggle {
  const _Toggle(this.onChanged, this.value);

  final ValueChanged<bool> onChanged;
  final bool value;

  void call() => onChanged(!value);
}
