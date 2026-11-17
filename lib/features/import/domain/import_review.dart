import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_rules.dart';
import 'category_guess.dart';
import 'column_mapping.dart';
import 'import_table.dart';
import 'value_parsing.dart';

/// Erreur d'une ligne : elle est signalée et ignorée.
sealed class LineError {
  const LineError();
}

/// Date absente ou illisible (« abc »).
final class UnreadableDate extends LineError {
  const UnreadableDate(this.raw);
  final String raw;
}

/// Montant absent, illisible, nul ou de plus de 9 chiffres.
final class UnreadableAmount extends LineError {
  const UnreadableAmount(this.raw);
  final String raw;
}

/// Ligne lue dans le fichier, telle que l'écran de vérification la montre.
@immutable
final class ImportLine {
  const ImportLine({
    required this.index,
    required this.description,
    this.date,
    this.time,
    this.amount,
    this.type = FlowType.expense,
    this.categoryId,
    this.include = true,
    this.error,
    this.duplicateOf,
  });

  /// Rang de la ligne dans le fichier, à partir de 0.
  final int index;

  /// Description lue ; vide si le fichier n'en donne pas.
  final String description;
  final CivilDate? date;

  /// Heure lue, sinon `null` (enregistrée « 00:00 », comme le prototype).
  final CivilTime? time;

  /// Montant positif ; le sens est dans [type].
  final Money? amount;
  final FlowType type;

  /// `null` : « À classer ».
  final String? categoryId;

  /// Cochée : elle sera importée.
  final bool include;
  final LineError? error;

  /// Transaction existante qui ressemble à cette ligne (D-34).
  final Transaction? duplicateOf;

  bool get isError => error != null;
  bool get isDuplicate => duplicateOf != null;
  bool get needsCategory => !isError && include && categoryId == null;

  /// Prête à importer : cochée, valide et classée.
  bool get isReady => !isError && include && categoryId != null;

  ImportLine copyWith({bool? include, String? Function()? categoryId}) =>
      ImportLine(
        index: index,
        description: description,
        date: date,
        time: time,
        amount: amount,
        type: type,
        categoryId: categoryId == null ? this.categoryId : categoryId(),
        include: include ?? this.include,
        error: error,
        duplicateOf: duplicateOf,
      );

  /// Données à enregistrer ; seulement pour une ligne prête.
  TransactionDraft toDraft() => TransactionDraft(
    type: type,
    amount: amount!,
    categoryId: categoryId!,
    description: description.trim().isEmpty ? null : description.trim(),
    occurredOn: date!,
    occurredTime: time ?? CivilTime(0, 0),
    source: TransactionSource.import,
  );
}

/// Lit les lignes de [table] selon [mapping] (ADR-0020) :
///
/// - date et montant obligatoires, sinon la ligne est en erreur, décochée ;
/// - sens : la colonne choisie, sinon le signe du montant ; sans les deux,
///   une dépense ;
/// - montants dans [currency], la devise principale ;
/// - catégorie : celle du fichier, sinon déduite de la description, sinon
///   à classer ;
/// - doublon probable (D-34) : même jour, montant, sens et devise qu'une
///   transaction de [existing] ; décochée par défaut.
List<ImportLine> buildImportLines({
  required ImportTable table,
  required ColumnMapping mapping,
  required Currency currency,
  required List<GuessableCategory> categories,
  required List<Transaction> existing,
}) {
  final lines = <ImportLine>[];
  final hasNegative = _hasNegative(table, mapping, currency);
  for (final (index, row) in table.rows.indexed) {
    if (row.every((cell) => cell.isEmpty)) continue;
    ImportCell? at(ImportField field) {
      final column = mapping[field];
      return column == null ? null : table.cell(row, column);
    }

    final description = at(ImportField.description)?.display ?? '';
    final dateCell = at(ImportField.date);
    final amountCell = at(ImportField.amount);
    final date = dateCell == null ? null : parseImportDate(dateCell);
    final signed = amountCell == null
        ? null
        : parseImportAmount(amountCell, currency);
    final time = mapping.time == null
        ? (dateCell == null ? null : parseImportTime(dateCell))
        : parseImportTime(table.cell(row, mapping.time!));

    LineError? error;
    if (date == null) {
      error = UnreadableDate(dateCell?.display ?? '');
    } else if (signed == null || signed == 0) {
      error = UnreadableAmount(amountCell?.display ?? '');
    }
    final magnitude = signed == null ? null : Money(signed.abs(), currency);
    if (error == null && checkAmount(magnitude!) != null) {
      error = UnreadableAmount(amountCell?.display ?? '');
    }
    if (error != null) {
      lines.add(
        ImportLine(
          index: index,
          description: description,
          date: date,
          include: false,
          error: error,
        ),
      );
      continue;
    }

    final directionCell = at(ImportField.direction);
    final type =
        (directionCell == null ? null : parseImportDirection(directionCell)) ??
        (signed! > 0 && hasNegative ? FlowType.income : FlowType.expense);
    final categoryId = guessCategory(
      type: type,
      categories: categories,
      named: at(ImportField.category)?.display,
      description: description,
    );
    final duplicate = existing
        .where(
          (t) =>
              t.occurredOn == date && t.type == type && t.amount == magnitude,
        )
        .firstOrNull;
    lines.add(
      ImportLine(
        index: index,
        description: description,
        date: date,
        time: time,
        amount: magnitude,
        type: type,
        categoryId: categoryId,
        include: duplicate == null,
        duplicateOf: duplicate,
      ),
    );
  }
  return lines;
}

/// Le fichier a-t-il des montants négatifs ? Alors un montant positif est un
/// revenu ; sinon, sans colonne de sens, tout est dépense.
bool _hasNegative(ImportTable table, ColumnMapping mapping, Currency currency) {
  final column = mapping[ImportField.amount];
  if (column == null) return false;
  return table.rows.any((row) {
    final value = parseImportAmount(table.cell(row, column), currency);
    return value != null && value < 0;
  });
}

/// Intervalle de dates de [table] selon [mapping], pour chercher les
/// doublons ; `null` si aucune date n'est lisible.
({CivilDate from, CivilDate to})? importDateRange(
  ImportTable table,
  ColumnMapping mapping,
) {
  final column = mapping[ImportField.date];
  if (column == null) return null;
  CivilDate? from;
  CivilDate? to;
  for (final row in table.rows) {
    final date = parseImportDate(table.cell(row, column));
    if (date == null) continue;
    if (from == null || date.isBefore(from)) from = date;
    if (to == null || date.isAfter(to)) to = date;
  }
  return from == null ? null : (from: from, to: to!);
}

/// Résumé de la vérification : prêtes, à classer, doublons, erreurs.
typedef ImportCounts = ({
  int ready,
  int toClassify,
  int duplicates,
  int errors,
  int selected,
});

ImportCounts countImportLines(List<ImportLine> lines) => (
  ready: lines.where((l) => l.isReady).length,
  toClassify: lines.where((l) => l.needsCategory).length,
  duplicates: lines.where((l) => l.isDuplicate).length,
  errors: lines.where((l) => l.isError).length,
  selected: lines.where((l) => !l.isError && l.include).length,
);
