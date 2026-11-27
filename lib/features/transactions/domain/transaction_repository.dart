import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../categories/domain/category.dart';
import 'import_batch.dart';
import 'transaction.dart';

/// Erreurs attendues sur les transactions.
sealed class TransactionFailure extends Failure {
  const TransactionFailure();
}

/// Montant nul ou négatif : « Indiquez un montant supérieur à 0 ».
final class TransactionAmountNotPositive extends TransactionFailure {
  const TransactionAmountNotPositive();
  @override
  String get code => 'transaction.amount_not_positive';
}

/// Plus de 9 chiffres.
final class TransactionAmountTooLarge extends TransactionFailure {
  const TransactionAmountTooLarge();
  @override
  String get code => 'transaction.amount_too_large';
}

/// La catégorie n'existe pas.
final class TransactionCategoryNotFound extends TransactionFailure {
  const TransactionCategoryNotFound();
  @override
  String get code => 'transaction.category_not_found';
}

/// Le type de la transaction diffère de celui de sa catégorie (§7.8, règle 1).
final class TransactionCategoryTypeMismatch extends TransactionFailure {
  const TransactionCategoryTypeMismatch();
  @override
  String get code => 'transaction.category_type_mismatch';
}

/// Aucune transaction active (ou, pour une restauration, en corbeille) n'a cet
/// identifiant ; une transaction purgée n'est plus restaurable.
final class TransactionNotFound extends TransactionFailure {
  const TransactionNotFound();
  @override
  String get code => 'transaction.not_found';
}

/// Accès aux transactions. La suppression est logique : la transaction va dans
/// la corbeille pendant 30 jours, puis elle est purgée **[V]** (D-02).
abstract interface class TransactionRepository {
  /// Enregistre une transaction confirmée (manuelle, vocale ou suggestion
  /// acceptée : jamais sans confirmation, §7.8, règle 4).
  Future<Result<Transaction, TransactionFailure>> create(
    TransactionDraft draft,
  );

  /// Remplace tous les champs saisis d'une transaction active.
  Future<Result<Transaction, TransactionFailure>> update(
    String id,
    TransactionDraft draft,
  );

  /// Met une transaction active à la corbeille (après confirmation, D-02).
  Future<Result<Transaction, TransactionFailure>> delete(String id);

  /// Sort une transaction de la corbeille.
  Future<Result<Transaction, TransactionFailure>> restore(String id);

  /// Sort toutes les transactions de la corbeille (« Tout restaurer »,
  /// D-27) ; renvoie leur nombre.
  Future<int> restoreAll();

  /// Vide la corbeille : efface définitivement, avant les 30 jours, les
  /// transactions qui s'y trouvent (« Vider », après confirmation, D-27) ;
  /// renvoie leur nombre. Les transactions actives ne sont jamais touchées.
  Future<int> emptyTrash();

  /// Importe [drafts] d'un fichier en une seule transaction SQL : toutes
  /// ou aucune (ADR-0020). Rien n'est appelé sans la confirmation de
  /// l'utilisateur sur l'écran de vérification **[V]**.
  Future<Result<ImportBatch, TransactionFailure>> importAll({
    required String fileName,
    required ImportFormat format,
    required List<TransactionDraft> drafts,
  });

  /// Lot d'import, pour la « Source » du détail.
  Future<ImportBatch?> findImportBatch(String id);

  /// « Annuler cet import » : met à la corbeille les transactions encore
  /// actives du lot ; renvoie leur nombre.
  Future<int> undoImport(String batchId);

  /// Transactions actives (réalisées et planifiées) datées de [from] à [to] :
  /// la recherche des doublons probables d'un import.
  Future<List<Transaction>> findActiveBetween(CivilDate from, CivilDate to);

  /// Toutes les transactions actives, réalisées et planifiées, toutes
  /// devises, par date puis heure croissantes : l'export CSV (Q-11, D-41).
  /// La corbeille n'y est jamais.
  Future<List<Transaction>> findAllActive();

  /// Nombre de transactions actives, réalisées et planifiées : le
  /// sous-titre « Fichier CSV · N transactions » de E15.
  Stream<int> watchActiveCount();

  /// Une transaction active, ou `null`.
  Stream<Transaction?> watchById(String id);

  /// Historique actif : transactions réalisées, par jour puis heure
  /// décroissants ; [type] filtre dépenses ou revenus (§7.8, règle 16).
  ///
  /// [limit] : les plus récentes seulement (« Dernières transactions » de
  /// E05).
  Stream<List<Transaction>> watchHistory({
    required CivilDate today,
    FlowType? type,
    int? limit,
  });

  /// Nombre de transactions actives (réalisées et planifiées) par
  /// identifiant de catégorie : « N opérations » de la gestion des
  /// catégories (E16) et de la confirmation d'archivage (E18).
  Stream<Map<String, int>> watchCountsByCategory();

  /// Opérations planifiées : datées après [today], par date croissante.
  Stream<List<Transaction>> watchPlanned({required CivilDate today});

  /// Corbeille : supprimées depuis moins de 30 jours, les plus récentes
  /// d'abord.
  Stream<List<Transaction>> watchTrash({required DateTime now});

  /// Revenus et dépenses réalisés de [period], par devise, jamais additionnés
  /// entre devises **[V]**.
  Stream<Map<Currency, FlowTotals>> watchPeriodTotals(
    Period period, {
    required CivilDate today,
  });

  /// Revenus et dépenses réalisés par jour, de [from] à [to] (bornes
  /// comprises), par devise : les barres et les cumuls des statistiques
  /// (E14). Un jour sans opération est absent.
  Stream<Map<Currency, Map<CivilDate, FlowTotals>>> watchDailyTotals(
    CivilDate from,
    CivilDate to, {
    required CivilDate today,
  });

  /// Dépenses réalisées de [period] par catégorie, par devise : la
  /// répartition « Où va votre argent » de E05.
  Stream<Map<Currency, Map<String, Money>>> watchExpensesByCategory(
    Period period, {
    required CivilDate today,
  });
}
