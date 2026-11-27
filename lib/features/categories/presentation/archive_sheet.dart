import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Confirmation d'archivage (E18) : pastille d'archive sur fond ambre,
/// « Archiver « {Nom} » ? », texte construit selon les opérations et le
/// budget de la catégorie, « Archiver » et « Annuler ». `true` si
/// l'utilisateur confirme.
Future<bool?> showArchiveCategorySheet(
  BuildContext context, {
  required String name,
  required int operations,
  required bool hasBudget,
}) => showPdgSheet<bool>(
  context,
  builder: (context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final body = [
      l10n.archiveBodyStart,
      if (operations > 0) l10n.archiveBodyOperations(operations),
      if (hasBudget) l10n.archiveBodyBudget,
      l10n.archiveBodyEnd,
    ].join(' ');
    final title = l10n.archiveTitle(name);
    return PdgSheet(
      semanticLabel: title,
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
              color: c.statusWarnBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: PdgIcon(PdgUiIcon.archive, size: 22, color: c.statusWarn),
          ),
        ),
        Semantics(
          header: true,
          child: Text(title, style: t.display(PdgDisplaySize.s20, weight: 600)),
        ),
        Text(body, style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2)),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                label: l10n.archiveConfirm,
                onPressed: () => navigator.pop(true),
              ),
              const SizedBox(height: 4),
              PdgButton(
                variant: PdgButtonVariant.text,
                label: l10n.deleteCancel,
                onPressed: () => navigator.pop(false),
              ),
            ],
          ),
        ),
      ],
    );
  },
);
