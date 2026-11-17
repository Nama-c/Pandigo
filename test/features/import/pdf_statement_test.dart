import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/import/domain/column_mapping.dart';
import 'package:pandigo/features/import/domain/import_review.dart';
import 'package:pandigo/features/import/domain/import_table.dart';
import 'package:pandigo/features/import/domain/pdf_statement.dart';

/// Caractères d'une ligne de page : chaque morceau commence à sa colonne
/// (x), 5 points par caractère, 10 de haut.
List<PdfGlyph> line(double y, List<(double, String)> parts, {int page = 1}) => [
  for (final (x, text) in parts)
    for (final (i, char) in text.split('').indexed)
      PdfGlyph(
        char,
        page: page,
        left: x + i * 5,
        right: x + i * 5 + 4.5,
        top: y + 10,
        bottom: y,
      ),
];

ImportTable statement(List<List<PdfGlyph>> lines, {int pages = 1}) =>
    parsePdfStatement(
      groupPdfLines([for (final l in lines) ...l]),
      fallbackYear: 2026,
      pageCount: pages,
    )!;

String cell(ImportTable t, int row, int column) =>
    (t.rows[row][column] as TextCell).text;

void main() {
  test('lignes et mots reconstitués par position', () {
    final lines = groupPdfLines([
      ...line(700, [(40, 'Banque'), (100, 'Exemple')]),
      ...line(680, [(40, '01/11/2026'), (110, 'VIR SALAIRE')]),
    ]);
    expect(lines, hasLength(2));
    expect(lines.first.map((w) => w.text), ['Banque', 'Exemple']);
    expect(lines.last.map((w) => w.text), ['01/11/2026', 'VIR', 'SALAIRE']);
  });

  test('relevé à colonnes Débit / Crédit / Solde', () {
    final t = statement([
      line(760, [(40, 'RELEVÉ DE COMPTE · NOVEMBRE 2026')]),
      line(720, [
        (40, 'Date'),
        (100, 'Libellé'),
        (300, 'Débit'),
        (380, 'Crédit'),
        (460, 'Solde'),
      ]),
      line(700, [
        (40, '01/11/2026'),
        (100, 'VIR SALAIRE NOVEMBRE'),
        (380, '220 000'),
        (460, '250 000'),
      ]),
      line(680, [
        (40, '09/11/2026'),
        (100, 'CB ORANGE MONEY'),
        (300, '10 000'),
        (460, '240 000'),
      ]),
      line(668, [(100, 'Réf. 88231 Dakar')]),
      line(650, [
        (40, '11/11'),
        (100, 'RETRAIT DAB PLATEAU'),
        (300, '50 000'),
        (460, '190 000'),
      ]),
      line(630, [
        (40, 'Total des opérations'),
        (300, '60 000'),
        (380, '220 000'),
      ]),
    ]);
    expect(t.headers, ['Date', 'Libellé', 'Montant', 'Sens']);
    expect(t.rows, hasLength(3));
    expect(cell(t, 0, 0), '01/11/2026');
    expect(cell(t, 0, 1), 'VIR SALAIRE NOVEMBRE');
    expect(cell(t, 0, 2), '220000');
    expect(cell(t, 0, 3), 'Crédit');
    expect(cell(t, 1, 1), 'CB ORANGE MONEY Réf. 88231 Dakar');
    expect(cell(t, 1, 3), 'Débit');
    // Année manquante prise dans le relevé.
    expect(cell(t, 2, 0), '11/11/2026');
    expect(cell(t, 2, 2), '50000');
    expect(t.details.whereType<OperationCountDetail>().single.count, 3);
  });

  test('sans en-tête : signe, ou mots d\'un crédit ; solde ignoré', () {
    final t = statement([
      line(700, [(40, '01/11/26'), (100, 'VIR SALAIRE'), (300, '220.000,00')]),
      line(680, [
        (40, '12/11/26'),
        (100, 'PRLV SENELEC'),
        (300, '-18 500'),
        (400, '201 500'),
      ]),
      line(660, [(40, '13/11/26'), (100, 'Achat boutique'), (300, '4 000')]),
    ]);
    expect(t.rows.map((r) => (r[3] as TextCell).text), [
      'Crédit',
      'Débit',
      'Débit',
    ]);
    expect(cell(t, 1, 2), '18500');
  });

  test('date de valeur ignorée ; aucune opération : null', () {
    final t = statement([
      line(700, [
        (40, '03/11/2026'),
        (100, '04/11/2026'),
        (180, 'CB PHARMACIE'),
        (300, '3 150'),
      ]),
    ]);
    expect(cell(t, 0, 1), 'CB PHARMACIE');
    expect(
      parsePdfStatement(
        groupPdfLines(line(700, [(40, 'Conditions générales de banque')])),
        fallbackYear: 2026,
        pageCount: 1,
      ),
      isNull,
    );
  });

  test('de bout en bout avec les règles communes', () {
    final t = statement([
      line(720, [
        (40, 'Date'),
        (100, 'Opération'),
        (300, 'Débit'),
        (380, 'Crédit'),
      ]),
      line(700, [
        (40, '01/11/2026'),
        (100, 'VIR SALAIRE NOVEMBRE'),
        (380, '220 000'),
      ]),
      line(680, [(40, '12/11/2026'), (100, 'PRLV SENELEC'), (300, '18 500')]),
    ]);
    final lines = buildImportLines(
      table: t,
      mapping: autoMapColumns(t.headers),
      currency: Currency.xof,
      categories: const [
        (
          id: 'sal',
          type: FlowType.income,
          name: 'Salaire',
          presetKey: 'salary',
        ),
        (
          id: 'ut',
          type: FlowType.expense,
          name: 'Factures',
          presetKey: 'utilities',
        ),
      ],
      existing: const [],
    );
    expect(lines.map((l) => l.type), [FlowType.income, FlowType.expense]);
    expect(lines.map((l) => l.categoryId), ['sal', 'ut']);
    expect(lines.first.date, CivilDate(2026, 11, 1));
    expect(lines.first.amount, const Money(220000, Currency.xof));
  });
}
