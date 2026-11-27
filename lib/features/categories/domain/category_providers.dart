import 'package:riverpod/riverpod.dart';

import 'category.dart';
import 'category_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => throw UnimplementedError('categoryRepositoryProvider non branché'),
);

/// Catégories actives d'un type, favorites d'abord : le contenu des
/// sélecteurs (§7.8, règle 12).
final activeCategoriesProvider =
    StreamProvider.family<List<Category>, FlowType>(
      (ref, type) => ref.watch(categoryRepositoryProvider).watchActive(type),
    );
