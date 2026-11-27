import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/data_portability/data/csv_encoding.dart';
import 'package:pandigo/features/data_portability/domain/csv_export.dart';
import 'package:pandigo/features/data_portability/domain/diagnostic_report.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

/// Export CSV (Q-11, D-41) et rapport de diagnostic (ADR-0015, D-42).
void main() {
  Transaction tx({
    required FlowType type,
    required Money amount,
    String category = 'food',
    String? description,
    CivilDate? on,
    CivilTime? at,
  }) => Transaction(
    id: 'tx',
    type: type,
    amount: amount,
    categoryId: category,
    description: description,
    occurredOn: on ?? CivilDate(2026, 11, 14),
    occurredTime: at ?? CivilTime(12, 40),
    source: TransactionSource.manual,
    createdAt: DateTime.utc(2026, 11, 14),
    updatedAt: DateTime.utc(2026, 11, 14),
    deletedAt: null,
  );

  group('montant d\'une cellule', () {
    test('signé, tiret ASCII, sans séparateur de milliers', () {
      expect(
        csvAmount(const Money(8200, Currency.xof), negative: true),
        '-8200',
      );
      expect(
        csvAmount(const Money(250000, Currency.xof), negative: false),
        '250000',
      );
      expect(
        csvAmount(const Money(123456789, Currency.xaf), negative: true),
        '-123456789',
      );
    });

    test('virgule décimale pour EUR et USD', () {
      expect(
        csvAmount(const Money(1250, Currency.eur), negative: true),
        '-12,50',
      );
      expect(csvAmount(const Money(5, Currency.usd), negative: false), '0,05');
      expect(
        csvAmount(const Money(100000, Currency.eur), negative: false),
        '1000,00',
      );
    });
  });

  test('lignes : en-tête, colonnes dans l\'ordre de D-41', () {
    final rows = csvExportRows(
      [
        tx(
          type: FlowType.expense,
          amount: const Money(8200, Currency.xof),
          description: 'Marché',
        ),
        tx(
          type: FlowType.income,
          category: 'salary',
          amount: const Money(250000, Currency.xof),
          on: CivilDate(2026, 11, 2),
          at: CivilTime(9, 0),
        ),
        tx(
          type: FlowType.expense,
          category: 'leisure',
          amount: const Money(1250, Currency.eur),
          description: 'Cinéma',
          at: CivilTime(10, 15),
        ),
      ],
      (id) => switch (id) {
        'food' => 'Alimentation',
        'salary' => 'Salaire',
        _ => 'Loisirs',
      },
    );
    expect(rows, [
      [
        'date',
        'heure',
        'type',
        'categorie',
        'description',
        'montant',
        'devise',
      ],
      [
        '2026-11-14',
        '12:40',
        'depense',
        'Alimentation',
        'Marché',
        '-8200',
        'XOF',
      ],
      ['2026-11-02', '09:00', 'revenu', 'Salaire', '', '250000', 'XOF'],
      ['2026-11-14', '10:15', 'depense', 'Loisirs', 'Cinéma', '-12,50', 'EUR'],
    ]);
  });

  test('nom du fichier', () {
    expect(
      csvExportFileName(CivilDate(2026, 11, 22)),
      'pandigo_transactions_2026-11-22.csv',
    );
  });

  test('encodage : BOM UTF-8, « ; », CRLF, guillemets si besoin', () {
    final bytes = encodeExportCsv([
      ['date', 'description', 'montant'],
      ['2026-11-14', 'Taxi; aéroport', '-3500'],
      ['2026-11-14', 'Dit "vite"', '-100'],
    ]);
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(
      utf8.decode(bytes.skip(3).toList()),
      'date;description;montant\r\n'
      '2026-11-14;"Taxi; aéroport";-3500\r\n'
      '2026-11-14;"Dit ""vite""";-100',
    );
  });

  group('rapport de diagnostic', () {
    const labels = (
      title: 'Pandigo · rapport de diagnostic',
      generatedAt: 'Généré le',
      version: 'Version',
      system: 'Système',
      content: 'Événements techniques seulement.',
      log: 'Journal',
      emptyLog: '(vide)',
    );
    const info = AppInfo(version: '1.0.0', build: '7', system: 'Android 16');
    final at = DateTime(2026, 11, 22, 9, 5);

    test('en-tête et journal', () {
      expect(
        diagnosticReport(
          labels: labels,
          info: info,
          generatedAt: at,
          log: '2026-11-22T08:00:00Z info app.start\n',
        ),
        'Pandigo · rapport de diagnostic\n'
        'Généré le : 2026-11-22 09:05\n'
        'Version : 1.0.0 (7)\n'
        'Système : Android 16\n'
        'Événements techniques seulement.\n'
        '\n'
        'Journal\n'
        '2026-11-22T08:00:00Z info app.start\n',
      );
    });

    test('journal vide', () {
      expect(
        diagnosticReport(labels: labels, info: info, generatedAt: at, log: ''),
        endsWith('Journal\n(vide)\n'),
      );
    });

    test('nom du fichier', () {
      expect(diagnosticFileName(at), 'pandigo_diagnostic_2026-11-22.txt');
    });
  });
}
