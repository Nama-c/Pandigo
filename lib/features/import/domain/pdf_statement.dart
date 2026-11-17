import 'package:meta/meta.dart';

import '../../categories/domain/category_name.dart';
import 'import_table.dart';

/// Caractère extrait d'une page PDF, avec sa boîte (coordonnées de la page,
/// origine en bas à gauche : [top] > [bottom]).
@immutable
final class PdfGlyph {
  const PdfGlyph(
    this.char, {
    required this.page,
    required this.left,
    required this.right,
    required this.top,
    required this.bottom,
  });

  final String char;
  final int page;
  final double left;
  final double right;
  final double top;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => top - bottom;
}

/// Mot d'une ligne reconstituée, avec sa position horizontale.
@immutable
final class PdfWord {
  const PdfWord(this.text, this.left, this.right);
  final String text;
  final double left;
  final double right;
  double get center => (left + right) / 2;
}

/// Ligne reconstituée d'une page.
typedef PdfLine = List<PdfWord>;

/// Regroupe les caractères en lignes (même hauteur à la moitié d'une ligne
/// près), puis en mots (espace, ou écart de plus de 0,6 fois la hauteur des
/// caractères), de haut en bas et de gauche à droite.
List<PdfLine> groupPdfLines(List<PdfGlyph> glyphs) {
  final byPage = <int, List<PdfGlyph>>{};
  for (final g in glyphs) {
    if (g.char.trim().isEmpty && g.char != ' ') continue;
    byPage.putIfAbsent(g.page, () => []).add(g);
  }
  final lines = <PdfLine>[];
  for (final page in byPage.keys.toList()..sort()) {
    final rows = <List<PdfGlyph>>[];
    final sorted = byPage[page]!
      ..sort((a, b) => b.centerY.compareTo(a.centerY));
    for (final g in sorted) {
      final row = rows.lastOrNull;
      if (row != null &&
          (row.first.centerY - g.centerY).abs() <=
              (row.first.height <= 0 ? 2 : row.first.height / 2)) {
        row.add(g);
      } else {
        rows.add([g]);
      }
    }
    for (final row in rows) {
      row.sort((a, b) => a.left.compareTo(b.left));
      final words = <PdfWord>[];
      var text = StringBuffer();
      double? left;
      double right = 0;
      void flush() {
        final t = text.toString();
        if (t.trim().isNotEmpty && left != null) {
          words.add(PdfWord(t.trim(), left!, right));
        }
        text = StringBuffer();
        left = null;
      }

      for (final g in row) {
        if (g.char == ' ') {
          flush();
          continue;
        }
        final gap = left == null ? 0 : g.left - right;
        if (left != null && gap > g.height * 0.6) flush();
        left ??= g.left;
        text.write(g.char);
        right = g.right;
      }
      flush();
      if (words.isNotEmpty) lines.add(words);
    }
  }
  return lines;
}

final _date = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})(?:[/.\-](\d{2}|\d{4}))?$');
final _numberPart = RegExp(r'^[+\-−(]?[\d.,]+\)?[+\-−]?$');
final _fullDate = RegExp(r'\b\d{1,2}[/.\-]\d{1,2}[/.\-](\d{4})\b');

/// Colonne de montant repérée dans l'en-tête d'un relevé.
enum _AmountColumn { debit, credit, amount, balance }

