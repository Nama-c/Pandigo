import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/app/router/app_router.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/features/onboarding/presentation/intro_page.dart';
import 'package:pandigo/features/onboarding/presentation/setup_page.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';

import '../core/database/test_database.dart';

/// Parcours A de la spécification (§6.2) : premier lancement, sur une vraie
/// base en mémoire.
void main() {
  late PandigoDatabase db;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
  });

  Future<void> launch(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Sans la détection Android, proposée à part (D-61) :
          // journey_detection_test.dart.
          ...pandigoOverrides(
            database: db,
            log: MemoryDiagnosticsLog(),
            notifications: AndroidNotificationSource(supported: false),
          ),
          clockProvider.overrideWithValue(
            Clock.fixed(DateTime(2026, 11, 14, 12, 40)),
          ),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
  }

  /// Ferme proprement : vide l'arbre, puis la base, hors du temps simulé.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(db.close);
  }

  /// Laisse la base répondre (temps réel), puis avance le temps simulé de
  /// 1,2 s : la page 3 de la présentation s'anime sans fin, `pumpAndSettle`
  /// n'y aboutirait jamais.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  Brightness brightness(WidgetTester tester, Finder finder) =>
      Theme.of(tester.element(finder)).brightness;

  testWidgets('premier lancement complet, avec un premier budget', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('pandigo'), findsOneWidget);
    expect(find.text('Vos finances, en clair.'), findsOneWidget);

    // E01 → E02 : passage automatique après 2,2 s.
    await tester.pump(PdgMotion.splashAutoAdvance);
    await settle(tester);
    expect(find.text('Bienvenue sur Pandigo'), findsOneWidget);
    await tap(tester, 'Commencer');
    expect(find.text('Comprenez vos finances'), findsOneWidget);
    await tap(tester, 'Suivant');
    expect(find.text('Enregistrez sans effort'), findsOneWidget);
    expect(find.text('Passer'), findsNothing); // Pas de « Passer » en page 3.
    await tap(tester, 'Entrer dans Pandigo');

    // E03 étape 1 : devise XOF par défaut, apparence appliquée en direct.
    expect(find.text('Votre devise'), findsOneWidget);
    expect(find.text('Configuration · 1 sur 3'), findsOneWidget);
    expect(brightness(tester, find.text('Votre devise')), Brightness.dark);
    await tap(tester, 'Clair');
    expect(brightness(tester, find.text('Votre devise')), Brightness.light);
    await tap(tester, 'Continuer');

    // Étape 2 : favorites facultatives.
    expect(find.text('Vos catégories favorites'), findsOneWidget);
    expect(find.text('Aucune sélection — c’est facultatif'), findsOneWidget);
    await tap(tester, 'Transport');
    await tap(tester, 'Loisirs');
    expect(find.text('2 sélectionnées'), findsOneWidget);
    await tap(tester, 'Continuer');

    // Étape 3 : validation, puis budget.
    expect(find.text('Un premier budget ?'), findsOneWidget);
    await tap(tester, 'Créer ce budget et commencer');
    expect(
      find.text('Choisissez une catégorie, ou passez cette étape.'),
      findsOneWidget,
    );
    // Favorites d'abord : « Transport » est la première puce.
    final chips = tester
        .widgetList<PdgCategoryChip>(find.byType(PdgCategoryChip))
        .map((chip) => chip.label)
        .take(3);
    expect(chips, ['Transport', 'Loisirs', 'Alimentation']);
    await tap(tester, 'Transport');
    await tap(tester, 'Créer ce budget et commencer');
    expect(find.text('Indiquez une limite supérieure à 0.'), findsOneWidget);
    await tap(tester, '50 000');
    expect(find.text('Indiquez une limite supérieure à 0.'), findsNothing);
    await tester.tap(find.text('Créer ce budget et commencer').last);
    await settle(tester);

    // E05 et toast de bienvenue.
    expect(find.text('Tableau de bord'), findsOneWidget);
    await tester.pump(welcomeToastDelay);
    await settle(tester);
    // Android : la vérification des mises à jour est proposée (D-70).
    expect(find.text('Être prévenu des nouvelles versions ?'), findsOneWidget);
    await tap(tester, 'Plus tard');
    expect(
      find.text('Budget Transport créé · bienvenue sur Pandigo'),
      findsOneWidget,
    );

    final budget = await tester.runAsync(
      () => db.select(db.budgets).getSingle(),
    );
    expect(budget!.limitMinor, 50000);
    expect(budget.currencyCode, 'XOF');
    expect(budget.period, 'monthly');
    expect(budget.categoryId, presetId('transport'));
    final favorites = await tester.runAsync(
      () => (db.select(
        db.categories,
      )..where((c) => c.isFavorite.equals(1))).get(),
    );
    expect(favorites!.map((c) => c.presetKey).toSet(), {
      'transport',
      'leisure',
    });
    await close(tester);
  });

  testWidgets('« Passer la configuration » : accueil et toast de bienvenue', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
    await tap(tester, 'Passer');
    await tap(tester, 'Passer la configuration');
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
    // Sombre tant que rien n'est choisi (D-19).
    expect(brightness(tester, find.text('Tableau de bord')), Brightness.dark);
    await tester.pump(welcomeToastDelay);
    await settle(tester);
    await tap(tester, 'Plus tard');
    expect(find.text('Bienvenue sur Pandigo'), findsOneWidget);
    expect(await tester.runAsync(() => db.select(db.budgets).get()), isEmpty);
    // Refusée : l'application reste hors ligne (D-70).
    final settings = await tester.runAsync(() => db.select(db.settings).get());
    expect(settings!.where((s) => s.key == 'update_check_enabled'), isEmpty);
    await close(tester);
  });

  testWidgets(
    'étape 3 au clavier : boutons au-dessus du clavier, toucher hors du champ',
    (tester) async {
      await launch(tester);
      await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
      await settle(tester);
      await tap(tester, 'Passer');
      await tap(tester, 'Continuer');
      await tap(tester, 'Continuer');
      expect(find.text('Un premier budget ?'), findsOneWidget);
      await tap(tester, 'Transport');

      await tester.showKeyboard(find.byType(EditableText));
      await tester.enterText(find.byType(EditableText), '30000');
      // Clavier numérique d'iPhone : 291 pt de haut sur un écran de 844.
      const keyboard = 291.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
      await settle(tester);

      final create = find.text('Créer ce budget et commencer');
      await tester.ensureVisible(create);
      await settle(tester);
      expect(tester.getRect(create).bottom, lessThan(844 - keyboard));

      // Un toucher hors du champ (sur son surtitre) le quitte et ferme le
      // clavier.
      await tester.tap(find.text('LIMITE'));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
      tester.view.resetViewInsets();
      await settle(tester);

      await tap(tester, 'Créer ce budget et commencer');
      expect(find.text('Tableau de bord'), findsOneWidget);
      final budget = await tester.runAsync(
        () => db.select(db.budgets).getSingle(),
      );
      expect(budget!.limitMinor, 30000);
      await close(tester);
    },
  );

  testWidgets(
    'retours : configuration → présentation page 3 ; étape précédente',
    (tester) async {
      await launch(tester);
      await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
      await settle(tester);
      await tap(tester, 'Passer'); // Présentation → configuration.
      expect(find.byType(SetupPage), findsOneWidget);
      await tap(tester, 'Continuer');
      expect(find.text('Configuration · 2 sur 3'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Retour'));
      await settle(tester);
      expect(find.text('Configuration · 1 sur 3'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Retour'));
      await settle(tester);
      expect(find.byType(SetupPage), findsNothing);
      expect(find.byType(IntroPage), findsOneWidget);
      await close(tester);
    },
  );

  testWidgets('lancement suivant : le splash mène directement à l\'accueil', (
    tester,
  ) async {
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
    await launch(tester);
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Bienvenue sur Pandigo'), findsNothing);
    await close(tester);
  });

  test('l\'application démarre sur le splash', () {
    expect(const PandigoApp().initialLocation, AppRoutes.splash);
  });
}
