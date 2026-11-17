import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/amount_format.dart';
import '../../../core/money/money.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_providers.dart';
import '../domain/transaction.dart';
import 'category_display.dart';

/// Toutes les catégories, archivées comprises, par identifiant : une
/// transaction garde sa catégorie archivée **[V]** (§5.6).
final categoriesByIdProvider = StreamProvider<Map<String, Category>>(
  (ref) => ref
      .watch(categoryRepositoryProvider)
      .watchAll()
      .map((all) => {for (final category in all) category.id: category}),
);

/// Libellés d'une transaction pour l'affichage.
extension TransactionLabels on Transaction {
  /// Titre : la description, sinon le nom de la catégorie **[V]** (§3.2).
  String title(AppLocalizations l10n, Category? category) =>
      description ?? category?.label(l10n) ?? '';

  /// Montant signé sans devise : « −3 500 », « +150 000 ».
  String signedNumber() =>
      formatAmount(signedAmount, sign: AmountSign.always).number;

  /// Montant lu par les lecteurs d'écran : « moins 3 500 FCFA ».
  String spokenAmount(AppLocalizations l10n) {
    final formatted = formatAmount(amount);
    final text = '${formatted.number} ${formatted.suffix}';
    return type == FlowType.expense
        ? l10n.amountSpokenExpense(text)
        : l10n.amountSpokenIncome(text);
  }
}

/// Nom d'une catégorie, suivi de « (archivée) » si c'est le cas **[V]**.
String categoryLabelWithState(AppLocalizations l10n, Category? category) {
  if (category == null) return '';
  final name = category.label(l10n);
  return category.isArchived ? l10n.categoryArchivedSuffix(name) : name;
}

/// Montant signé d'un total, suffixe de devise ajouté quand plusieurs
/// devises sont affichées côte à côte (proposition, N-01).
String signedTotal(Money amount, {required bool withSuffix}) {
  final formatted = formatAmount(amount, sign: AmountSign.always);
  return withSuffix ? formatted.text : formatted.number;
}

/// Montant d'un total, sans signe (le signe est posé par l'écran).
String unsignedTotal(Money amount, {required bool withSuffix}) {
  final formatted = formatAmount(amount.abs());
  return withSuffix ? formatted.text : formatted.number;
}
