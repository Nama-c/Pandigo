import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/time/time_providers.dart';
import '../../../core/widgets/pdg_widgets.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import '../domain/transaction_providers.dart';

/// Transactions dans la corbeille, les plus récemment supprimées d'abord
/// (supprimées depuis moins de 30 jours, D-28).
final trashProvider = StreamProvider<List<Transaction>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .watchTrash(now: ref.watch(clockProvider).now()),
);

/// Confirmation de mise à la corbeille (D-27) : pastille corbeille corail,
/// « Supprimer « {titre} » ? », rappel de la transaction sur `surface2`
/// (catégorie, date, heure et montant), texte, « Mettre à la corbeille » sur
/// fond corail et « Annuler ». `true` si l'utilisateur confirme.
Future<bool?> showDeleteTransactionSheet(
  BuildContext context, {
  required String title,
  required String meta,
  required String amount,
  required FlowType type,
}) => showPdgSheet<bool>(
  context,
  builder: (context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    return _ConfirmSheet(
      icon: PdgUiIcon.trash,
      title: l10n.deleteTitle(title),
      body: l10n.deleteBody,
      confirm: l10n.deleteConfirm,
      summary: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.surface2,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(child: Text(meta, style: t.subtle)),
            const SizedBox(width: 12),
            Text(
              amount,
              style: t.display(
                PdgDisplaySize.s15,
                weight: 600,
                tabular: true,
                color: type == FlowType.income ? c.income : c.text,
              ),
            ),
          ],
        ),
      ),
    );
  },
);

/// Confirmation « Vider la corbeille » (D-27) : pastille d'alerte corail,
/// texte selon le nombre, « Supprimer définitivement » et « Annuler ».
/// [mixed] : la corbeille contient aussi des budgets (D-64).
Future<bool?> showEmptyTrashSheet(
  BuildContext context, {
  required int count,
  bool mixed = false,
}) => showPdgSheet<bool>(
  context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    return _ConfirmSheet(
      icon: PdgUiIcon.alertTriangle,
      title: l10n.emptyTrashTitle,
      body: mixed
          ? l10n.emptyTrashBodyMixed(count)
          : l10n.emptyTrashBody(count),
      confirm: l10n.emptyTrashConfirm,
    );
  },
);

/// Feuille d'alerte du prototype (`role="alertdialog"`) : marges 10 / 20 /
/// 30, écart de 14, pastille de 48 (rayon 16) `statusOverBg` / `statusOver`,
/// titre 20/600, texte 14 interligne 1,5 `text2`, boutons séparés de 4.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.icon,
    required this.title,
    required this.body,
    required this.confirm,
    this.summary,
  });

  final PdgUiIcon icon;
  final String title;
  final String body;
  final String confirm;
  final Widget? summary;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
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
              color: c.statusOverBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: PdgIcon(icon, size: 22, color: c.statusOver),
          ),
        ),
        Semantics(
          header: true,
          child: Text(title, style: t.display(PdgDisplaySize.s20, weight: 600)),
        ),
        ?summary,
        Text(body, style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2)),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                variant: PdgButtonVariant.destructive,
                label: confirm,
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
  }
}
