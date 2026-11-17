import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:xml/xml.dart';

import '../../../core/error/result.dart';
import '../../transactions/domain/import_batch.dart';
import '../domain/import_table.dart';
import '../domain/pdf_statement.dart';
import 'pdf_text_reader.dart';

/// Extraction du texte d'un PDF ; remplacée dans les tests (PDFium n'y est
/// pas disponible).
typedef PdfGlyphExtractor =
    Future<({List<PdfGlyph> glyphs, int pages})?> Function(Uint8List bytes);

/// Lit un fichier importé, d'après son extension puis son contenu
/// (ADR-0020) : CSV, Excel .xlsx, PDF texte (lot 2).
Future<Result<({ImportTable table, ImportFormat format}), ImportReadFailure>>
readImportFile(
  Uint8List bytes,
  String fileName, {
  int? fallbackYear,
  PdfGlyphExtractor extractPdf = extractPdfGlyphs,
}) async {
  final name = fileName.toLowerCase();
  final isZip = bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;
  final isOle = bytes.length > 8 && bytes[0] == 0xD0 && bytes[1] == 0xCF;
  final isPdf =
      bytes.length > 4 && String.fromCharCodes(bytes.sublist(0, 4)) == '%PDF';
  if (name.endsWith('.pdf') || isPdf) {
    if (!isPdf) return const Err(UnreadableFile());
    final extracted = await extractPdf(bytes);
    if (extracted == null) return const Err(UnreadableFile());
    final lines = groupPdfLines(extracted.glyphs);
    // Sans texte : un scan ou une photo enregistrée en PDF.
    if (lines.isEmpty) return const Err(ScannedPdf());
    final table = parsePdfStatement(
      lines,
      fallbackYear: fallbackYear ?? DateTime.now().year,
      pageCount: extracted.pages,
    );
    return table == null
        ? const Err(NoOperationsFound())
        : Ok((table: table, format: ImportFormat.pdf));
  }
  if (name.endsWith('.xls') || isOle) return const Err(LegacyExcelFormat());
  if (name.endsWith('.xlsx') || isZip) {
    final table = readXlsx(bytes);
    return table == null
        ? const Err(UnreadableFile())
        : Ok((table: table, format: ImportFormat.xlsx));
  }
  if (name.endsWith('.csv') || name.endsWith('.txt') || _looksLikeText(bytes)) {
    final table = readCsv(bytes);
    return table == null
        ? const Err(UnreadableFile())
        : Ok((table: table, format: ImportFormat.csv));
  }
  return const Err(UnsupportedFormat());
}

/// Texte : pas d'octet nul dans les premiers kilo-octets.
bool _looksLikeText(Uint8List bytes) =>
    bytes.isNotEmpty && !bytes.take(4096).contains(0);

// ---------------------------------------------------------------- CSV

/// Lit un CSV : UTF-8 (avec ou sans BOM), sinon Latin-1 ; séparateur « ; »,
/// « , » ou tabulation, détecté sur la première ligne ; première ligne
/// d'en-tête. `null` s'il n'y a ni en-tête ni ligne de données.
ImportTable? readCsv(Uint8List bytes) {
  var start = 0;
  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    start = 3;
  }
  String text;
  String encoding;
  try {
    text = utf8.decode(bytes.sublist(start));
    encoding = 'UTF-8';
  } on FormatException {
    text = latin1.decode(bytes.sublist(start));
    encoding = 'Latin-1';
  }
  final firstLine = text
      .split(RegExp(r'\r\n|\r|\n'))
      .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
  if (firstLine.isEmpty) return null;
  final separator = _detectSeparator(firstLine);
  final rows = Csv(fieldDelimiter: separator, autoDetect: false)
      .decode(text)
      .where((row) => row.any((f) => '$f'.trim().isNotEmpty))
      .toList();
  if (rows.length < 2) return null;
  final headers = [for (final h in rows.first) '$h'.trim()];
  final data = [
    for (final row in rows.skip(1)) [for (final f in row) TextCell('$f')],
  ];
  return ImportTable(
    headers: headers,
    rows: data,
    details: [
      SeparatorDetail(separator == '\t' ? '⇥' : separator),
      EncodingDetail(encoding),
      RowCountDetail(data.length),
      const HeaderRowDetail(),
    ],
  );
}

