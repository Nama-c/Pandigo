import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/preset_category_names.dart';
import '../../../core/theme/category_visuals.dart';
import '../../../core/theme/pandigo_icons.dart';
import '../../../core/theme/pandigo_theme.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';

/// Toutes les catégories, archivées comprises, pour l'affichage de la
/// précision et de la vérification.
final voiceCategoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

/// Nom affiché (nom traduit pour une prédéfinie), comme les autres écrans.
String voiceCategoryLabel(AppLocalizations l10n, Category category) =>
    (category.presetKey == null
        ? null
        : presetCategoryName(l10n, category.presetKey!)) ??
    category.name;

Color voiceCategoryColor(PdgColors c, Category category) =>
    categoryColorOf(c, category.colorKey);

PdgCategoryIcon voiceCategoryIcon(Category category) =>
    categoryIconOf(category.iconKey);
