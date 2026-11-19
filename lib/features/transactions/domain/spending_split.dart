import 'package:meta/meta.dart';

import '../../../core/money/money.dart';

/// Une part de la répartition des dépenses (E05).
@immutable
final class SpendingShare {
  const SpendingShare({
    required this.categoryId,
    required this.amount,
    required this.percent,
    this.othersCount = 0,
  });

  /// Catégorie ; `null` pour le regroupement « Autres (n) ».
  final String? categoryId;
  final Money amount;

  /// Part du total, arrondie à l'unité.
  final int percent;

  /// Nombre de catégories regroupées dans « Autres ».
  final int othersCount;

  bool get isOthers => categoryId == null;
}

/// Répartition « Où va votre argent » **[V]** (§2, E05) : les [top]
/// catégories les plus dépensières, puis « Autres (n) » pour le reste.
/// Vide sans dépense.
List<SpendingShare> spendingSplit(
  Map<String, Money> byCategory, {
  int top = 4,
}) {
  final ranked = byCategory.entries.where((e) => e.value.isPositive).toList()
    ..sort((a, b) {
      final byAmount = b.value.compareTo(a.value);
      return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
    });
  if (ranked.isEmpty) return const [];
  final currency = ranked.first.value.currency;
  final total = Money.sum(ranked.map((e) => e.value), currency);
  int percent(Money m) => (m.minor * 100 + total.minor ~/ 2) ~/ total.minor;
  final rest = ranked.skip(top).toList();
  final restAmount = Money.sum(rest.map((e) => e.value), currency);
  return [
    for (final e in ranked.take(top))
      SpendingShare(
        categoryId: e.key,
        amount: e.value,
        percent: percent(e.value),
      ),
    if (rest.isNotEmpty)
      SpendingShare(
        categoryId: null,
        amount: restAmount,
        percent: percent(restAmount),
        othersCount: rest.length,
      ),
  ];
}
