import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';
import 'pdg_shake.dart';

/// Points du code d'accès du prototype : [length] points de 16 (4 ou 6),
/// écart de 18 (4 chiffres) ou 14 (6), bordure de 2 ; vide `line2`, rempli
/// `text` ; en erreur (aucun chiffre saisi), bordure `statusOver`. Secousse
/// quand [errorCount] change.
class PdgPinDots extends StatelessWidget {
  const PdgPinDots({
    super.key,
    required this.length,
    required this.filled,
    this.error = false,
    this.errorCount = 0,
    required this.semanticLabel,
  }) : assert(length == 4 || length == 6),
       assert(filled >= 0 && filled <= length);

  final int length;
  final int filled;
  final bool error;
  final int errorCount;

  /// Nom du champ (« Code d'accès »).
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final showError = error && filled == 0;
    return Semantics(
      label: semanticLabel,
      value: AppLocalizations.of(context).pinProgress(filled, length),
      child: PdgShake(
        trigger: errorCount,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < length; i++) ...[
              if (i > 0) SizedBox(width: length == 6 ? 14 : 18),
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < filled ? c.text : c.text.withValues(alpha: 0),
                  border: Border.all(
                    width: 2,
                    color: showError
                        ? c.statusOver
                        : (i < filled ? c.text : c.line2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Touche biométrique du pavé de déverrouillage (en bas à gauche).
class PdgPinBiometric {
  const PdgPinBiometric({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  /// [PdgUiIcon.faceId] ou [PdgUiIcon.fingerprint].
  final PdgUiIcon icon;

  /// « Déverrouiller avec Face ID » / « … avec l'empreinte ».
  final String label;
  final VoidCallback onPressed;
}

/// Pavé du code d'accès du prototype (`.pkey`) : 3 colonnes de 72, écart de
/// 16 (lignes) × 28 (colonnes) ; touches rondes de 72, `surface` et ombre de
/// carte, chiffres Space Grotesk 28/500. En bas : la touche biométrique
/// (icône `accent` de 28, trait 1,8) ou un emplacement vide, 0, et
/// l'effacement (icône de 26) ; ces touches n'ont ni fond ni ombre.
class PdgPinPad extends StatelessWidget {
  const PdgPinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.biometric,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final PdgPinBiometric? biometric;

  /// Faux pendant un blocage après trop d'essais : pavé grisé
  /// ([PdgState.disabledOpacity]) et inactif.
  final bool enabled;

  static const double _key = 72;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final erase = AppLocalizations.of(context).keyErase;

    Widget digit(String d) => PdgPressable(
      onPressed: () => onDigit(d),
      semanticLabel: d,
      child: Container(
        width: _key,
        height: _key,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          boxShadow: c.cardShadow,
        ),
        child: Text(d, style: t.pinKey),
      ),
    );

    Widget ghost({
      required Widget child,
      required String label,
      required VoidCallback onPressed,
    }) => PdgPressable(
      onPressed: onPressed,
      semanticLabel: label,
      child: SizedBox(
        width: _key,
        height: _key,
        child: Center(child: child),
      ),
    );

    final bio = biometric;
    final bottomLeft = bio == null
        ? const SizedBox(width: _key, height: _key)
        : ghost(
            label: bio.label,
            onPressed: bio.onPressed,
            child: PdgIcon(
              bio.icon,
              size: 28,
              color: c.accent,
              strokeWidth: 1.8,
            ),
          );
    final back = ghost(
      label: erase,
      onPressed: onBackspace,
      child: PdgIcon(PdgUiIcon.backspace, size: 26, color: c.text),
    );

    final rows = [
      [digit('1'), digit('2'), digit('3')],
      [digit('4'), digit('5'), digit('6')],
      [digit('7'), digit('8'), digit('9')],
      [bottomLeft, digit('0'), back],
    ];
    final pad = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (j, k) in row.indexed) ...[
                if (j > 0) const SizedBox(width: 28),
                k,
              ],
            ],
          ),
        ],
      ],
    );
    if (enabled) return pad;
    return IgnorePointer(
      child: Opacity(opacity: PdgState.disabledOpacity, child: pad),
    );
  }
}
