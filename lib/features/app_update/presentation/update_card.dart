import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/platform/platform_channel.dart';
import '../../../core/platform/system_screen_guard.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../domain/app_update.dart';
import '../domain/app_update_providers.dart';

/// Carte « Nouvelle version » du tableau de bord (E05, D-70), au-dessus de
/// la carte principale, quand l'option est activée et qu'une version plus
/// récente est publiée. « Plus tard » écarte cette version ; « Télécharger »
/// ouvre la page de téléchargement dans le navigateur. Pose son propre écart.
class UpdateNoticeCard extends ConsumerWidget {
  const UpdateNoticeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(availableUpdateProvider);
    final current = ref.watch(currentAppVersionProvider).value;
    if (version == null || current == null) return const SizedBox.shrink();
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final body = l10n.updateCardBody('$version', '$current');

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        container: true,
        label: '${l10n.updateCardTitle}. $body',
        child: PdgCard(
          border: Border.all(color: c.chipBg),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PdgIcon(PdgUiIcon.download, size: 18, color: c.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.updateCardTitle.toUpperCase(),
                      style: t.overline.copyWith(color: c.chipFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(body, style: t.text(PdgTextSize.s15, weight: 500)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: PdgButton(
                      variant: PdgButtonVariant.secondary,
                      height: 44,
                      label: l10n.updateLater,
                      onPressed: () => ref
                          .read(appUpdateRepositoryProvider)
                          .dismiss(version),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PdgButton(
                      height: 44,
                      label: l10n.updateDownload,
                      onPressed: () async {
                        // Le navigateur est un écran du système : il ne
                        // verrouille pas Pandigo.
                        final opened = await ref
                            .read(systemScreenGuardProvider)
                            .run(
                              () => PandigoPlatform.openUrl(appDownloadPage),
                            );
                        if (!opened && context.mounted) {
                          PdgToast.show(
                            context,
                            l10n.updateOpenFailed,
                            tone: PdgToastTone.neutral,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
