import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/theme/category_visuals.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';

/// Toutes les catégories, archivées comprises, par identifiant : une dépense
/// garde sa catégorie archivée dans les statistiques **[V]** (§5.6).
final statisticsCategoriesProvider =
    StreamProvider.autoDispose<Map<String, Category>>(
      (ref) => ref
          .watch(categoryRepositoryProvider)
          .watchAll()
          .map((all) => {for (final category in all) category.id: category}),
    );

/// Affichage d'une catégorie dans les statistiques (copie de celle des
/// transactions : une fonctionnalité n'importe pas la présentation d'une
/// autre) : nom traduit pour les prédéfinies, couleur lue dans sa clé.
extension StatisticsCategoryDisplay on Category {
  String label(AppLocalizations l10n) =>
      (presetKey == null ? null : presetCategoryName(l10n, presetKey!)) ?? name;

  Color color(PdgColors c) => categoryColorOf(c, colorKey);
}
