import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';

/// Solde initial courant d'une devise (ADR-0009) : positif, nul ou négatif.
///
/// C'est une opération distincte, absente des revenus et des statistiques
/// **[V]**. Proposition retenue (N-08) : un solde par devise, sans date d'effet.
@immutable
final class OpeningBalance {
  const OpeningBalance({required this.amount, required this.recordedAt});

  final Money amount;

  /// Date de la saisie.
  final DateTime recordedAt;

  @override
  bool operator ==(Object other) =>
      other is OpeningBalance &&
      other.amount == amount &&
      other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(amount, recordedAt);
}

/// Solde et solde initial. Le solde n'est jamais stocké : il se calcule.
abstract interface class BalanceRepository {
  /// Solde initial courant de chaque devise qui en a un.
  Stream<Map<Currency, OpeningBalance>> watchOpeningBalances();

  /// Fixe le solde initial de sa devise. Une modification ajoute une révision
  /// et marque la précédente comme remplacée : rien n'est effacé **[V]**.
  Future<OpeningBalance> setOpeningBalance(Money amount);

  /// Retire le solde initial d'une devise, sans effacer son historique.
  Future<void> removeOpeningBalance(Currency currency);

  /// Solde par devise : solde initial courant + revenus réalisés − dépenses
  /// réalisées, toutes dates confondues **[V]** (ADR-0008, ADR-0009). Une
  /// devise n'apparaît que si elle a un solde initial ou une transaction.
  Stream<Map<Currency, Money>> watchBalances({required CivilDate today});
}
