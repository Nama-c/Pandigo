import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/features/import/data/file_readers.dart';
import 'package:pandigo/features/import/domain/import_table.dart';
import 'package:pandigo/features/import/domain/pdf_statement.dart';
import 'package:pandigo/features/transactions/domain/import_batch.dart';

Uint8List bytesOf(String text) => Uint8List.fromList(utf8.encode(text));

/// Classeur .xlsx minimal, comme Excel l'écrit : textes partagés, nombres,
/// date en numéro de série, cellule sautée.
Uint8List xlsx() {
  final archive = Archive();
  void add(String path, String content) {
    final data = utf8.encode(content);
    archive.addFile(ArchiveFile(path, data.length, data));
  }

  add('xl/workbook.xml', '''
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
  xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets><sheet name="Novembre" sheetId="1" r:id="rId1"/></sheets>
</workbook>''');
  add('xl/_rels/workbook.xml.rels', '''
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Target="worksheets/sheet1.xml" Type="worksheet"/>
</Relationships>''');
  add('xl/sharedStrings.xml', '''
<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <si><t>Date</t></si><si><t>Description</t></si><si><t>Catégorie</t></si>
  <si><t>Dépense</t></si><si><t>Loyer novembre</t></si><si><r><t>Loge</t></r><r><t>ment</t></r></si>
</sst>''');
  add('xl/worksheets/sheet1.xml', '''
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
    <row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c><c r="C1" t="s"><v>2</v></c><c r="D1" t="s"><v>3</v></c></row>
    <row r="2"><c r="A2"><v>46327</v></c><c r="B2" t="s"><v>4</v></c><c r="C2" t="s"><v>5</v></c><c r="D2"><v>85000</v></c></row>
    <row r="3"><c r="A3"><v>46330</v></c><c r="D3"><v>5000</v></c></row>
  </sheetData>
</worksheet>''');
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  group('CSV', () {
    test('séparateur « ; », UTF-8 avec BOM, guillemets', () {
      final table = readCsv(
        Uint8List.fromList([
          0xEF,
          0xBB,
          0xBF,
          ...utf8.encode(
            'Date;Libellé;Montant (FCFA);Type\r\n'
            '12/11/2026;"Crédit; téléphone";2 000;Débit\r\n'
            '\r\n'
            '09/11/2026;Transfert reçu;15 000;Crédit\r\n',
          ),
        ]),
      )!;
      expect(table.headers, ['Date', 'Libellé', 'Montant (FCFA)', 'Type']);
      expect(table.rows, hasLength(2));
      expect((table.rows.first[1] as TextCell).text, 'Crédit; téléphone');
      expect(table.details.whereType<SeparatorDetail>().single.separator, ';');
      expect(table.details.whereType<EncodingDetail>().single.name, 'UTF-8');
      expect(table.details.whereType<RowCountDetail>().single.count, 2);
    });

    test('séparateur « , » et Latin-1', () {
      final table = readCsv(
        Uint8List.fromList(
          latin1.encode('date,libellé,montant\n01/11/2026,Café,500\n'),
        ),
      )!;
      expect(table.headers, ['date', 'libellé', 'montant']);
      expect((table.rows.single[1] as TextCell).text, 'Café');
      expect(table.details.whereType<EncodingDetail>().single.name, 'Latin-1');
    });

    test('vide ou sans données : illisible', () {
      expect(readCsv(bytesOf('')), isNull);
      expect(readCsv(bytesOf('Date;Montant\n')), isNull);
    });
  });

  test('Excel .xlsx : première feuille, textes partagés, dates en série', () {
    final table = readXlsx(xlsx())!;
    expect(table.headers, ['Date', 'Description', 'Catégorie', 'Dépense']);
    expect(table.rows, hasLength(2));
    expect((table.rows[0][0] as NumberCell).value, 46327);
    expect((table.rows[0][2] as TextCell).text, 'Logement');
    expect((table.rows[1][3] as NumberCell).value, 5000);
    expect(table.rows[1][1].isEmpty, isTrue); // Cellule sautée.
    expect(table.details.whereType<SheetDetail>().single.name, 'Novembre');
  });

  group('choix du lecteur', () {
    test('CSV et Excel', () async {
      final csv = await readImportFile(
        bytesOf('Date;Montant\n01/11/2026;5\n'),
        'releve.csv',
      );
      expect(csv.valueOrNull!.format, ImportFormat.csv);
      final excel = await readImportFile(xlsx(), 'depenses.xlsx');
      expect(excel.valueOrNull!.format, ImportFormat.xlsx);
    });

    test('refus : ancien .xls, photo, fichier illisible', () async {
      expect(
        (await readImportFile(
          Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0, 0, 0, 0, 0, 0]),
          'a.xls',
        )).failureOrNull,
        isA<LegacyExcelFormat>(),
      );
      expect(
        (await readImportFile(
          Uint8List.fromList([0xFF, 0xD8, 0xFF, 0, 1, 2]),
          'ticket.jpg',
        )).failureOrNull,
        isA<UnsupportedFormat>(),
      );
      expect(
        (await readImportFile(bytesOf('Date'), 'vide.csv')).failureOrNull,
        isA<UnreadableFile>(),
      );
      expect(
        (await readImportFile(
          Uint8List.fromList([0x50, 0x4B, 3, 4, 0]),
          'casse.xlsx',
        )).failureOrNull,
        isA<UnreadableFile>(),
      );
    });
  });

  group('PDF (lot 2)', () {
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4 …'));
    List<PdfGlyph> text(double y, String value, [double x = 40]) => [
      for (final (i, c) in value.split('').indexed)
        PdfGlyph(
          c,
          page: 1,
          left: x + i * 5,
          right: x + i * 5 + 4.5,
          top: y + 10,
          bottom: y,
        ),
    ];

    test('texte : relevé lu, format PDF, aucune étape de colonnes', () async {
      final result = await readImportFile(
        pdf,
        'releve_compte_novembre.pdf',
        fallbackYear: 2026,
        extractPdf: (_) async => (
          glyphs: [
            ...text(700, '01/11/2026'),
            ...text(700, 'VIR SALAIRE NOVEMBRE', 110),
            ...text(700, '+220 000', 300),
          ],
          pages: 2,
        ),
      );
      final value = result.valueOrNull!;
      expect(value.format, ImportFormat.pdf);
      expect(value.table.rows, hasLength(1));
      expect(value.table.details.whereType<PageCountDetail>().single.count, 2);
    });

    test('scan sans texte, aucune opération, faux PDF', () async {
      expect(
        (await readImportFile(
          pdf,
          'scan_releve.pdf',
          extractPdf: (_) async => (glyphs: const <PdfGlyph>[], pages: 1),
        )).failureOrNull,
        isA<ScannedPdf>(),
      );
      expect(
        (await readImportFile(
          pdf,
          'conditions.pdf',
          extractPdf: (_) async =>
              (glyphs: text(700, 'Conditions générales'), pages: 1),
        )).failureOrNull,
        isA<NoOperationsFound>(),
      );
      expect(
        (await readImportFile(
          pdf,
          'casse.pdf',
          extractPdf: (_) async => null,
        )).failureOrNull,
        isA<UnreadableFile>(),
      );
      expect(
        (await readImportFile(bytesOf('pas un pdf'), 'faux.pdf')).failureOrNull,
        isA<UnreadableFile>(),
      );
    });
  });
}
