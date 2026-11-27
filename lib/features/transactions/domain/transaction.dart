import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';

/// Origine d'une transaction **[R]**.
enum TransactionSource {
  manual,
  voice,
  notification,

  /// Ligne d'un fichier importé (ADR-0020).
  import;

  String get storageKey => name;

  static TransactionSource fromStorage(String value) =>
      values.firstWhere((source) => source.storageKey == value);
}

/// Revenu ou dépense enregistré.
///
/// Le montant est strictement positif ; le signe vient du type **[V]**. Une
/// transaction datée après le jour courant est une opération planifiée, déduite
/// de la date (ADR-0008).
@immutable
final class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.description,
    required this.occurredOn,
    required this.occurredTime,
    required this.source,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
    this.importBatchId,
  });

  final String id;
  final FlowType type;

  /// Montant positif dans la devise d'origine, jamais convertie **[V]**.
  final Money amount;

  final String categoryId;

  /// Description saisie ; `null` : l'affichage prend le nom de la catégorie
  /// (§7.8, règle 3).
  final String? description;

  final CivilDate occurredOn;
  final CivilTime occurredTime;
  final TransactionSource source;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Date de mise à la corbeille ; `null` pour une transaction active.
  final DateTime? deletedAt;

  /// Lot d'import d'origine ; `null` hors import.
  final String? importBatchId;

  bool get isDeleted => deletedAt != null;

  /// Montant signé : négatif pour une dépense, pour les sommes.
  Money get signedAmount => type == FlowType.expense ? -amount : amount;

  /// Réalisée : datée d'aujourd'hui ou avant (ADR-0008).
  bool isRealisedOn(CivilDate today) => !occurredOn.isAfter(today);

  @override
  bool operator ==(Object other) =>
      other is Transaction &&
      other.id == id &&
      other.type == type &&
      other.amount == amount &&
      other.categoryId == categoryId &&
      other.description == description &&
      other.occurredOn == occurredOn &&
      other.occurredTime == occurredTime &&
      other.source == source &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.deletedAt == deletedAt &&
      other.importBatchId == importBatchId;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    amount,
    categoryId,
    description,
    occurredOn,
    occurredTime,
    source,
    createdAt,
    updatedAt,
    deletedAt,
    importBatchId,
  );

  @override
  String toString() => 'Transaction($id, ${type.name}, $occurredOn)';
}

/// Données saisies pour créer ou modifier une transaction.
@immutable
final class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.occurredOn,
    required this.occurredTime,
    this.description,
    this.source = TransactionSource.manual,
  });

  final FlowType type;
  final Money amount;
  final String categoryId;
  final String? description;
  final CivilDate occurredOn;
  final CivilTime occurredTime;
  final TransactionSource source;
}

/// Revenus et dépenses réalisés d'une période, dans une devise.
@immutable
final class FlowTotals {
  const FlowTotals({required this.income, required this.expense});

  FlowTotals.zero(Currency currency)
    : income = Money.zero(currency),
      expense = Money.zero(currency);

  final Money income;
  final Money expense;

  /// Revenus moins dépenses.
  Money get net => income - expense;

  @override
  bool operator ==(Object other) =>
      other is FlowTotals && other.income == income && other.expense == expense;

  @override
  int get hashCode => Object.hash(income, expense);

  @override
  String toString() => 'FlowTotals(+$income −$expense)';
}
