import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';

/// En-tête de l'export CSV de l'historique (Q-11, D-41).
const csvExportHeader = [
  'date',
  'heure',
  'type',
  'categorie',
  'description',
  'montant',
  'devise',
];

/// Séparateur des colonnes : « ; », lisible par Excel en français (D-41).
const csvExportDelimiter = ';';

/// Nom du fichier exporté : `pandigo_transactions_AAAA-MM-JJ.csv`.
String csvExportFileName(CivilDate today) =>
    'pandigo_transactions_${today.toIso()}.csv';

/// Lignes de l'export CSV (D-41), en-tête compris : une ligne par
/// transaction, dans l'ordre reçu. [categoryName] donne le nom affiché d'une
/// catégorie (le nom traduit d'une prédéfinie).
///
/// - `date` : AAAA-MM-JJ ; `heure` : HH:MM ;
/// - `type` : `depense` ou `revenu` ;
/// - `montant` : signé (`-8200` pour une dépense, `250000` pour un revenu),
///   tiret ASCII pour qu'un tableur y voie un nombre, sans séparateur de
///   milliers, virgule décimale pour EUR et USD (`-12,50`) ;
/// - `devise` : le code ISO, jamais converti (ADR-0007).
List<List<String>> csvExportRows(
  List<Transaction> transactions,
  String Function(String categoryId) categoryName,
) => [
  csvExportHeader,
  for (final tx in transactions)
    [
      tx.occurredOn.toIso(),
      tx.occurredTime.toIso(),
      switch (tx.type) {
        FlowType.expense => 'depense',
        FlowType.income => 'revenu',
      },
      categoryName(tx.categoryId),
      tx.description ?? '',
      csvAmount(tx.amount, negative: tx.type == FlowType.expense),
      tx.amount.currency.code,
    ],
];

/// Montant d'une cellule : `-8200`, `250000`, `-12,50`.
String csvAmount(Money amount, {required bool negative}) {
  final digits = amount.currency.minorDigits;
  final minor = amount.minor.abs();
  final sign = negative && minor > 0 ? '-' : '';
  if (digits == 0) return '$sign$minor';
  final unit = amount.currency.minorPerMajor;
  final fraction = (minor % unit).toString().padLeft(digits, '0');
  return '$sign${minor ~/ unit},$fraction';
}
