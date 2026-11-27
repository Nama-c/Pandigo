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
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/features/transactions/presentation/transaction_form_page.dart';

import '../core/database/test_database.dart';

/// Parcours B (dépense manuelle) et D (revenu manuel) de la spécification
/// (§6.2), sur une vraie base en mémoire, à partir de l'accueil.
void main() {
  late PandigoDatabase db;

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

  /// Ouvre l'application déjà configurée, sur l'accueil.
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
          clockProvider.overrideWithValue(
            Clock.fixed(DateTime(2026, 11, 14, 12, 40)),
          ),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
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

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  /// FAB + → E08 « Saisir » → E09.
  Future<void> openForm(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Ajouter une transaction'));
    expect(find.text('Nouvelle transaction'), findsOneWidget);
    await tapText(tester, 'Saisir');
    expect(find.byType(TransactionFormPage), findsOneWidget);
  }

  Future<void> typeAmount(WidgetTester tester, List<String> keys) async {
    for (final key in keys) {
      await tester.tap(
        find.descendant(
          of: find.byType(PdgAmountKeypad),
          matching: find.text(key),
        ),
      );
      await tester.pump();
    }
  }

  Future<List<TransactionRow>> transactions(WidgetTester tester) async =>
      (await tester.runAsync(() => db.select(db.transactions).get()))!;

  testWidgets('B : dépense manuelle, de l\'accueil au toast', (tester) async {
    await launch(tester);
    await openForm(tester);

    // Dépense par défaut, première catégorie de dépense sélectionnée.
    expect(find.text('Enregistrer la dépense'), findsOneWidget);
    expect(
      tester
          .widget<PdgCategoryTile>(find.byType(PdgCategoryTile).first)
          .selected,
      isTrue,
    );

    // Montant nul : message, rien d'enregistré.
    await tapText(tester, 'Enregistrer la dépense');
    expect(find.text('Saisissez un montant supérieur à 0'), findsOneWidget);
    expect(await transactions(tester), isEmpty);

    // 0 et 000 en premier sont ignorés.
    String shown() =>
        tester.widget<PdgAmountDisplay>(find.byType(PdgAmountDisplay)).amount;
    await typeAmount(tester, ['0', '000', '3', '5', '000']);
    expect(shown(), '35 000');
    expect(find.text('Saisissez un montant supérieur à 0'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Effacer'));
    await tester.pump();
    expect(shown(), '3 500');

    await tapText(tester, 'Transport');
    await tester.enterText(find.byType(EditableText), 'Taxi');
    await tapText(tester, 'Hier');
    await tapText(tester, 'Enregistrer la dépense');

    // Retour à l'onglet d'origine et toast.
    expect(find.byType(TransactionFormPage), findsNothing);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Dépense enregistrée'), findsOneWidget);

    final [saved] = await transactions(tester);
    expect(saved.type, 'expense');
    expect(saved.amountMinor, 3500);
    expect(saved.currencyCode, 'XOF');
    expect(saved.categoryId, presetId('transport'));
    expect(saved.description, 'Taxi');
    expect(saved.occurredOn, '2026-11-13');
    // Heure courante de la création **[V]**.
    expect(saved.occurredTime, '12:40');
    expect(saved.source, 'manual');
    await close(tester);
  });

  testWidgets('D : revenu manuel, catégorie de revenu par défaut', (
    tester,
  ) async {
    await launch(tester);
    await openForm(tester);
    await tapText(tester, 'Revenu');
    expect(find.text('Enregistrer le revenu'), findsOneWidget);
    final first = tester.widget<PdgCategoryTile>(
      find.byType(PdgCategoryTile).first,
    );
    expect(first.label, 'Salaire');
    expect(first.selected, isTrue);

    await typeAmount(tester, ['1', '5', '0', '000']);
    await tapText(tester, 'Enregistrer le revenu');
    expect(find.text('Revenu enregistré'), findsOneWidget);

    final [saved] = await transactions(tester);
    expect(saved.type, 'income');
    expect(saved.amountMinor, 150000);
    expect(saved.categoryId, presetId('salary'));
    // Description vide : rien n'est stocké, l'affichage prendra le nom de la
    // catégorie (§7.8, règle 3).
    expect(saved.description, isNull);
    expect(saved.occurredOn, '2026-11-14');
    await close(tester);
  });

  testWidgets('« Toutes » ouvre E11 : recherche sans accents, choix', (
    tester,
  ) async {
    await launch(tester);
    await openForm(tester);
    // « Toutes » termine la rangée : on la fait défiler.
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
    expect(find.text('Choisir une catégorie'), findsOneWidget);
    expect(find.text('Dépenses'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, 'EDUC');
    await tester.pump();
    expect(find.text('Éducation'), findsWidgets);
    final pickerTiles = tester
        .widgetList<PdgCategoryTile>(find.byType(PdgCategoryTile))
        .where((tile) => tile.variant == PdgCategoryTileVariant.picker);
    expect(pickerTiles.map((tile) => tile.label), ['Éducation']);
    await tester.enterText(find.byType(EditableText).last, 'zzz');
    await tester.pump();
    expect(
      find.text('Aucune catégorie ne correspond. Vous pouvez la créer.'),
      findsOneWidget,
    );
    expect(find.text('Créer « zzz »'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, 'educ');
    await tester.pump();
    await tap(tester, find.text('Éducation').last);
    expect(find.text('Choisir une catégorie'), findsNothing);
    // La catégorie choisie reste visible dans la rangée, sélectionnée.
    final education = tester
        .widgetList<PdgCategoryTile>(find.byType(PdgCategoryTile))
        .firstWhere((tile) => tile.label == 'Éducation');
    expect(education.selected, isTrue);

    await typeAmount(tester, ['2', '000']);
    await tapText(tester, 'Enregistrer la dépense');
    final [saved] = await transactions(tester);
    expect(saved.categoryId, presetId('education'));
    await close(tester);
  });

  testWidgets('« Autre date » : calendrier, date future planifiée (D-22)', (
    tester,
  ) async {
    await launch(tester);
    await openForm(tester);
    await tapText(tester, 'Autre date');
    expect(find.text('Choisir une date'), findsOneWidget);
    expect(find.text('Novembre 2026'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Mois suivant'));
    expect(find.text('Décembre 2026'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('dimanche 20 décembre 2026'));
    expect(find.text('Choisir une date'), findsNothing);
    expect(find.text('20 déc.'), findsOneWidget);

    await typeAmount(tester, ['5', '000']);
    await tapText(tester, 'Enregistrer la dépense');
    expect(find.text('Dépense planifiée au 20 déc.'), findsOneWidget);
    final [saved] = await transactions(tester);
    expect(saved.occurredOn, '2026-12-20');
    await close(tester);
  });

  testWidgets('« Dicter » est désactivée, « Annuler » ferme E08 (D-25)', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Ajouter une transaction'));
    await tapText(tester, 'Dicter');
    expect(find.text('Nouvelle transaction'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(find.text('Nouvelle transaction'), findsNothing);
    expect(find.byType(TransactionFormPage), findsNothing);
    await close(tester);
  });

  testWidgets('fermer le formulaire : rien n\'est enregistré', (tester) async {
    await launch(tester);
    await openForm(tester);
    await typeAmount(tester, ['9', '000']);
    await tap(tester, find.bySemanticsLabel('Fermer'));
    expect(find.byType(TransactionFormPage), findsNothing);
    expect(await transactions(tester), isEmpty);
    await close(tester);
  });
}
