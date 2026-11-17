import 'package:meta/meta.dart';

/// Sens d'un mouvement : type d'une catégorie et de ses transactions **[V]**.
enum FlowType {
  expense,
  income;

  /// Valeur stockée en base (`expense`, `income`).
  String get storageKey => name;

  static FlowType fromStorage(String value) =>
      values.firstWhere((type) => type.storageKey == value);
}

/// Les 22 icônes proposées pour une catégorie personnalisée (§5 de la
/// spécification, ordre du prototype). Ce sont les noms de
/// `PdgCategoryIcon` ; un test vérifie qu'ils existent.
const customCategoryIcons = [
  'food',
  'car',
  'home',
  'health',
  'ticket',
  'bag',
  'book',
  'bolt',
  'phone',
  'users',
  'dumbbell',
  'plane',
  'gift',
  'coffee',
  'paw',
  'wrench',
  'music',
  'briefcase',
  'laptop',
  'store',
  'trend',
  'other',
];

/// Les 11 couleurs de la palette des catégories (noms de `PdgCategoryColor`).
const categoryColors = [
  'orange',
  'blue',
  'pink',
  'teal',
  'violet',
  'yellow',
  'green',
  'cyan',
  'indigo',
  'brown',
  'slate',
];

/// Catégorie de dépense ou de revenu.
///
/// Jamais supprimée, seulement archivée ; une catégorie archivée reste liée à
/// ses transactions passées **[V]**.
@immutable
final class Category {
  const Category({
    required this.id,
    required this.presetKey,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorKey,
    required this.isFavorite,
    required this.sortOrder,
    required this.archivedAt,
  });

  final String id;

  /// Clé d'une catégorie prédéfinie (`food`) ; `null` pour une personnalisée.
  final String? presetKey;

  /// Nom stocké. Pour une prédéfinie, la présentation affiche le nom des
  /// fichiers de localisation, à partir de [presetKey].
  final String name;

  final FlowType type;
  final String iconKey;
  final String colorKey;
  final bool isFavorite;
  final int sortOrder;
  final DateTime? archivedAt;

  bool get isPreset => presetKey != null;
  bool get isCustom => presetKey == null;
  bool get isArchived => archivedAt != null;

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.presetKey == presetKey &&
      other.name == name &&
      other.type == type &&
      other.iconKey == iconKey &&
      other.colorKey == colorKey &&
      other.isFavorite == isFavorite &&
      other.sortOrder == sortOrder &&
      other.archivedAt == archivedAt;

  @override
  int get hashCode => Object.hash(
    id,
    presetKey,
    name,
    type,
    iconKey,
    colorKey,
    isFavorite,
    sortOrder,
    archivedAt,
  );

  @override
  String toString() => 'Category($id, ${type.name})';
}
