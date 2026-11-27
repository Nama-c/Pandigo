import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/import/presentation/import_controller.dart';
import 'package:pandigo/features/import/presentation/import_page.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../core/database/test_database.dart';

/// Sélecteur de fichiers simulé : renvoie [next], garde le modèle enregistré.
final class FakePicker implements ImportFilePicker {
  PickedImportFile? next;
  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<PickedImportFile?> pick() async => next;

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    savedName = fileName;
    savedBytes = bytes;
    return true;
  }
}

/// Relevé d'exemple du prototype (`importSources().csv`).
const releve =
    'Date;Heure;Libellé;Montant (FCFA);Type\n'
    '12/11/2026;14:20;Crédit téléphone;2 000;Débit\n'
    '11/11/2026;10:02;Paiement marchand Auchan;6 500;Débit\n'
    '09/11/2026;18:45;Transfert reçu de M. Diop;15 000;Crédit\n'
    '08/11/2026;09:10;Taxi Yango;2 500;Débit\n'
    '07/11/2026;20:30;Restaurant Le Lagon;8 000;Débit\n'
    '05/11/2026;12:00;Facture eau SDE;6 200;Débit\n'
    '03/11/2026;—;Achat crédit;abc;Débit\n'
    '02/11/2026;16:40;Kiosque Guigon;3 150;Débit\n';

PickedImportFile csvFile([String name = 'releve_orange_money_nov.csv']) =>
    PickedImportFile(
      name: name,
      bytes: Uint8List.fromList(utf8.encode(releve)),
    );

