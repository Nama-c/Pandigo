import 'package:drift/drift.dart';

import '../time/civil_date.dart';
import 'pandigo_database.dart';

/// Durée de conservation de la corbeille **[V]** (D-02, D-16).
const trashRetention = Duration(days: 30);

/// Prédicats de `DATA_MODEL.md` §4, définis une seule fois et réutilisés par
/// toutes les requêtes. Le jour courant et l'instant présent sont toujours des
/// paramètres : aucune requête ne lit l'horloge elle-même (ADR-0008).
extension TransactionPredicates on Transactions {
  /// Active : pas dans la corbeille.
  Expression<bool> get isActive => deletedAt.isNull();

  /// Réalisée : active et datée d'aujourd'hui ou avant.
  Expression<bool> isRealised(CivilDate today) =>
      isActive & occurredOn.isSmallerOrEqualValue(today.toIso());

  /// Planifiée : active et datée après aujourd'hui.
  Expression<bool> isPlanned(CivilDate today) =>
      isActive & occurredOn.isBiggerThanValue(today.toIso());

  /// Datée dans l'intervalle [from]–[to], bornes comprises.
  Expression<bool> isBetween(CivilDate from, CivilDate to) =>
      occurredOn.isBetweenValues(from.toIso(), to.toIso());

  /// En corbeille : supprimée depuis moins de 30 jours.
  Expression<bool> isInTrash(int nowMs) =>
      deletedAt.isBiggerThanValue(_purgeCutoff(nowMs));

  /// À purger : supprimée depuis 30 jours ou plus.
  Expression<bool> isPurgeable(int nowMs) =>
      deletedAt.isSmallerOrEqualValue(_purgeCutoff(nowMs));
}

/// Mêmes prédicats pour les budgets (D-16).
extension BudgetPredicates on Budgets {
  /// Non supprimé ; un budget suspendu reste actif.
  Expression<bool> get isActive => deletedAt.isNull();

  /// Ni supprimé ni suspendu : compte dans le reste à dépenser et les alertes.
  Expression<bool> get isRunning => isActive & suspendedAt.isNull();

  Expression<bool> isInTrash(int nowMs) =>
      deletedAt.isBiggerThanValue(_purgeCutoff(nowMs));

  Expression<bool> isPurgeable(int nowMs) =>
      deletedAt.isSmallerOrEqualValue(_purgeCutoff(nowMs));
}

int _purgeCutoff(int nowMs) => nowMs - trashRetention.inMilliseconds;
