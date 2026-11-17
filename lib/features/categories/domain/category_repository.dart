import '../../../core/error/result.dart';
import 'category.dart';

/// Erreurs attendues sur les catégories ; la présentation les traduit en
/// messages de la spécification (E17).
sealed class CategoryFailure extends Failure {
  const CategoryFailure();
}

/// Nom vide après nettoyage.
final class CategoryNameEmpty extends CategoryFailure {
  const CategoryNameEmpty();
  @override
  String get code => 'category.name_empty';
}

/// Plus de 24 caractères.
final class CategoryNameTooLong extends CategoryFailure {
  const CategoryNameTooLong();
  @override
  String get code => 'category.name_too_long';
}

/// Le nom normalisé existe déjà dans ce type, archivées comprises : « « Voyage »
/// existe déjà dans vos dépenses[, parmi les archivées]. »
final class CategoryNameTaken extends CategoryFailure {
  const CategoryNameTaken({required this.existing});

  /// La catégorie qui porte déjà ce nom.
  final Category existing;

  @override
  String get code => 'category.name_taken';
}

/// Le nom d'une catégorie prédéfinie n'est pas modifiable **[V]**.
final class CategoryPresetNameLocked extends CategoryFailure {
  const CategoryPresetNameLocked();
  @override
  String get code => 'category.preset_name_locked';
}

/// Icône hors des 22 proposées, ou couleur hors de la palette.
final class CategoryAppearanceInvalid extends CategoryFailure {
  const CategoryAppearanceInvalid();
  @override
  String get code => 'category.appearance_invalid';
}

/// Aucune catégorie n'a cet identifiant.
final class CategoryNotFound extends CategoryFailure {
  const CategoryNotFound();
  @override
  String get code => 'category.not_found';
}

/// Accès aux catégories. Aucune méthode de suppression : une catégorie est
/// archivée, jamais supprimée **[V]**.
abstract interface class CategoryRepository {
  /// Catégories actives d'un type, favorites d'abord puis dans l'ordre de
  /// référence : le contenu des sélecteurs (§7.8, règle 12).
  Stream<List<Category>> watchActive(FlowType type);

  /// Toutes les catégories, archivées comprises, dans l'ordre de référence :
  /// l'écran de gestion (E16).
  Stream<List<Category>> watchAll();

  Future<Category?> findById(String id);

  /// Crée une catégorie personnalisée, à la fin de l'ordre de référence.
  Future<Result<Category, CategoryFailure>> create({
    required String name,
    required FlowType type,
    required String iconKey,
    required String colorKey,
  });

  /// Modifie le nom (personnalisée seulement), l'icône ou la couleur. Le type
  /// est immuable **[V]**.
  Future<Result<Category, CategoryFailure>> update(
    String id, {
    String? name,
    String? iconKey,
    String? colorKey,
  });

  Future<Result<Category, CategoryFailure>> setFavorite(
    String id, {
    required bool favorite,
  });

  /// Archive : la catégorie sort des sélecteurs et garde son historique.
  Future<Result<Category, CategoryFailure>> archive(String id);

  /// Sort une catégorie des archives.
  Future<Result<Category, CategoryFailure>> unarchive(String id);
}