/// Parcours de l'import (ADR-0020, design `ImportGallery`) sur une vraie
/// base en mémoire.
void main() {
  late PandigoDatabase db;
  late FakePicker picker;
  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
    picker = FakePicker();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  Future<void> launch(WidgetTester tester, {bool taxi = true}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'onboarding_completed',
              value: 'true',
              updatedAt: 0,
            ),
          );
      if (!taxi) return;
      // Doublon probable de la ligne « Taxi Yango ».
      await DriftTransactionRepository(db, clock: clock).create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(2500, Currency.xof),
          categoryId: presetId('transport'),
          occurredOn: CivilDate(2026, 11, 8),
          occurredTime: CivilTime(9, 0),
          description: 'Taxi',
        ),
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pandigoOverrides(database: db, log: MemoryDiagnosticsLog()),
          clockProvider.overrideWithValue(clock),
          importFilePickerProvider.overrideWithValue(picker),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
  }

  /// Accueil → Paramètres → Importer des transactions.
  Future<void> openImport(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    // Plus bas dans les paramètres : la liste est construite à la demande.
    await tester.dragUntilVisible(
      find.text('Importer des transactions'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.pump(const Duration(seconds: 1));
    await tapText(tester, 'Importer des transactions');
    expect(find.byType(ImportPage), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    await tester.runAsync(db.close);
  }

  Future<List<TransactionRow>> imported(WidgetTester tester) async =>
      (await tester.runAsync(
        () => (db.select(
          db.transactions,
        )..where((t) => t.source.equals('import'))).get(),
      ))!;

  testWidgets('CSV : colonnes, vérification, classement, import, source', (
    tester,
  ) async {
    await launch(tester);
    await openImport(tester);
    expect(find.text('Importer des transactions'), findsWidgets);
    expect(find.text('Fichier .csv, séparateur « ; » ou « , »'), findsOne);

    picker.next = csvFile();
    await tapText(tester, 'Choisir un fichier');

    // Étape 2 : correspondance automatique.
    expect(find.text('Vérifiez les colonnes'), findsOneWidget);
    expect(find.text('Étape 2 sur 3 · Colonnes'), findsOneWidget);
    expect(find.text('Séparateur « ; »'), findsOneWidget);
    expect(find.text('UTF-8'), findsOneWidget);
    expect(find.text('8 lignes'), findsOneWidget);
    expect(find.text('« Date »'), findsOneWidget);
    expect(find.text('« Montant (FCFA) »'), findsOneWidget);
    expect(find.text('« Type »'), findsOneWidget);
    expect(find.text('« Libellé »'), findsOneWidget);
    expect(find.text('Déduite de la description'), findsOneWidget);
    await tapText(tester, 'Continuer');

    // Étape 3 : vérification.
    expect(find.text('Vérifiez avant d’importer'), findsOneWidget);
    expect(
      find.text('8 lignes lues dans « releve_orange_money_nov.csv »'),
      findsOneWidget,
    );
    expect(find.text('5 prêtes'), findsOneWidget);
    expect(find.text('1 à classer'), findsOneWidget);
    expect(find.text('1 doublon probable'), findsOneWidget);
    expect(find.text('1 erreur'), findsOneWidget);
    expect(
      find.text('Montant illisible (« abc ») : ligne ignorée.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Doublon probable de « Taxi » du 8 nov. : non coché par défaut.',
      ),
      findsOneWidget,
    );
    expect(find.text('Communication'), findsOneWidget);
    expect(find.text('Classez 1 ligne pour continuer'), findsOneWidget);

    // Classer la ligne « Kiosque Guigon » dans Santé (sélecteur E11).
    await tap(tester, find.bySemanticsLabel('Choisir une catégorie'));
    expect(find.text('Choisir une catégorie'), findsWidgets);
    await tapText(tester, 'Santé');
    expect(find.text('Importer 6 transactions'), findsOneWidget);
    await tapText(tester, 'Importer 6 transactions');

    // Fin.
    expect(find.text('6 transactions importées'), findsOneWidget);
    expect(find.text('depuis releve_orange_money_nov.csv'), findsOneWidget);
    expect(find.text('+15 000'), findsOneWidget);
    expect(find.text('−25 850'), findsOneWidget);
    final rows = await imported(tester);
    expect(rows, hasLength(6));
    expect(rows.map((r) => r.importBatchId).toSet(), hasLength(1));
    final kiosk = rows.firstWhere((r) => r.description == 'Kiosque Guigon');
    expect(kiosk.categoryId, presetId('health'));
    expect(kiosk.occurredOn, '2026-11-02');
    expect(kiosk.occurredTime, '16:40');
    final transfer = rows.firstWhere(
      (r) => r.description == 'Transfert reçu de M. Diop',
    );
    expect(transfer.type, 'income');
    expect(transfer.categoryId, presetId('other_income'));

    // Historique, puis la source dans le détail.
    await tapText(tester, 'Voir l’historique');
    expect(find.byType(ImportPage), findsNothing);
    expect(find.text('Transactions'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'kiosque');
    await settle(tester);
    await tapText(tester, 'Kiosque Guigon');
    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Importée · releve_orange_money_nov.csv'), findsOneWidget);
    await close(tester);
  });

  testWidgets('annuler l\'import : le lot va à la corbeille', (tester) async {
    await launch(tester, taxi: false);
    await openImport(tester);
    picker.next = csvFile();
    await tapText(tester, 'Choisir un fichier');
    await tapText(tester, 'Continuer');
    // Exclure la ligne à classer pour pouvoir importer.
    await tap(tester, find.bySemanticsLabel('Exclure Kiosque Guigon'));
    expect(find.text('Importer 6 transactions'), findsOneWidget);
    await tapText(tester, 'Importer 6 transactions');
    expect(await imported(tester), hasLength(6));

    await tapText(tester, 'Annuler cet import');
    expect(
      find.text('Import annulé · 6 transactions placées dans la corbeille'),
      findsOneWidget,
    );
    expect(find.text('Choisir un fichier'), findsOneWidget);
    final rows = await imported(tester);
    expect(rows.every((r) => r.deletedAt != null), isTrue);
    await close(tester);
  });

  testWidgets('colonnes : date ou montant manquant, message', (tester) async {
    await launch(tester);
    await openImport(tester);
    picker.next = csvFile();
    await tapText(tester, 'Choisir un fichier');
    // Toucher « Date » passe aux colonnes suivantes, puis à « aucune ».
    for (var i = 0; i < 5; i++) {
      await tap(tester, find.text('Date').first);
    }
    expect(find.text('— Aucune'), findsOneWidget);
    await tapText(tester, 'Continuer');
    expect(
      find.text('Associez au moins une colonne à la date et au montant.'),
      findsOneWidget,
    );
    expect(find.text('Vérifiez avant d’importer'), findsNothing);
    await close(tester);
  });

  testWidgets('erreurs : ancien Excel, photo ; autre fichier', (tester) async {
    await launch(tester);
    await openImport(tester);
    picker.next = PickedImportFile(
      name: 'comptes.xls',
      bytes: Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0, 0, 0, 0, 0, 0]),
    );
    await tapText(tester, 'Choisir un fichier');
    expect(find.text('Ancien format Excel'), findsOneWidget);
    expect(find.text('comptes.xls'), findsOneWidget);

    picker.next = PickedImportFile(
      name: 'ticket_caisse.jpg',
      bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0, 1, 2]),
    );
    await tapText(tester, 'Choisir un autre fichier');
    expect(find.text('Format non pris en charge'), findsOneWidget);

    picker.next = csvFile();
    await tapText(tester, 'Choisir un autre fichier');
    expect(find.text('Vérifiez les colonnes'), findsOneWidget);
    await close(tester);
  });

  testWidgets('modèle CSV et accès depuis l\'historique vide', (tester) async {
    await launch(tester, taxi: false);
    await tap(tester, find.text('Historique'));
    await tapText(tester, 'ou importer un fichier');
    expect(find.byType(ImportPage), findsOneWidget);
    await tapText(tester, 'Télécharger un modèle CSV');
    expect(picker.savedName, 'pandigo_modele_import.csv');
    expect(
      find.text('Modèle enregistré : pandigo_modele_import.csv'),
      findsOneWidget,
    );
    // Le modèle se relit sans erreur.
    picker.next = PickedImportFile(
      name: picker.savedName!,
      bytes: picker.savedBytes!,
    );
    await tapText(tester, 'Choisir un fichier');
    await tapText(tester, 'Continuer');
    expect(find.text('2 prêtes'), findsOneWidget);
    await close(tester);
  });
}
