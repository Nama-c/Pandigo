import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Proposition de la vérification des mises à jour à la première ouverture
/// (Android, D-70) : « Activer » ou « Plus tard ». `true` si l'utilisateur
/// l'active ; l'option reste aussi dans Paramètres › Préférences.
Future<bool?> showUpdateOfferSheet(BuildContext context) => showPdgSheet<bool>(
  context,
  builder: (context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return PdgSheet(
      semanticLabel: l10n.updateOfferTitle,
      gap: 14,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 48,
            height: 48,
            margin: const EdgeInsets.only(top: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.chipBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: PdgIcon(PdgUiIcon.download, size: 22, color: c.accent),
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            l10n.updateOfferTitle,
            style: t.display(PdgDisplaySize.s20, weight: 600),
          ),
        ),
        Text(
          l10n.updateOfferBody,
          style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                label: l10n.updateOfferAccept,
                onPressed: () => navigator.pop(true),
              ),
              const SizedBox(height: 4),
              PdgButton(
                variant: PdgButtonVariant.text,
                label: l10n.updateLater,
                onPressed: () => navigator.pop(false),
              ),
            ],
          ),
        ),
      ],
    );
  },
);