String _detectSeparator(String line) {
  var best = ';';
  var bestCount = 0;
  for (final candidate in const [';', ',', '\t']) {
    final count = _countOutsideQuotes(line, candidate);
    if (count > bestCount) {
      best = candidate;
      bestCount = count;
    }
  }
  return best;
}

int _countOutsideQuotes(String line, String char) {
  var count = 0;
  var quoted = false;
  for (final c in line.split('')) {
    if (c == '"') quoted = !quoted;
    if (!quoted && c == char) count++;
  }
  return count;
}

// ---------------------------------------------------------------- XLSX

/// Lit la première feuille d'un classeur .xlsx : archive ZIP de fichiers XML
/// (`xl/workbook.xml`, `xl/sharedStrings.xml`, `xl/worksheets/…`). Seules les
/// valeurs des cellules sont lues ; une date reste un nombre (numéro de
/// série), reconnu ensuite dans la colonne de la date. `null` si le
/// classeur est illisible ou sans ligne de données.
ImportTable? readXlsx(Uint8List bytes) {
  try {
    final archive = ZipDecoder().decodeBytes(bytes);
    XmlDocument? xml(String path) {
      final file = archive.findFile(path);
      if (file == null) return null;
      return XmlDocument.parse(utf8.decode(file.content));
    }

    final workbook = xml('xl/workbook.xml');
    if (workbook == null) return null;
    final sheet = workbook.findAllElements('sheet').firstOrNull;
    if (sheet == null) return null;
    final sheetName = sheet.getAttribute('name') ?? '';
    final relationId =
        sheet.getAttribute('r:id') ??
        sheet.attributes
            .where((a) => a.name.local == 'id')
            .map((a) => a.value)
            .firstOrNull;
    var sheetPath = 'xl/worksheets/sheet1.xml';
    final relations = xml('xl/_rels/workbook.xml.rels');
    if (relations != null && relationId != null) {
      final target = relations
          .findAllElements('Relationship')
          .where((r) => r.getAttribute('Id') == relationId)
          .map((r) => r.getAttribute('Target'))
          .firstOrNull;
      if (target != null) {
        sheetPath = target.startsWith('/')
            ? target.substring(1)
            : 'xl/${target.replaceFirst(RegExp(r'^\./'), '')}';
      }
    }

    final shared = [
      for (final si
          in xml('xl/sharedStrings.xml')?.findAllElements('si') ??
              const <XmlElement>[])
        si.findAllElements('t').map((t) => t.innerText).join(),
    ];

    final worksheet = xml(sheetPath);
    if (worksheet == null) return null;
    final grid = <List<ImportCell>>[];
    for (final row in worksheet.findAllElements('row')) {
      final cells = <ImportCell>[];
      for (final c in row.findElements('c')) {
        final column = _columnIndex(c.getAttribute('r')) ?? cells.length;
        while (cells.length < column) {
          cells.add(const TextCell(''));
        }
        cells.add(_cellValue(c, shared));
      }
      if (cells.any((cell) => !cell.isEmpty)) grid.add(cells);
    }
    if (grid.length < 2) return null;
    final headers = [for (final cell in grid.first) cell.display];
    final data = grid.skip(1).toList();
    return ImportTable(
      headers: headers,
      rows: data,
      details: [
        if (sheetName.isNotEmpty) SheetDetail(sheetName),
        RowCountDetail(data.length),
        const HeaderRowDetail(),
      ],
    );
  } on Object {
    return null;
  }
}

/// Colonne d'une référence « C12 » : 2.
int? _columnIndex(String? reference) {
  if (reference == null) return null;
  final letters = RegExp('^[A-Z]+').firstMatch(reference)?[0];
  if (letters == null) return null;
  var index = 0;
  for (final code in letters.codeUnits) {
    index = index * 26 + (code - 64);
  }
  return index - 1;
}

ImportCell _cellValue(XmlElement c, List<String> shared) {
  final type = c.getAttribute('t');
  final value = c.findElements('v').firstOrNull?.innerText;
  switch (type) {
    case 's':
      final i = int.tryParse(value ?? '');
      return TextCell(i != null && i < shared.length ? shared[i] : '');
    case 'inlineStr':
      return TextCell(c.findAllElements('t').map((t) => t.innerText).join());
    case 'str' || 'b' || 'e':
      return TextCell(value ?? '');
    default:
      final number = double.tryParse(value ?? '');
      return number == null ? TextCell(value ?? '') : NumberCell(number);
  }
}
