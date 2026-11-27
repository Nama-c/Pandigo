import 'package:meta/meta.dart';

import '../../../core/error/result.dart';

/// Cellule lue dans un fichier : un texte, ou un nombre (cellule numérique
/// d'un classeur Excel).
sealed class ImportCell {
  const ImportCell();

  /// Texte affiché dans l'aperçu.
  String get display;

  bool get isEmpty;
}

final class TextCell extends ImportCell {
  const TextCell(this.text);
  final String text;

  @override
  String get display => text.trim();

  @override
  bool get isEmpty => text.trim().isEmpty;
}

final class NumberCell extends ImportCell {
  const NumberCell(this.value);
  final double value;

  @override
  String get display => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString().replaceFirst('.', ',');

  @override
  bool get isEmpty => false;
}

/// Contenu tabulaire d'un fichier : en-têtes, lignes de données et
/// informations de lecture (« Séparateur « ; » », « UTF-8 »…).
@immutable
final class ImportTable {
  const ImportTable({
    required this.headers,
    required this.rows,
    required this.details,
  });

  final List<String> headers;
  final List<List<ImportCell>> rows;

  /// Informations de lecture, affichées en pastilles (E-Import, colonnes).
  final List<ImportDetail> details;

  /// Cellule [column] de la ligne [row], vide si la ligne est plus courte.
  ImportCell cell(List<ImportCell> row, int column) =>
      column < row.length ? row[column] : const TextCell('');
}

/// Information de lecture d'un fichier, traduite par l'écran.
sealed class ImportDetail {
  const ImportDetail();
}

final class SeparatorDetail extends ImportDetail {
  const SeparatorDetail(this.separator);
  final String separator;
}

final class EncodingDetail extends ImportDetail {
  const EncodingDetail(this.name);
  final String name;
}

final class RowCountDetail extends ImportDetail {
  const RowCountDetail(this.count);
  final int count;
}

final class HeaderRowDetail extends ImportDetail {
  const HeaderRowDetail();
}

final class SheetDetail extends ImportDetail {
  const SheetDetail(this.name);
  final String name;
}

/// « PDF texte » (lot 2).
final class PdfTextDetail extends ImportDetail {
  const PdfTextDetail();
}

final class PageCountDetail extends ImportDetail {
  const PageCountDetail(this.count);
  final int count;
}

final class OperationCountDetail extends ImportDetail {
  const OperationCountDetail(this.count);
  final int count;
}

/// Échec de lecture d'un fichier.
sealed class ImportReadFailure extends Failure {
  const ImportReadFailure();
}

/// Format non pris en charge (photo, document…).
final class UnsupportedFormat extends ImportReadFailure {
  const UnsupportedFormat();
  @override
  String get code => 'import.unsupported_format';
}

/// Ancien classeur .xls (D-31).
final class LegacyExcelFormat extends ImportReadFailure {
  const LegacyExcelFormat();
  @override
  String get code => 'import.legacy_xls';
}

/// Fichier vide, illisible ou sans ligne de données.
final class UnreadableFile extends ImportReadFailure {
  const UnreadableFile();
  @override
  String get code => 'import.unreadable';
}

/// PDF sans texte (scan ou photo).
final class ScannedPdf extends ImportReadFailure {
  const ScannedPdf();
  @override
  String get code => 'import.scanned_pdf';
}

/// PDF avec du texte, mais sans ligne d'opération reconnue (proposition).
final class NoOperationsFound extends ImportReadFailure {
  const NoOperationsFound();
  @override
  String get code => 'import.no_operations';
}
