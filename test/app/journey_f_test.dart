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
import 'package:pandigo/features/budgets/presentation/new_budget_page.dart';
import 'package:pandigo/features/transactions/presentation/transaction_form_page.dart';

/// Parcours F de la spécification (§6.2) : créer un budget (E12 → E13), puis
/// voir son effet dans le formulaire (E09), le toast et les cartes, sur une
/// vraie base en mémoire. Le samedi 14 novembre 2026, comme le prototype.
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

  const n = ' ';
  const sp = ' ';

  /// Ouvre E09 avec une dépense de [keys] en Alimentation, datée du jour.
  Future<void> addFood(WidgetTester tester, List<String> keys) async {
    await openForm(tester);
    await typeAmount(tester, keys);
    await tapText(tester, 'Alimentation');
  }

  testWidgets('F : créer un budget mensuel et suivre sa consommation', (
    tester,
  ) async {
    await launch(tester);
    await tapText(tester, 'Budgets');

    // E12 vide, mensuels par défaut.
    expect(find.text('Aucun budget mensuel'), findsOneWidget);
    expect(
      find.text(
        'Fixez une limite par catégorie. Pandigo vous prévient à 80 % '
        'sans jamais bloquer une saisie.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Créer un budget');
    expect(find.byType(NewBudgetPage), findsOneWidget);

    // Erreurs de E13, dans l'ordre du prototype.
    await tapText(tester, 'Créer le budget');
    expect(find.text('Choisissez une catégorie'), findsOneWidget);
    await tapText(tester, 'Alimentation');
    await tapText(tester, 'Créer le budget');
    expect(find.text('Indiquez une limite supérieure à 0'), findsOneWidget);

    // Raccourci et aperçu « Déjà dépensé ».
    await tapText(tester, '10${n}000');
    expect(
      find.text(
        'Déjà dépensé ce mois-ci : 0${sp}FCFA, soit 0 % de cette limite.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Créer le budget');

    // Retour sur E12 (mensuels) avec le toast.
    expect(find.byType(NewBudgetPage), findsNothing);
    expect(
      find.text('Budget Alimentation créé · 10${n}000${sp}FCFA / mois'),
      findsOneWidget,
    );
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('16 jours restants'), findsOneWidget);
    expect(find.text('0 / 10${n}000${sp}FCFA'), findsOneWidget);
    expect(find.text('10${n}000${sp}FCFA restants'), findsOneWidget);
    final card = tester.widget<PdgBudgetCard>(find.byType(PdgBudgetCard));
    expect(card.todayFraction, closeTo(14 / 30, 1e-9));

    // Dépense de 8 600 : aperçu 0 % → 86 %, toast ambre.
    await addFood(tester, ['8', '6', '0', '0']);
    expect(find.text('Alimentation : 0 % → 86 %'), findsOneWidget);
    await tapText(tester, 'Enregistrer la dépense');
    expect(
      find.text('Dépense enregistrée · Alimentation à 86 %'),
      findsOneWidget,
    );
    expect(
      tester.widget<PdgToastCard>(find.byType(PdgToastCard)).tone,
      PdgToastTone.warn,
    );
    expect(
      find.text('Bientôt atteint · 1${n}400${sp}FCFA restants'),
      findsOneWidget,
    );

    // Dépassement : la saisie reste possible.
    await addFood(tester, ['2', '000']);
    expect(find.text('Alimentation : 86 % → 106 %'), findsOneWidget);
    expect(
      find.text(
        'Dépassement de 600${sp}FCFA. Vous pouvez quand même enregistrer.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Enregistrer la dépense');
    expect(
      find.text('Dépense enregistrée · Alimentation dépassé (106 %)'),
      findsOneWidget,
    );
    expect(
      find.text('Dépassé de 600${sp}FCFA · la saisie reste possible'),
      findsOneWidget,
    );
    expect(find.text('DÉPASSEMENT TOTAL'), findsOneWidget);

    await close(tester);
  });

  testWidgets('F : budget hebdomadaire, « déjà suivi » et aperçu', (
    tester,
  ) async {
    await launch(tester);
    await tapText(tester, 'Budgets');
    await tapText(tester, 'Hebdomadaires');
    expect(find.text('Aucun budget hebdomadaire'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Nouveau budget'));
    // E13 s'ouvre sur la période de E12 : le toast dit « semaine ».
    await tapText(tester, 'Alimentation');
    await tester.enterText(find.byType(EditableText), '15000');
    await settle(tester);
    await tapText(tester, 'Créer le budget');
    expect(
      find.text('Budget Alimentation créé · 15${n}000${sp}FCFA / semaine'),
      findsOneWidget,
    );
    expect(find.text('Semaine du 9 au 15 nov.'), findsOneWidget);
    expect(find.text('1 jour restant'), findsOneWidget);

    // La catégorie est « déjà suivie » sur la semaine, pas sur le mois ;
    // changer de période réinitialise la catégorie.
    await tap(tester, find.bySemanticsLabel('Nouveau budget'));
    final food = find.ancestor(
      of: find.text('Alimentation'),
      matching: find.byType(PdgCategoryTile),
    );
    expect(tester.widget<PdgCategoryTile>(food).unavailable, isTrue);
    expect(find.text('déjà suivi'), findsOneWidget);
    await tapText(tester, 'Mensuel');
    expect(tester.widget<PdgCategoryTile>(food).unavailable, isFalse);
    await tap(tester, find.bySemanticsLabel('Fermer'));

    // Sans budget mensuel, l'aperçu suit l'hebdomadaire (D-35).
    await addFood(tester, ['3', '000']);
    expect(find.text('Alimentation : 0 % → 20 %'), findsOneWidget);
    await close(tester);
  });
}
