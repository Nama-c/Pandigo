import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Mode de saisie choisi dans la feuille « Nouvelle transaction » (E08).
enum EntryMode { voice, manual }

/// Ouvre la feuille E08 ; `null` si elle est fermée (voile, « Annuler »).
///
/// Les deux modes coexistent, la voix n'est jamais imposée **[V]**. Avant
/// l'étape de la saisie vocale, « Dicter » est désactivée (D-25).
Future<EntryMode?> showEntrySheet(
  BuildContext context, {
  bool voiceAvailable = false,
}) => showPdgSheet<EntryMode>(
  context,
  builder: (context) => _EntrySheet(voiceAvailable: voiceAvailable),
);

class _EntrySheet extends StatelessWidget {
  const _EntrySheet({required this.voiceAvailable});

  final bool voiceAvailable;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return PdgSheet(
      title: l10n.entryTitle,
      children: [
        Row(
          children: [
            Expanded(
              child: _EntryTile(
                icon: PdgUiIcon.mic,
                title: l10n.entryVoice,
                subtitle: l10n.entryVoiceHint,
                background: c.chipBg,
                subtitleColor: c.chipFg,
                badgeColor: c.primary,
                iconColor: const Color(0xFFFFFFFF),
                semanticHint: voiceAvailable
                    ? null
                    : l10n.entryVoiceUnavailable,
                onPressed: voiceAvailable
                    ? () => navigator.pop(EntryMode.voice)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _EntryTile(
                icon: PdgUiIcon.keyboard,
                title: l10n.entryManual,
                subtitle: l10n.entryManualHint,
                background: c.surface2,
                subtitleColor: c.text3,
                badgeColor: c.surface,
                iconColor: c.text,
                badgeShadow: true,
                onPressed: () => navigator.pop(EntryMode.manual),
              ),
            ),
          ],
        ),
        // `margin` du lien : l'écart de la feuille (18) le sépare des tuiles.
        PdgButton(
          variant: PdgButtonVariant.text,
          height: 44,
          label: l10n.entryCancel,
          onPressed: navigator.pop,
        ),
      ],
    );
  }
}

/// Tuile de 148 dp de E08 : rayon 16, marges 16 ; pastille de 48 en haut,
/// titre 17/600 et sous-titre 13 en bas.
class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.subtitleColor,
    required this.badgeColor,
    required this.iconColor,
    required this.onPressed,
    this.badgeShadow = false,
    this.semanticHint,
  });

  final PdgUiIcon icon;
  final String title;
  final String subtitle;
  final Color background;
  final Color subtitleColor;
  final Color badgeColor;
  final Color iconColor;
  final bool badgeShadow;
  final String? semanticHint;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final label = [title, subtitle, ?semanticHint].join(', ');
    return PdgPressable(
      onPressed: onPressed,
      semanticLabel: label,
      child: Container(
        height: 148,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
                boxShadow: badgeShadow ? c.cardShadow : null,
              ),
              child: PdgIcon(icon, size: 24, color: iconColor),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.text(PdgTextSize.s17, weight: 600, color: c.text),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: t.text(PdgTextSize.s13, color: subtitleColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
