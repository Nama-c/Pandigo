import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/import/domain/category_guess.dart';
import 'package:pandigo/features/import/domain/column_mapping.dart';
import 'package:pandigo/features/import/domain/import_review.dart';
import 'package:pandigo/features/import/domain/import_table.dart';
import 'package:pandigo/features/import/domain/value_parsing.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

ImportCell t(String text) => TextCell(text);

void main() {
  group('dates', () {
    test('formats français, ISO et année sur 2 chiffres', () {
      expect(parseImportDate(t('12/11/2026')), CivilDate(2026, 11, 12));
      expect(parseImportDate(t('1-11-26')), CivilDate(2026, 11, 1));
      expect(parseImportDate(t('05.11.2026')), CivilDate(2026, 11, 5));
      expect(parseImportDate(t('2026-11-09')), CivilDate(2026, 11, 9));
      expect(parseImportDate(t('2026-11-09T18:45:00')), CivilDate(2026, 11, 9));
      expect(parseImportDate(t('31/02/2026')), isNull);
      expect(parseImportDate(t('demain')), isNull);
    });

    test('numéro de série Excel', () {
      expect(parseImportDate(const NumberCell(46337)), CivilDate(2026, 11, 11));
    });

    test('heures', () {
      expect(parseImportTime(t('14:20')), CivilTime(14, 20));
      expect(parseImportTime(t('09/11/2026 18:45')), CivilTime(18, 45));
      expect(parseImportTime(t('8h05')), CivilTime(8, 5));
      expect(parseImportTime(t('—')), isNull);
      expect(parseImportTime(const NumberCell(0.5)), CivilTime(12, 0));
    });
  });

  group('montants', () {
    test('franc CFA : espaces, points de milliers, suffixe', () {
      expect(parseImportAmount(t('2 000'), Currency.xof), 2000);
      expect(parseImportAmount(t('15.000'), Currency.xof), 15000);
      expect(parseImportAmount(t('6 500 FCFA'), Currency.xof), 6500);
      expect(parseImportAmount(t('-3150'), Currency.xof), -3150);
      expect(parseImportAmount(t('−2 500'), Currency.xof), -2500);
      expect(parseImportAmount(t('(8 000)'), Currency.xof), -8000);
      expect(parseImportAmount(t('+220000'), Currency.xof), 220000);
      expect(parseImportAmount(t('1 250,00'), Currency.xof), 1250);
      expect(parseImportAmount(t('abc'), Currency.xof), isNull);
      expect(parseImportAmount(t(''), Currency.xof), isNull);
    });

    test('euro : virgule ou point décimal', () {
      expect(parseImportAmount(t('12,50'), Currency.eur), 1250);
      expect(parseImportAmount(t('1.234,56 €'), Currency.eur), 123456);
      expect(parseImportAmount(t('1,234.56'), Currency.eur), 123456);
      expect(parseImportAmount(t('-0.5'), Currency.eur), -50);
      expect(parseImportAmount(const NumberCell(12.5), Currency.eur), 1250);
    });
  });

  test('sens', () {
    expect(parseImportDirection(t('Débit')), FlowType.expense);
    expect(parseImportDirection(t('CRÉDIT')), FlowType.income);
    expect(parseImportDirection(t('Dépense')), FlowType.expense);
    expect(parseImportDirection(t('Reçu')), FlowType.income);
    expect(parseImportDirection(t('Indemnité')), isNull);
    expect(parseImportDirection(t('')), isNull);
  });

  test('correspondance automatique des colonnes', () {
    final csv = autoMapColumns([
      'Date',
      'Heure',
      'Libellé',
      'Montant (FCFA)',
      'Type',
    ]);
    expect(csv[ImportField.date], 0);
    expect(csv[ImportField.description], 2);
    expect(csv[ImportField.amount], 3);
    expect(csv[ImportField.direction], 4);
    expect(csv[ImportField.category], isNull);
    expect(csv.time, 1);
    expect(csv.isComplete, isTrue);

    final excel = autoMapColumns([
      'Date',
      'Description',
      'Catégorie',
      'Dépense',
    ]);
    expect(excel[ImportField.category], 2);
    expect(excel[ImportField.amount], 3);
    expect(excel[ImportField.direction], isNull);

    expect(autoMapColumns(['A', 'B']).isComplete, isFalse);
    // Toucher une ligne : colonne suivante, puis « aucune ».
    final cycled = csv.cycle(ImportField.direction, 5);
    expect(cycled[ImportField.direction], isNull);
    expect(cycled.cycle(ImportField.direction, 5)[ImportField.direction], 0);
  });

  group('catégorie déduite', () {
    const categories = <GuessableCategory>[
      (
        id: 'food',
        type: FlowType.expense,
        name: 'Alimentation',
        presetKey: 'food',
      ),
      (
        id: 'tr',
        type: FlowType.expense,
        name: 'Transport',
        presetKey: 'transport',
      ),
      (
        id: 'ut',
        type: FlowType.expense,
        name: 'Factures',
        presetKey: 'utilities',
      ),
      (
        id: 'com',
        type: FlowType.expense,
        name: 'Communication',
        presetKey: 'communication',
      ),
      (id: 'he', type: FlowType.expense, name: 'Santé', presetKey: 'health'),
      (id: 'to', type: FlowType.expense, name: 'Tontine', presetKey: null),
      (
        id: 'oi',
        type: FlowType.income,
        name: 'Autres revenus',
        presetKey: 'other_income',
      ),
      (id: 'sal', type: FlowType.income, name: 'Salaire', presetKey: 'salary'),
    ];
    String? guess(
      String text, [
      FlowType type = FlowType.expense,
      String? named,
    ]) => guessCategory(
      type: type,
      categories: categories,
      description: text,
      named: named,
    );

    test('par mots-clés, sans accents ni casse', () {
      expect(guess('Taxi Yango'), 'tr');
      expect(guess('Paiement marchand Auchan'), 'food');
      expect(guess('Facture eau SDE'), 'ut');
      expect(guess('Crédit téléphone'), 'com');
      expect(guess('PHARMACIE Guigon'), 'he');
      expect(guess('Transfert reçu de M. Diop', FlowType.income), 'oi');
      expect(guess('VIR SALAIRE NOVEMBRE', FlowType.income), 'sal');
    });

    test('nom d\'une catégorie, personnalisée comprise', () {
      expect(guess('Cotisation tontine novembre'), 'to');
    });

    test('nom fourni par le fichier d\'abord, dans le bon type', () {
      expect(guess('Essence', FlowType.expense, 'Santé'), 'he');
      expect(guess('Essence', FlowType.expense, 'Inconnue'), 'tr');
      expect(guess('Salaire', FlowType.expense), isNull);
    });

    test('meilleure correspondance, quel que soit l\'ordre des favorites', () {
      // Éducation en favorite, donc avant Alimentation (cas réel du
      // 17/11/2026 : « Courses du marché » classé en Éducation).
      const favoritesFirst = <GuessableCategory>[
        (
          id: 'tr',
          type: FlowType.expense,
          name: 'Transport',
          presetKey: 'transport',
        ),
        (
          id: 'le',
          type: FlowType.expense,
          name: 'Loisirs',
          presetKey: 'leisure',
        ),
        (
          id: 'sh',
          type: FlowType.expense,
          name: 'Shopping',
          presetKey: 'shopping',
        ),
        (
          id: 'ed',
          type: FlowType.expense,
          name: 'Éducation',
          presetKey: 'education',
        ),
        (
          id: 'food',
          type: FlowType.expense,
          name: 'Alimentation',
          presetKey: 'food',
        ),
        (
          id: 'ho',
          type: FlowType.expense,
          name: 'Logement',
          presetKey: 'housing',
        ),
        (
          id: 'ut',
          type: FlowType.expense,
          name: 'Factures',
          presetKey: 'utilities',
        ),
        (
          id: 'co',
          type: FlowType.expense,
          name: 'Communication',
          presetKey: 'communication',
        ),
        (id: 'to', type: FlowType.expense, name: 'tontine', presetKey: null),
      ];
      String? g(String text) => guessCategory(
        type: FlowType.expense,
        categories: favoritesFirst,
        description: text,
      );
      expect(g('Courses du marché'), 'food');
      expect(g('Livres et fournitures'), 'ed');
      expect(g('Frais de scolarité ISM'), 'ed');
      expect(g('Cours de soutien'), 'ed');
      expect(g('Boulangerie petit-déj'), 'food');
      expect(g('Dîner entre amis'), 'food');
      expect(g('Concert'), 'le');
      expect(g('Vêtements Sandaga'), 'sh');
      expect(g('Bus Dakar Dem Dikk'), 'tr');
      expect(g('Essence moto'), 'tr');
      expect(g('Loyer novembre'), 'ho');
      expect(g('Facture électricité Senelec'), 'ut');
      expect(g('Crédit téléphone'), 'co');
      expect(g('Cotisation tontine'), 'to');
    });

    test('mots courts entiers seulement ; sinon à classer', () {
      expect(guess('Achat terrain'), isNull);
      expect(guess('Virement divers'), isNull);
    });
  });

  group('lignes de vérification', () {
    final table = ImportTable(
      headers: const ['Date', 'Heure', 'Libellé', 'Montant (FCFA)', 'Type'],
      rows: [
        [
          t('12/11/2026'),
          t('14:20'),
          t('Crédit téléphone'),
          t('2 000'),
          t('Débit'),
        ],
        [
          t('09/11/2026'),
          t('18:45'),
          t('Transfert reçu'),
          t('15 000'),
          t('Crédit'),
        ],
        [t('08/11/2026'), t('09:10'), t('Taxi Yango'), t('2 500'), t('Débit')],
        [t('03/11/2026'), t('—'), t('Achat divers'), t('abc'), t('Débit')],
        [t('pas une date'), t(''), t('Ligne vide'), t('100'), t('Débit')],
        [t('02/11/2026'), t(''), t('Kiosque'), t('3 150'), t('Débit')],
        [t(''), t(''), t(''), t(''), t('')],
      ],
      details: const [],
    );
    const categories = <GuessableCategory>[
      (
        id: 'tr',
        type: FlowType.expense,
        name: 'Transport',
        presetKey: 'transport',
      ),
      (
        id: 'com',
        type: FlowType.expense,
        name: 'Communication',
        presetKey: 'communication',
      ),
      (
        id: 'oi',
        type: FlowType.income,
        name: 'Autres revenus',
        presetKey: 'other_income',
      ),
    ];
    final taxi = Transaction(
      id: 'existing',
      type: FlowType.expense,
      amount: const Money(2500, Currency.xof),
      categoryId: 'tr',
      description: 'Taxi',
      occurredOn: CivilDate(2026, 11, 8),
      occurredTime: CivilTime(8, 0),
      source: TransactionSource.manual,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      deletedAt: null,
    );
    final lines = buildImportLines(
      table: table,
      mapping: autoMapColumns(table.headers),
      currency: Currency.xof,
      categories: categories,
      existing: [taxi],
    );

    test('statuts : prête, revenu, doublon, erreurs, à classer', () {
      expect(lines, hasLength(6)); // La ligne vide est ignorée.
      final [phone, transfer, dup, badAmount, badDate, kiosk] = lines;
      expect(phone.isReady, isTrue);
      expect(phone.categoryId, 'com');
      expect(phone.time, CivilTime(14, 20));
      expect(phone.amount, const Money(2000, Currency.xof));
      expect(transfer.type, FlowType.income);
      expect(transfer.categoryId, 'oi');
      expect(dup.isDuplicate, isTrue);
      expect(dup.include, isFalse);
      expect(dup.duplicateOf, taxi);
      expect(badAmount.error, isA<UnreadableAmount>());
      expect((badAmount.error! as UnreadableAmount).raw, 'abc');
      expect(badDate.error, isA<UnreadableDate>());
      expect(kiosk.needsCategory, isTrue);
      expect(kiosk.time, isNull);
    });

    test('décompte et brouillon', () {
      final counts = countImportLines(lines);
      expect(counts.ready, 2);
      expect(counts.toClassify, 1);
      expect(counts.duplicates, 1);
      expect(counts.errors, 2);
      expect(counts.selected, 3);
      final draft = lines.first.toDraft();
      expect(draft.source, TransactionSource.import);
      expect(draft.description, 'Crédit téléphone');
      expect(lines.last.copyWith(categoryId: () => 'tr').isReady, isTrue);
    });

    test('sans colonne de sens : le signe décide, sinon dépense', () {
      final signed = ImportTable(
        headers: const ['Date', 'Libellé', 'Montant'],
        rows: [
          [t('01/11/2026'), t('VIR SALAIRE'), t('220 000')],
          [t('09/11/2026'), t('CB ORANGE MONEY'), t('-10 000')],
        ],
        details: const [],
      );
      final signedLines = buildImportLines(
        table: signed,
        mapping: autoMapColumns(signed.headers),
        currency: Currency.xof,
        categories: categories,
        existing: const [],
      );
      expect(signedLines.map((l) => l.type), [
        FlowType.income,
        FlowType.expense,
      ]);
      expect(signedLines.last.amount, const Money(10000, Currency.xof));

      final unsigned = ImportTable(
        headers: const ['Date', 'Montant'],
        rows: [
          [t('01/11/2026'), t('5 000')],
        ],
        details: const [],
      );
      final unsignedLines = buildImportLines(
        table: unsigned,
        mapping: autoMapColumns(unsigned.headers),
        currency: Currency.xof,
        categories: categories,
        existing: const [],
      );
      expect(unsignedLines.single.type, FlowType.expense);
      expect(unsignedLines.single.needsCategory, isTrue);
      expect(
        unsignedLines.single
            .copyWith(categoryId: () => 'tr')
            .toDraft()
            .description,
        isNull,
      );
    });

    test('intervalle de dates pour les doublons', () {
      final range = importDateRange(table, autoMapColumns(table.headers));
      expect(range!.from, CivilDate(2026, 11, 2));
      expect(range.to, CivilDate(2026, 11, 12));
    });
  });
}
