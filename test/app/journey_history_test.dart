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
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/features/categories/data/drift_category_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:pandigo/features/transactions/presentation/transaction_detail_page.dart';
import 'package:pandigo/features/transactions/presentation/transaction_form_page.dart';

import '../core/database/test_database.dart';

/// Historique (E06), détail (E07), modification et suppression (D-23), sur
/// une vraie base en mémoire.
void main() {
  late PandigoDatabase db;
  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<String> seed(
    FlowType type,
    int amount,
    String preset,
    CivilDate day,
    CivilTime time, {
    String? description,
  }) async {
    final result = await DriftTransactionRepository(db, clock: clock).create(
      TransactionDraft(
        type: type,
        amount: Money(amount, Currency.xof),
        categoryId: presetId(preset),
        occurredOn: day,
        occurredTime: time,
        description: description,
      ),
    );
    return result.fold((t) => t.id, (f) => throw StateError(f.code));
  }

  Future<void> launch(WidgetTester tester, {bool withData = true}) async {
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
      if (!withData) return;
      await seed(
        FlowType.expense,
        3500,
        'transport',
        CivilDate(2026, 11, 14),
        CivilTime(8, 20),
        description: 'Taxi',
      );
      await seed(
        FlowType.income,
        150000,
        'salary',
        CivilDate(2026, 11, 14),
        CivilTime(9, 0),
      );
      await seed(
        FlowType.expense,
        12000,
        'leisure',
        CivilDate(2026, 11, 13),
        CivilTime(19, 0),
        description: 'Cinéma',
      );
      // Opération planifiée : hors de l'historique jusqu'à son jour.
      await seed(
        FlowType.expense,
        5000,
        'food',
        CivilDate(2026, 11, 20),
        CivilTime(10, 0),
        description: 'Marché',
      );
      await DriftCategoryRepository(
        db,
        clock: clock,
      ).archive(presetId('leisure'));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pandigoOverrides(database: db, log: MemoryDiagnosticsLog()),
          clockProvider.overrideWithValue(clock),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
    await tester.tap(find.text('Historique'));
    await settle(tester);
    expect(find.text('Transactions'), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(db.close);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(EditableText), text);
    await settle(tester);
  }

  testWidgets('groupes par jour, totaux, planifiée exclue, archivée', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('3 opérations'), findsOneWidget);
    // Total entrant et ligne du salaire.
    expect(find.text('+150 000'), findsNWidgets(2));
    // Solde net du jour.
    expect(find.text('+146 500'), findsOneWidget);
    expect(find.text('−15 500'), findsOneWidget);
    expect(find.text('AUJOURD’HUI · SAM. 14 NOV.'), findsOneWidget);
    expect(find.text('HIER · VEN. 13 NOV.'), findsOneWidget);
    expect(find.text('Marché'), findsNothing);
    // Ligne : titre, catégorie (archivée) · heure, montant signé.
    expect(find.text('Taxi'), findsOneWidget);
    expect(find.text('Transport · 08:20'), findsOneWidget);
    expect(find.text('Salaire'), findsOneWidget); // Sans description.
    expect(find.text('Loisirs (archivée) · 19:00'), findsOneWidget);
    expect(find.text('−3 500'), findsOneWidget);
    await close(tester);
  });

  testWidgets('filtres : totaux conditionnels', (tester) async {
    await launch(tester);
    await tap(tester, find.text('Dépenses').first);
    expect(find.text('2 opérations'), findsOneWidget);
    expect(find.text('−15 500'), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
    await tap(tester, find.text('Revenus').first);
    expect(find.text('1 opération'), findsOneWidget);
    // Total, solde du jour et ligne.
    expect(find.text('+150 000'), findsNWidgets(3));
    expect(find.text('Taxi'), findsNothing);
    await close(tester);
  });

  testWidgets('recherche sans accents, puis « Réinitialiser »', (tester) async {
    await launch(tester);
    await search(tester, 'CINEMA');
    expect(find.text('1 opération'), findsOneWidget);
    expect(find.text('Cinéma'), findsOneWidget);
    await search(tester, 'transp'); // Nom de la catégorie.
    expect(find.text('Taxi'), findsOneWidget);
    await search(tester, 'zzz');
    expect(find.text('Aucune transaction trouvée'), findsOneWidget);
    await tap(tester, find.text('Revenus').first);
    await tap(tester, find.text('Réinitialiser'));
    expect(find.text('3 opérations'), findsOneWidget);
    expect(
      tester.widget<PdgChip>(find.widgetWithText(PdgChip, 'Tout')).selected,
      isTrue,
    );
    await close(tester);
  });

  testWidgets('historique vide : « Ajouter une transaction » ouvre E08', (
    tester,
  ) async {
    await launch(tester, withData: false);
    expect(find.text('Votre historique est vide'), findsOneWidget);
    await tap(tester, find.text('Ajouter une transaction').last);
    expect(find.text('Nouvelle transaction'), findsOneWidget);
    await close(tester);
  });

  testWidgets('détail, puis modification : heure conservée, toast', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('Taxi'));
    expect(find.byType(TransactionDetailPage), findsOneWidget);
    expect(find.text('Détail'), findsOneWidget);
    expect(find.text('Dépense'), findsOneWidget);
    expect(find.text('Sam. 14 nov. 2026 · 08:20'), findsOneWidget);
    expect(find.text('FCFA (XOF)'), findsOneWidget);

    await tap(tester, find.text('Modifier'));
    expect(find.byType(TransactionFormPage), findsOneWidget);
    expect(find.text('Modification de « Taxi »'), findsOneWidget);
    expect(find.text('Enregistrer les modifications'), findsOneWidget);
    expect(
      tester.widget<PdgAmountDisplay>(find.byType(PdgAmountDisplay)).amount,
      '3 500',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(PdgAmountKeypad),
        matching: find.text('0'),
      ),
    );
    await tester.pump();
    await tap(tester, find.text('Enregistrer les modifications'));

    // Retour au détail, mis à jour, avec le toast.
    expect(find.byType(TransactionFormPage), findsNothing);
    expect(find.byType(TransactionDetailPage), findsOneWidget);
    expect(find.text('Transaction modifiée'), findsOneWidget);
    final row = await tester.runAsync(
      () => (db.select(
        db.transactions,
      )..where((t) => t.description.equals('Taxi'))).getSingle(),
    );
    expect(row!.amountMinor, 35000);
    expect(row.occurredTime, '08:20');
    await close(tester);
  });

  testWidgets('modification d\'une catégorie archivée : elle reste choisie', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('Cinéma'));
    expect(find.text('Loisirs (archivée)'), findsOneWidget);
    await tap(tester, find.text('Modifier'));
    final tile = tester
        .widgetList<PdgCategoryTile>(find.byType(PdgCategoryTile))
        .first;
    expect(tile.label, 'Loisirs');
    expect(tile.selected, isTrue);
    await close(tester);
  });

  Future<TransactionRow> row(WidgetTester tester, String description) async =>
      (await tester.runAsync(
        () => (db.select(
          db.transactions,
        )..where((t) => t.description.equals(description))).getSingle(),
      ))!;

  /// Met « Taxi » à la corbeille depuis son détail.
  Future<void> trashTaxi(WidgetTester tester) async {
    await tap(tester, find.text('Taxi'));
    await tap(tester, find.text('Supprimer'));
    await tap(tester, find.text('Mettre à la corbeille'));
    // Le toast « Annuler » reste 5 s au-dessus du bas de l'écran.
    await tester.pump(const Duration(seconds: 6));
  }

  testWidgets('suppression : confirmation du design, toast « Annuler »', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('Taxi'));
    await tap(tester, find.text('Supprimer'));
    expect(find.text('Supprimer « Taxi » ?'), findsOneWidget);
    expect(find.text('Transport · Sam. 14 nov. · 08:20'), findsOneWidget);
    expect(find.textContaining('pendant 30 jours'), findsOneWidget);

    // « Annuler » : rien ne change.
    await tap(tester, find.text('Annuler'));
    expect(find.text('Supprimer « Taxi » ?'), findsNothing);
    expect(find.byType(TransactionDetailPage), findsOneWidget);

    await tap(tester, find.text('Supprimer'));
    await tap(tester, find.text('Mettre à la corbeille'));
    expect(find.byType(TransactionDetailPage), findsNothing);
    expect(find.text('Transaction placée dans la corbeille'), findsOneWidget);
    expect(find.text('Taxi'), findsNothing);
    expect(find.text('2 opérations'), findsOneWidget);
    // Suppression logique, compteur de la corbeille.
    expect((await row(tester, 'Taxi')).deletedAt, isNotNull);
    expect(find.bySemanticsLabel('Corbeille, 1 transaction'), findsOneWidget);

    // « Annuler » du toast : la transaction revient.
    await tap(tester, find.text('Annuler'));
    expect(find.text('Suppression annulée'), findsOneWidget);
    expect(find.text('Taxi'), findsOneWidget);
    expect((await row(tester, 'Taxi')).deletedAt, isNull);
    await close(tester);
  });

  testWidgets('corbeille : délai, restaurer une ligne (D-27, D-28)', (
    tester,
  ) async {
    await launch(tester);
    await trashTaxi(tester);
    await tester.pump(const Duration(seconds: 6)); // Fin du toast.
    await tap(tester, find.bySemanticsLabel('Corbeille, 1 transaction'));
    expect(find.text('Corbeille'), findsWidgets);
    expect(find.text('1 TRANSACTION SUPPRIMÉE'), findsOneWidget);
    expect(find.text('Total −3 500 FCFA'), findsOneWidget);
    expect(find.text('Dépense · Transport · sam. 14 nov.'), findsOneWidget);
    expect(
      find.text('Supprimée aujourd’hui à 12:40 · effacée dans 30 jours'),
      findsOneWidget,
    );

    expect(find.bySemanticsLabel('Restaurer Taxi'), findsOneWidget);
    await tap(tester, find.text('Restaurer'));
    expect(find.text('« Taxi » restaurée · 14 nov.'), findsOneWidget);
    expect(find.text('La corbeille est vide'), findsOneWidget);
    expect(find.text('Vider'), findsNothing);
    expect((await row(tester, 'Taxi')).deletedAt, isNull);
    await close(tester);
  });

  testWidgets('corbeille : « Tout restaurer », puis « Vider »', (tester) async {
    await launch(tester);
    await trashTaxi(tester);
    await tap(tester, find.text('Cinéma'));
    await tap(tester, find.text('Supprimer'));
    await tap(tester, find.text('Mettre à la corbeille'));
    await tester.pump(const Duration(seconds: 6));
    await tap(tester, find.bySemanticsLabel('Corbeille, 2 transactions'));
    expect(find.text('2 TRANSACTIONS SUPPRIMÉES'), findsOneWidget);

    await tap(tester, find.text('Tout restaurer'));
    expect(find.text('2 transactions restaurées'), findsOneWidget);
    expect(find.text('La corbeille est vide'), findsOneWidget);

    // Retour à l'historique, puis on remet les deux à la corbeille.
    await tap(
      tester,
      find.byWidgetPredicate(
        (w) => w is PdgIconButton && w.semanticLabel == 'Retour',
      ),
    );
    await trashTaxi(tester);
    await tap(tester, find.text('Cinéma'));
    await tap(tester, find.text('Supprimer'));
    await tap(tester, find.text('Mettre à la corbeille'));
    await tester.pump(const Duration(seconds: 6));
    await tap(tester, find.bySemanticsLabel('Corbeille, 2 transactions'));

    await tap(tester, find.text('Vider'));
    expect(find.text('Vider la corbeille ?'), findsOneWidget);
    expect(
      find.textContaining('Les 2 transactions de la corbeille seront'),
      findsOneWidget,
    );
    await tap(tester, find.text('Supprimer définitivement'));
    expect(
      find.text('Corbeille vidée · 2 transactions supprimées définitivement'),
      findsOneWidget,
    );
    expect(find.text('La corbeille est vide'), findsOneWidget);
    final left = await tester.runAsync(() => db.select(db.transactions).get());
    // Restent le salaire et l'opération planifiée.
    expect(left!.map((t) => t.description), unorderedEquals([null, 'Marché']));
    await close(tester);
  });
}
