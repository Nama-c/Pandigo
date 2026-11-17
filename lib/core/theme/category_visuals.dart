import 'package:flutter/widgets.dart';

import 'pandigo_icons.dart';
import 'pandigo_tokens.dart';

/// Icône d'une catégorie à partir de sa clé enregistrée (`categories.icon`) ;
/// « autre » pour une clé inconnue.
PdgCategoryIcon categoryIconOf(String key) =>
    PdgCategoryIcon.values.asNameMap()[key] ?? PdgCategoryIcon.other;

/// Couleur d'une catégorie à partir de sa clé enregistrée
/// (`categories.color`) ; `categoryRest` pour une clé inconnue.
Color categoryColorOf(PdgColors c, String key) {
  final color = PdgCategoryColor.values.asNameMap()[key];
  return color == null ? c.categoryRest : c.category(color);
}
