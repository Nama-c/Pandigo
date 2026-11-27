import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/preset_categories.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';

/// Cycle de vie d'un budget (D-62 à D-64) : feuille d'actions de E12,
/// modification de la limite dans E13, suspension et reprise, suppression
/// avec « Annuler », corbeille des budgets ; sur une vraie base.
void main() {
  late PandigoDatabase db;
  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14, 11, 40).millisecondsSinceEpoch,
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

  String preset(String key) =>
      presetCategories.firstWhere((p) => p.key == key).id;

  Future<void> launch(WidgetTester tester) async {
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
      final budgets = DriftBudgetRepository(db, clock: clock);
      await budgets.create(
        categoryId: preset('food'),
        period: PeriodKind.monthly,
        limit: const Money(50000, Currency.xof),
      );
      await budgets.create(
        categoryId: preset('transport'),
        period: PeriodKind.monthly,
        limit: const Money(20000, Currency.xof),
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pandigoOverrides(
            database: db,
            log: MemoryDiagnosticsLog(),
            notifications: AndroidNotificationSource(supported: false),
          ),
          clockProvider.overrideWithValue(clock),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    await tester.runAsync(db.close);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  Future<List<BudgetRow>> budgets(WidgetTester tester) async =>
      (await tester.runAsync(() => db.select(db.budgets).get()))!;

  testWidgets('modifier, suspendre, reprendre, supprimer, restaurer', (
    tester,
  ) async {
    await launch(tester);
    await tapText(tester, 'Budgets');
    expect(find.text('Alimentation'), findsOneWidget);

    // Modifier la limite : E13 en modification, catégorie fixe.
    await tapText(tester, 'Alimentation');
    expect(find.text('Modifier la limite'), findsOneWidget);
    await tapText(tester, 'Modifier la limite');
    expect(find.text('Modifier le budget'), findsOneWidget);
    expect(find.text('Choisissez une catégorie'), findsNothing);
    await tester.enterText(find.byType(EditableText), '60000');
    await settle(tester);
    await tapText(tester, 'Enregistrer la limite');
    expect(
      find.textContaining('Budget Alimentation · nouvelle limite'),
      findsOneWidget,
    );
    var rows = await budgets(tester);
    expect(
      rows.firstWhere((b) => b.categoryId == preset('food')).limitMinor,
      60000,
    );

    // Suspendre : la carte passe dans « Suspendus ».
    await tester.pump(const Duration(seconds: 4));
    await tapText(tester, 'Transport');
    await tapText(tester, 'Suspendre');
    expect(find.text('Budget Transport suspendu'), findsOneWidget);
    expect(find.text('SUSPENDUS'), findsOneWidget);
    expect(find.textContaining('Suspendu · limite'), findsOneWidget);

    // Reprendre.
    await tester.pump(const Duration(seconds: 4));
    await tapText(tester, 'Transport');
    expect(
      find.text(
        'Il compte de nouveau toutes les dépenses de la période en cours.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Reprendre');
    expect(find.text('Budget Transport repris'), findsOneWidget);
    expect(find.text('SUSPENDUS'), findsNothing);

    // Supprimer, puis « Annuler » dans le toast.
    await tester.pump(const Duration(seconds: 4));
    await tapText(tester, 'Transport');
    await tapText(tester, 'Supprimer');
    expect(find.text('Supprimer le budget Transport ?'), findsOneWidget);
    await tapText(tester, 'Supprimer');
    expect(find.text('Budget Transport mis à la corbeille'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(find.text('Suppression annulée'), findsOneWidget);
    rows = await budgets(tester);
    expect(rows.every((b) => b.deletedAt == null), isTrue);

    // Supprimer pour de bon, puis restaurer depuis la corbeille (D-64).
    await tester.pump(const Duration(seconds: 6));
    await tapText(tester, 'Transport');
    await tapText(tester, 'Supprimer');
    await tapText(tester, 'Supprimer');
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Transport'), findsNothing);
    await tapText(tester, 'Historique');
    await tap(tester, find.bySemanticsLabel('Corbeille'));
    expect(find.text('BUDGETS'), findsOneWidget);
    expect(find.textContaining('Mensuel · 20'), findsOneWidget);
    expect(find.text('La corbeille est vide'), findsNothing);
    expect(
      find.text('Supprimé aujourd’hui à 12:40 · effacé dans 30 jours'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Restaurer le budget Transport'), findsOne);
    await tapText(tester, 'Restaurer');
    expect(find.text('Budget Transport restauré'), findsOneWidget);
    expect(find.text('BUDGETS'), findsNothing);
    rows = await budgets(tester);
    expect(rows.every((b) => b.deletedAt == null), isTrue);
    await close(tester);
  });

  testWidgets('vider la corbeille efface aussi les budgets (D-64)', (
    tester,
  ) async {
    await launch(tester);
    await tapText(tester, 'Budgets');
    await tapText(tester, 'Transport');
    await tapText(tester, 'Supprimer');
    await tapText(tester, 'Supprimer');
    await tester.pump(const Duration(seconds: 6));
    await tapText(tester, 'Historique');
    await tap(tester, find.bySemanticsLabel('Corbeille'));
    await tap(tester, find.bySemanticsLabel('Vider'));
    expect(
      find.textContaining('L’élément de la corbeille sera supprimé.'),
      findsOneWidget,
    );
    await tapText(tester, 'Supprimer définitivement');
    expect(
      find.text('Corbeille vidée · 1 élément supprimé définitivement'),
      findsOneWidget,
    );
    expect(find.text('La corbeille est vide'), findsOneWidget);
    final rows = await budgets(tester);
    expect(rows.map((b) => b.categoryId), [preset('food')]);
    await close(tester);
  });
}
