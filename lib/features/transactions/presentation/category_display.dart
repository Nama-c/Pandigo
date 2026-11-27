import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/theme/category_visuals.dart';
import '../../../core/theme/pandigo_icons.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../categories/domain/category.dart';

/// Affichage d'une catégorie : nom traduit pour les prédéfinies, icône et
/// couleur lues dans les clés enregistrées.
extension CategoryDisplay on Category {
  String label(AppLocalizations l10n) =>
      (presetKey == null ? null : presetCategoryName(l10n, presetKey!)) ?? name;

  PdgCategoryIcon get icon => categoryIconOf(iconKey);

  Color color(PdgColors c) => categoryColorOf(c, colorKey);
}
