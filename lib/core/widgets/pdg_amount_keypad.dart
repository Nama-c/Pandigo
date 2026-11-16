import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// Pavé de saisie du montant du prototype (`.key`) : 3 colonnes, écart de 8,
/// touches de 52, rayon 14, `surface` et ombre de carte ; chiffres Space
/// Grotesk 24/500 (« 000 » en 20) ; touche d'effacement avec l'icône de 24
/// en `text2`.
///
/// Le pavé ne fait qu'émettre les touches : la règle de saisie (9 chiffres au
/// plus, pas de zéro en tête) appartient à l'écran de saisie.
class PdgAmountKeypad extends StatelessWidget {
  const PdgAmountKeypad({
    super.key,
    required this.onDigits,
    required this.onBackspace,
  });

  /// « 0 » à « 9 », ou « 000 ».
  final ValueChanged<String> onDigits;
  final VoidCallback onBackspace;

  static const _keys = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '000',
    '0',
    '',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final erase = AppLocalizations.of(context).keyErase;
    Widget key(String k) {
      final isBack = k.isEmpty;
      return PdgPressable(
        onPressed: isBack ? onBackspace : () => onDigits(k),
        semanticLabel: isBack ? erase : k,
        child: Container(
          height: PdgSize.keypadKey,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: PdgRadius.control,
            boxShadow: c.cardShadow,
          ),
          child: isBack
              ? PdgIcon(PdgUiIcon.backspace, size: 24, color: c.text2)
              : Text(
                  k,
                  style: k == '000'
                      ? t.keypad.copyWith(fontSize: PdgDisplaySize.s20.value)
                      : t.keypad,
                ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < 4; row++) ...[
          if (row > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var col = 0; col < 3; col++) ...[
                if (col > 0) const SizedBox(width: 8),
                Expanded(child: key(_keys[row * 3 + col])),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
