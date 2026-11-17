import '../../../core/money/money.dart';
import 'transaction_repository.dart';

/// Nombre maximal de chiffres d'un montant saisi **[V]** (§7.8, règle 2).
const amountMaxDigits = 9;

/// Plus grand montant accepté, en unités principales : 999 999 999.
const amountMaxMajor = 999999999;

/// Vérifie un montant saisi : strictement positif, au plus 9 chiffres.
///
/// Proposition : les 9 chiffres comptent les unités principales (francs,
/// euros), centimes non compris ; la saisie des centimes reste ouverte (N-02).
TransactionFailure? checkAmount(Money amount) {
  if (!amount.isPositive) return const TransactionAmountNotPositive();
  if (amount.minor ~/ amount.currency.minorPerMajor > amountMaxMajor) {
    return const TransactionAmountTooLarge();
  }
  return null;
}

/// Description enregistrée : espaces de début et de fin retirés ; vide devient
/// `null`, et l'affichage prend alors le nom de la catégorie (§7.8, règle 3).
String? cleanDescription(String? input) {
  final trimmed = input?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
