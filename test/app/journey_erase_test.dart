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
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/onboarding/presentation/intro_page.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../core/database/test_database.dart';

/// « Effacer toutes les données » (D-39) : des paramètres à la présentation,
/// sur une vraie base en mémoire.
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

  testWidgets('effacer tout ramène à la présentation, base vide', (
    tester,
  ) async {
    final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));
    await tester.runAsync(() async {
      await DriftTransactionRepository(db, clock: clock).create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(3500, Currency.xof),
          categoryId: presetId('transport'),
          occurredOn: CivilDate(2026, 11, 14),
          occurredTime: CivilTime(9, 0),
          description: 'Taxi',
        ),
      );
      await DriftBudgetRepository(db, clock: clock).create(
        categoryId: presetId('food'),
        period: PeriodKind.monthly,
        limit: const Money(10000, Currency.xof),
      );
    });
    await launch(tester);
    expect(find.text('Taxi'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Paramètres'));
    // Dernière ligne des paramètres : construite une fois amenée à l'écran.
    await tester.scrollUntilVisible(
      find.text('Effacer toutes les données'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // Laisse le défilement s'arrêter : un appui pendant l'élan l'arrête
    // seulement.
    await tester.pump(const Duration(seconds: 1));
    await tapText(tester, 'Effacer toutes les données');
    expect(find.text('Effacer toutes les données ?'), findsOneWidget);

    PdgButton confirm() => tester.widget<PdgButton>(
      find.ancestor(
        of: find.text('Tout effacer'),
        matching: find.byType(PdgButton),
      ),
    );
    // Désactivé tant que le mot n'est pas tapé.
    expect(confirm().onPressed, isNull);
    await tester.enterText(find.byType(EditableText), 'effac');
    await tester.pump();
    expect(confirm().onPressed, isNull);

    // « Annuler » ne touche à rien.
    await tapText(tester, 'Annuler');
    expect(find.text('Effacer toutes les données ?'), findsNothing);
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      hasLength(1),
    );

    await tapText(tester, 'Effacer toutes les données');
    await tester.enterText(find.byType(EditableText), ' effacer ');
    await tester.pump();
    expect(confirm().onPressed, isNotNull);
    await tapText(tester, 'Tout effacer');

    expect(find.byType(IntroPage), findsOneWidget);
    expect(find.text('Bienvenue sur Pandigo'), findsOneWidget);
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      isEmpty,
    );
    expect(await tester.runAsync(() => db.select(db.budgets).get()), isEmpty);
    expect(await tester.runAsync(() => db.select(db.settings).get()), isEmpty);
    await close(tester);
  });
}
