import 'package:riverpod/riverpod.dart';

import 'category_repository.dart';

/// Branché sur l'implémentation Drift au démarrage (ADR-0019).
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => throw UnimplementedError('categoryRepositoryProvider non branché'),
);
