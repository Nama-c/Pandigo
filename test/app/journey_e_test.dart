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
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/categories/presentation/categories_page.dart';
import 'package:pandigo/features/categories/presentation/category_edit_page.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:pandigo/features/transactions/presentation/transaction_form_page.dart';

import '../core/database/test_database.dart';

/// Parcours E de la spécification (§6.2) et gestion des catégories (E15
/// minimal, E16, E17, E18), sur une vraie base en mémoire.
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  Future<void> launch(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'onboarding_completed',
              value: 'true',
              updatedAt: 0,
            ),
          ),
    );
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
  }

  /// Accueil → engrenage → Paramètres → Catégories.
  Future<void> openCategories(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    expect(find.text('Paramètres'), findsWidgets);
    expect(find.text('FCFA (XOF)'), findsOneWidget);
    await tapText(tester, 'Catégories');
    expect(find.byType(CategoriesPage), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(db.close);
  }

  Future<void> typeName(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(EditableText), name);
    await tester.pump();
  }

  /// Fait défiler la liste de E16 jusqu'à [text].
  Future<void> scrollTo(WidgetTester tester, String text) async {
    final list = find
        .descendant(
          of: find.byType(CategoriesPage),
          matching: find.byType(Scrollable),
        )
        .first;
    for (var i = 0; i < 10; i++) {
      // Pas encore construite : plus bas dans la liste.
      final y = find.text(text).evaluate().isEmpty
          ? 900.0
          : tester.getCenter(find.text(text).last).dy;
      if (y > 60 && y < 800) break;
      await tester.drag(list, Offset(0, y >= 800 ? -200 : 200));
      await tester.pump();
    }
  }

  /// Touche [text] dans la liste de E16, en la faisant défiler au besoin
  /// (la ligne peut être construite hors de l'écran).
  Future<void> tapInCategories(WidgetTester tester, String text) async {
    await scrollTo(tester, text);
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  /// Remonte la liste de E16 tout en haut.
  Future<void> scrollTop(WidgetTester tester) async {
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CategoriesPage),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);
    await tester.pump();
  }

  Finder backButton() => find.byWidgetPredicate(
    (w) => w is PdgIconButton && w.semanticLabel == 'Retour',
  );

  Future<List<CategoryRow>> customs(WidgetTester tester) async =>
      (await tester.runAsync(
        () => (db.select(
          db.categories,
        )..where((c) => c.presetKey.isNull())).get(),
      ))!;

  testWidgets('E : créer une catégorie depuis les paramètres', (tester) async {
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    expect(find.text('14 actives · aucune personnalisée'), findsOneWidget);
    await tapText(tester, 'Catégories');
    expect(find.text('Dépenses · 9'), findsOneWidget);
    expect(find.text('Revenus · 5'), findsOneWidget);
    expect(find.text('Aucune catégorie personnalisée'), findsOneWidget);

    await tapText(tester, 'Créer une catégorie');
    expect(find.text('Nouvelle catégorie'), findsOneWidget);
    expect(find.text('Nom de la catégorie'), findsOneWidget);
    // Nom vide : message.
    await tapText(tester, 'Créer la catégorie');
    expect(find.text('Donnez un nom à la catégorie.'), findsOneWidget);

    await typeName(tester, '  Tontine ');
    expect(find.text('10/24'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Groupe'));
    await tap(tester, find.bySemanticsLabel('Violet'));
    await tapText(tester, 'Créer la catégorie');

    expect(find.byType(CategoryEditPage), findsNothing);
    expect(find.text('Catégorie « Tontine » créée'), findsOneWidget);
    expect(find.text('Dépenses · 10'), findsOneWidget);
    expect(find.text('Personnalisée · aucune opération'), findsOneWidget);
    final [tontine] = await customs(tester);
    expect(tontine.name, 'Tontine');
    expect(tontine.type, 'expense');
    expect(tontine.iconKey, 'users');
    expect(tontine.colorKey, 'violet');
    await close(tester);
  });

  testWidgets('anti-doublon : même type, sans accents ni casse', (
    tester,
  ) async {
    await launch(tester);
    await openCategories(tester);
    await tap(tester, find.bySemanticsLabel('Nouvelle catégorie'));
    await typeName(tester, 'EDUCATION');
    await tapText(tester, 'Créer la catégorie');
    expect(
      find.text('« Éducation » existe déjà dans vos dépenses.'),
      findsOneWidget,
    );
    // Le même nom est permis dans l'autre type (Q-26, inféré).
    await tapText(tester, 'Revenu');
    await tapText(tester, 'Créer la catégorie');
    expect(find.text('Catégorie « EDUCATION » créée'), findsOneWidget);
    expect(find.text('Revenus · 6'), findsOneWidget);
    await close(tester);
  });

  testWidgets('catégorie Pandigo : nom verrouillé, couleur modifiable', (
    tester,
  ) async {
    await launch(tester);
    await openCategories(tester);
    await tapText(tester, 'Transport');
    expect(find.text('Modifier la catégorie'), findsOneWidget);
    expect(
      find.text(
        'Le nom des catégories Pandigo n’est pas modifiable. L’icône et la '
        'couleur, si.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Le type d’une catégorie existante'), findsOne);
    await tap(tester, find.bySemanticsLabel('Rose'));
    await tapText(tester, 'Enregistrer');
    expect(find.text('Catégorie modifiée'), findsOneWidget);
    final transport = await tester.runAsync(
      () => (db.select(
        db.categories,
      )..where((c) => c.id.equals(presetId('transport')))).getSingle(),
    );
    expect(transport!.colorKey, 'pink');
    expect(transport.name, 'Transport');
    await close(tester);
  });

  testWidgets('archiver (E18), puis restaurer depuis les archivées', (
    tester,
  ) async {
    await tester.runAsync(
      () => DriftTransactionRepository(db, clock: clock).create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(12000, Currency.xof),
          categoryId: presetId('leisure'),
          occurredOn: CivilDate(2026, 11, 13),
          occurredTime: CivilTime(19, 0),
        ),
      ),
    );
    await launch(tester);
    await openCategories(tester);
    expect(find.text('1 opération'), findsOneWidget);
    await tapInCategories(tester, 'Loisirs');
    await tapText(tester, 'Archiver la catégorie');
    expect(find.text('Archiver « Loisirs » ?'), findsOneWidget);
    expect(
      find.text(
        'Elle ne sera plus proposée lors de la saisie. Son opération passée '
        'reste visible dans l’historique, avec cette catégorie. Vous pourrez '
        'la restaurer à tout moment.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Archiver');

    // Retour à E16, archivées dépliées.
    expect(find.byType(CategoryEditPage), findsNothing);
    expect(
      find.text('« Loisirs » archivée · ses opérations restent visibles'),
      findsOneWidget,
    );
    await scrollTop(tester);
    expect(find.text('Dépenses · 8'), findsOneWidget);
    await scrollTo(tester, 'ARCHIVÉES · 1');
    expect(find.text('ARCHIVÉES · 1'), findsOneWidget);
    expect(find.text('1 opération conservée'), findsOneWidget);
    await tapInCategories(tester, 'Masquer');
    expect(find.text('1 opération conservée'), findsNothing);
    await tapInCategories(tester, 'Afficher');

    await tapInCategories(tester, 'Restaurer');
    expect(find.text('« Loisirs » restaurée'), findsOneWidget);
    await scrollTop(tester);
    expect(find.text('Dépenses · 9'), findsOneWidget);
    expect(find.text('ARCHIVÉES · 1'), findsNothing);
    await close(tester);
  });

  testWidgets('doublon archivé : « Restaurer « … » plutôt »', (tester) async {
    await launch(tester);
    await openCategories(tester);
    await tapInCategories(tester, 'Santé');
    await tapText(tester, 'Archiver la catégorie');
    await tapText(tester, 'Archiver');
    await tester.pump(const Duration(seconds: 3));
    await scrollTop(tester);

    await tap(tester, find.bySemanticsLabel('Nouvelle catégorie'));
    await typeName(tester, 'sante');
    await tapText(tester, 'Créer la catégorie');
    expect(
      find.text(
        '« Santé » existe déjà dans vos dépenses, parmi les archivées.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Restaurer « Santé » plutôt');
    expect(find.byType(CategoryEditPage), findsNothing);
    expect(find.text('« Santé » restaurée'), findsOneWidget);
    expect(find.text('Dépenses · 9'), findsOneWidget);
    expect(await customs(tester), isEmpty);
    await close(tester);
  });

  testWidgets('depuis une saisie : type imposé, catégorie sélectionnée', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Ajouter une transaction'));
    await tapText(tester, 'Saisir');
    await tester.scrollUntilVisible(
      find.text('Toutes'),
      200,
      scrollable: find
          .descendant(
            of: find.descendant(
              of: find.byType(TransactionFormPage),
              matching: find.byType(ListView),
            ),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapText(tester, 'Toutes');
    await tester.enterText(find.byType(EditableText).last, 'Cotisation');
    await tester.pump();
    await tapText(tester, 'Créer « Cotisation »');

    expect(find.byType(CategoryEditPage), findsOneWidget);
    expect(
      find.text(
        'Type : Dépense. Défini par la transaction en cours de saisie.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cotisation'), findsWidgets); // Nom prérempli.
    await tapText(tester, 'Créer la catégorie');

    // Retour au formulaire, la nouvelle catégorie choisie.
    expect(find.byType(CategoryEditPage), findsNothing);
    expect(find.byType(TransactionFormPage), findsOneWidget);
    expect(find.text('Catégorie « Cotisation » créée'), findsOneWidget);
    final tile = tester
        .widgetList<PdgCategoryTile>(find.byType(PdgCategoryTile))
        .firstWhere((t) => t.label == 'Cotisation');
    expect(tile.selected, isTrue);
    await close(tester);
  });

  testWidgets('depuis une saisie : doublon actif, « Utiliser « … » »', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Ajouter une transaction'));
    await tapText(tester, 'Saisir');
    await tester.scrollUntilVisible(
      find.text('Toutes'),
      200,
      scrollable: find
          .descendant(
            of: find.descendant(
              of: find.byType(TransactionFormPage),
              matching: find.byType(ListView),
            ),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapText(tester, 'Toutes');
    await tapText(tester, 'Nouvelle');
    await typeName(tester, 'factures');
    await tapText(tester, 'Créer la catégorie');
    await tapText(tester, 'Utiliser « Factures »');
    expect(find.byType(TransactionFormPage), findsOneWidget);
    final tile = tester
        .widgetList<PdgCategoryTile>(find.byType(PdgCategoryTile))
        .firstWhere((t) => t.label == 'Factures');
    expect(tile.selected, isTrue);
    expect(await customs(tester), isEmpty);
    await close(tester);
  });

  testWidgets('paramètres : apparence et accès à la corbeille', (tester) async {
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    // Paramètres est une liste paresseuse.
    await tester.scrollUntilVisible(
      find.text('Vide'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Vide'), findsOneWidget);
    await tapText(tester, 'Clair');
    final theme = await tester.runAsync(
      () => (db.select(
        db.settings,
      )..where((s) => s.key.equals('theme_mode'))).getSingleOrNull(),
    );
    expect(theme?.value, 'light');
    await tester.dragUntilVisible(
      find.text('Corbeille'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.pump(const Duration(seconds: 1));
    await tapText(tester, 'Corbeille');
    expect(find.text('La corbeille est vide'), findsOneWidget);
    await tap(tester, backButton());
    // De retour sur les paramètres, à l'endroit quitté.
    expect(find.text('Corbeille'), findsOneWidget);
    expect(find.text('La corbeille est vide'), findsNothing);
    await close(tester);
  });
}