/// Relevé bancaire en texte → table d'import (ADR-0020, proposition) :
///
/// - une opération est une ligne qui commence par une date (JJ/MM/AAAA,
///   JJ/MM/AA ou JJ/MM, l'année manquante prise dans le relevé ou
///   [fallbackYear]) et qui contient un montant ; une seconde date (date de
///   valeur) est ignorée ;
/// - si une ligne d'en-tête nomme les colonnes « Débit », « Crédit »,
///   « Montant » ou « Solde », chaque montant est rattaché à la colonne la
///   plus proche : débit = dépense, crédit = revenu, solde ignoré ;
/// - sinon, le premier montant de la ligne est l'opération (un second est le
///   solde) ; son signe ou un mot de la description (« VIR », « SALAIRE »…)
///   en donne le sens ;
/// - une ligne sans date ni montant qui suit une opération complète sa
///   description.
///
/// Renvoie une table « Date, Libellé, Montant, Sens », lue ensuite par les
/// règles communes ; `null` si aucune opération n'est reconnue.
ImportTable? parsePdfStatement(
  List<PdfLine> lines, {
  required int fallbackYear,
  required int pageCount,
}) {
  var year = fallbackYear;
  for (final line in lines) {
    final m = _fullDate.firstMatch(line.map((w) => w.text).join(' '));
    if (m != null) {
      year = int.parse(m[1]!);
      break;
    }
  }

  Map<_AmountColumn, double>? columns;
  final rows = <List<ImportCell>>[];
  List<ImportCell>? last;

  for (final line in lines) {
    final words = line.map((w) => normalizeName(w.text)).toList();
    if (columns == null &&
        words.any((w) => w == 'date' || w.startsWith('date')) &&
        words.any(
          (w) => const ['debit', 'credit', 'montant', 'solde'].contains(w),
        )) {
      columns = {
        for (final (i, w) in words.indexed)
          if (w == 'debit')
            _AmountColumn.debit: line[i].center
          else if (w == 'credit')
            _AmountColumn.credit: line[i].center
          else if (w == 'montant')
            _AmountColumn.amount: line[i].center
          else if (w == 'solde')
            _AmountColumn.balance: line[i].center,
      };
      continue;
    }

    final dateMatch = _date.firstMatch(line.first.text);
    if (dateMatch == null) {
      // Suite de la description de l'opération précédente : avec des
      // colonnes, une ligne entièrement à gauche des montants ; sans
      // colonnes, une ligne sans nombre.
      final firstColumn = columns == null || columns.isEmpty
          ? null
          : columns.values.reduce((a, b) => a < b ? a : b);
      final continuation = firstColumn == null
          ? !line.any((w) => _numberPart.hasMatch(w.text))
          : line.every((w) => w.right < firstColumn - 10);
      if (last != null && continuation && line.length <= 8) {
        final previous = (last[1] as TextCell).text;
        last[1] = TextCell('$previous ${line.map((w) => w.text).join(' ')}');
      }
      continue;
    }
    var start = 1;
    if (line.length > 1 && _date.hasMatch(line[1].text)) start = 2;

    // Montants : suites de mots numériques voisins (« 220 » « 000 »).
    final amounts = <({String text, double center, int index})>[];
    var i = start;
    while (i < line.length) {
      if (!_numberPart.hasMatch(line[i].text) ||
          !RegExp(r'\d').hasMatch(line[i].text)) {
        i++;
        continue;
      }
      final from = i;
      final buffer = StringBuffer(line[i].text);
      var right = line[i].right;
      while (i + 1 < line.length &&
          RegExp(
            r'^\d{3}([.,]\d{1,2})?\)?[+\-−]?$',
          ).hasMatch(line[i + 1].text) &&
          line[i + 1].left - right < (line[i].right - line[i].left) * 1.5 + 6) {
        i++;
        buffer.write(line[i].text);
        right = line[i].right;
      }
      amounts.add((
        text: buffer.toString(),
        center: (line[from].left + right) / 2,
        index: from,
      ));
      i++;
    }
    // Un montant à moins de 3 chiffres sans décimales en début de
    // description est une référence, pas un montant.
    amounts.removeWhere(
      (a) => a.index == start && amounts.length > 1 && a.text.length < 3,
    );
    if (amounts.isEmpty) continue;

    String? amount;
    String direction = '';
    if (columns != null && columns.isNotEmpty) {
      for (final a in amounts) {
        final nearest = columns.entries.reduce(
          (x, y) =>
              (x.value - a.center).abs() <= (y.value - a.center).abs() ? x : y,
        );
        switch (nearest.key) {
          case _AmountColumn.debit:
            amount ??= a.text;
            direction = direction.isEmpty ? 'Débit' : direction;
          case _AmountColumn.credit:
            amount ??= a.text;
            direction = direction.isEmpty ? 'Crédit' : direction;
          case _AmountColumn.amount:
            amount ??= a.text;
          case _AmountColumn.balance:
            break;
        }
      }
      amount ??= amounts.first.text;
    } else {
      amount = amounts.first.text;
    }

    final descriptionEnd = amounts.first.index;
    final description = line
        .sublist(start, descriptionEnd)
        .map((w) => w.text)
        .join(' ');
    if (direction.isEmpty) {
      final signed = amount.contains('-') || amount.contains('−');
      direction = signed
          ? 'Débit'
          : (_creditWords.any(
                  (w) => ' ${normalizeName(description)} '.contains(' $w'),
                )
                ? 'Crédit'
                : 'Débit');
    }
    final dateText = dateMatch[3] == null
        ? '${dateMatch[1]}/${dateMatch[2]}/$year'
        : line.first.text;
    last = [
      TextCell(dateText),
      TextCell(description),
      TextCell(amount.replaceAll(RegExp(r'[+\-−()]'), '')),
      TextCell(direction),
    ];
    rows.add(last);
  }

  if (rows.isEmpty) return null;
  return ImportTable(
    headers: const ['Date', 'Libellé', 'Montant', 'Sens'],
    rows: rows,
    details: [
      const PdfTextDetail(),
      PageCountDetail(pageCount),
      OperationCountDetail(rows.length),
    ],
  );
}

/// Mots d'une opération créditrice dans un relevé sans colonnes ni signe
/// (proposition).
const _creditWords = [
  'vir salaire',
  'salaire',
  'virement recu',
  'vir recu',
  'versement',
  'depot',
  'remise',
  'credit',
  'remboursement',
];
