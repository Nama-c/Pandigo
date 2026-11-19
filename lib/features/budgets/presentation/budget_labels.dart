import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/theme/category_visuals.dart';
import '../../../core/theme/pandigo_icons.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../../core/widgets/pdg_budget.dart';
import '../../categories/domain/category.dart';
import '../domain/budget.dart';

/// Affichage d'une catégorie dans les écrans de budget.
extension BudgetCategoryDisplay on Category {
  String label(AppLocalizations l10n) =>
      (presetKey == null ? null : presetCategoryName(l10n, presetKey!)) ?? name;

  PdgCategoryIcon get icon => categoryIconOf(iconKey);

  Color color(PdgColors c) => categoryColorOf(c, colorKey);
}

/// Statut d'affichage d'un statut du domaine.
PdgBudgetStatus pdgStatus(BudgetStatus status) => switch (status) {
  BudgetStatus.ok => PdgBudgetStatus.ok,
  BudgetStatus.warn => PdgBudgetStatus.warn,
  BudgetStatus.over => PdgBudgetStatus.over,
};
