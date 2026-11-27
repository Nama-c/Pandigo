import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_name.dart';
import '../domain/transaction.dart';

/// Puces de filtre de l'historique (E06).
enum HistoryFilter {
  all,
  expense,
  income;

  bool accepts(Transaction transaction) => switch (this) {
    all => true,
    expense => transaction.type == FlowType.expense,
    income => transaction.type == FlowType.income,
  };
}

/// Un jour de l'historique : ses transactions (heure décroissante) et son
/// solde net, par devise.
@immutable
final class HistoryDay {
  const HistoryDay(this.date, this.transactions);

  final CivilDate date;
  final List<Transaction> transactions;

  /// Revenus moins dépenses du jour, par devise : jamais additionnés entre
  /// devises **[V]**.
  Map<Currency, Money> get net =>
      Money.totalsByCurrency(transactions.map((t) => t.signedAmount));
}

/// Contenu de l'historique après filtre et recherche.
@immutable
final class HistoryView {
  const HistoryView({
    required this.days,
    required this.count,
    required this.totals,
    required this.isEmpty,
  });

  final List<HistoryDay> days;

  /// Nombre d'opérations affichées.
  final int count;

  /// Totaux entrants et sortants des opérations affichées, par devise.
  final Map<Currency, FlowTotals> totals;

  /// Aucune transaction du tout, avant filtre et recherche.
  final bool isEmpty;

  bool get hasNoResult => !isEmpty && count == 0;
}

/// Filtre et regroupe [history] (transactions réalisées, par jour puis heure
/// décroissants) : recherche dans la description **et** le nom de la
/// catégorie, insensible à la casse et aux accents **[V]** (§3.4).
///
/// [categoryName] donne le nom affiché d'une catégorie (traduit pour les
/// prédéfinies), `null` si elle est inconnue.
HistoryView buildHistory(
  List<Transaction> history, {
  required HistoryFilter filter,
  required String query,
  required String? Function(String categoryId) categoryName,
}) {
  final needle = normalizeName(query);
  bool matches(Transaction t) {
    if (needle.isEmpty) return true;
    final description = t.description;
    if (description != null && normalizeName(description).contains(needle)) {
      return true;
    }
    final name = categoryName(t.categoryId);
    return name != null && normalizeName(name).contains(needle);
  }

  final shown = history.where((t) => filter.accepts(t) && matches(t)).toList();
  final days = <HistoryDay>[];
  for (final transaction in shown) {
    if (days.isEmpty || days.last.date != transaction.occurredOn) {
      days.add(HistoryDay(transaction.occurredOn, []));
    }
    days.last.transactions.add(transaction);
  }

  final totals = <Currency, FlowTotals>{};
  for (final t in shown) {
    final current =
        totals[t.amount.currency] ?? FlowTotals.zero(t.amount.currency);
    totals[t.amount.currency] = t.type == FlowType.income
        ? FlowTotals(
            income: current.income + t.amount,
            expense: current.expense,
          )
        : FlowTotals(
            income: current.income,
            expense: current.expense + t.amount,
          );
  }

  return HistoryView(
    days: days,
    count: shown.length,
    totals: totals,
    isEmpty: history.isEmpty,
  );
}
