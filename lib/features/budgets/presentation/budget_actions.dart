import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_widgets.dart';

/// Ce que l'utilisateur choisit pour un budget (D-62).
enum BudgetAction { edit, suspend, resume, delete }

/// Feuille d'actions d'un budget (D-62, non dessinée) : pastille de la
/// catégorie, nom et rappel de la limite, puis « Modifier la limite »,
/// « Suspendre » ou « Reprendre » avec son explication, « Supprimer » et
/// « Annuler ». Construite avec les composants existants (comme D-50).
Future<BudgetAction?> showBudgetActionsSheet(
  BuildContext context, {
  required PdgCategoryIcon icon,
  required Color color,
  required String category,
  required String summary,
  required bool suspended,
}) => showPdgSheet<BudgetAction>(
  context,
  builder: (context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return PdgSheet(
      semanticLabel: l10n.budgetActionsA11y(category),
      gap: 12,
      children: [
        Row(
          children: [
            PdgCategoryBadge(icon: icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      category,
                      style: t.display(PdgDisplaySize.s18, weight: 600),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(summary, style: t.subtle),
                ],
              ),
            ),
          ],
        ),
        Text(
          suspended
              ? l10n.budgetActionResumeHint
              : l10n.budgetActionSuspendHint,
          style: t.text(PdgTextSize.s13, height: 1.45, color: c.text3),
        ),
        const SizedBox(height: 2),
        if (!suspended)
          PdgButton(
            label: l10n.budgetActionEdit,
            onPressed: () => navigator.pop(BudgetAction.edit),
          ),
        PdgButton(
          variant: suspended
              ? PdgButtonVariant.primary
              : PdgButtonVariant.secondary,
          label: suspended ? l10n.budgetActionResume : l10n.budgetActionSuspend,
          onPressed: () => navigator.pop(
            suspended ? BudgetAction.resume : BudgetAction.suspend,
          ),
        ),
        PdgButton(
          variant: PdgButtonVariant.destructive,
          label: l10n.budgetActionDelete,
          onPressed: () => navigator.pop(BudgetAction.delete),
        ),
        PdgButton(
          variant: PdgButtonVariant.text,
          label: l10n.deleteCancel,
          onPressed: navigator.pop,
        ),
      ],
    );
  },
);

/// Confirmation de suppression d'un budget (D-62), sur le modèle de celle
/// des transactions (D-27) : pastille corbeille corail, titre, texte sur la
/// corbeille de 30 jours (D-16), « Supprimer » corail et « Annuler ».
Future<bool?> showDeleteBudgetSheet(
  BuildContext context, {
  required String category,
}) => showPdgSheet<bool>(
  context,
  builder: (context) {
    final c = context.pdg;
    final t = context.pdgText;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final title = l10n.budgetDeleteTitle(category);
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
            child: PdgIcon(PdgUiIcon.trash, size: 22, color: c.statusOver),
          ),
        ),
        Semantics(
          header: true,
          child: Text(title, style: t.display(PdgDisplaySize.s20, weight: 600)),
        ),
        Text(
          l10n.budgetDeleteBody,
          style: t.text(PdgTextSize.s14, height: 1.5, color: c.text2),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PdgButton(
                variant: PdgButtonVariant.destructive,
                label: l10n.budgetActionDelete,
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
