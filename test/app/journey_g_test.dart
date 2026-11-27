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
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:riverpod/misc.dart' show Override;

import '../core/database/test_database.dart';

/// Parcours G (§6) : consulter les statistiques (E14, étape 9) sur une vraie
/// base en mémoire, le samedi 14 novembre 2026, et non sur l'historique fictif
/// du prototype.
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
  Future<void> launch(
    WidgetTester tester, {
    List<Override>? repositories,
  }) async {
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
          ...?repositories,
          if (repositories == null)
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

  const n = ' ';
  const sp = ' ';
  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  Future<void> expense(
    String category,
    int amount, {
    CivilDate? on,
    String? description,
    FlowType type = FlowType.expense,
    Currency currency = Currency.xof,
  }) async {
    final repo = DriftTransactionRepository(db, clock: clock);
    await repo.create(
      TransactionDraft(
        type: type,
        amount: Money(amount, currency),
        categoryId: presetId(category),
        occurredOn: on ?? CivilDate(2026, 11, 14),
        occurredTime: CivilTime(9, 0),
        description: description,
      ),
    );
  }

  Future<void> openStats(WidgetTester tester) async {
    await tap(tester, find.text('Statistiques').last);
    expect(find.text('Revenus vs dépenses'), findsOneWidget);
  }

  testWidgets('E14 vide : période, solde nul, répartition vide', (
    tester,
  ) async {
    await launch(tester);
    await openStats(tester);
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('Solde du mois'), findsOneWidget);
    expect(find.text('+0'), findsOneWidget);
    for (final month in ['juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.']) {
      expect(find.text(month), findsOneWidget);
    }
    expect(find.text('Répartition des dépenses'), findsOneWidget);
    expect(
      find.text('Pas encore de dépenses sur cette période.'),
      findsOneWidget,
    );
    expect(find.text('Évolution des dépenses'), findsOneWidget);
    expect(find.text('Cumul au 14 nov. vs octobre'), findsOneWidget);
    expect(find.text('Novembre (au 14)'), findsOneWidget);
    expect(find.text('Octobre (au 14)'), findsOneWidget);
    // Sans dépense en octobre, aucun pourcentage.
    expect(find.textContaining('%'), findsNothing);

    await tapText(tester, 'Semaine');
    expect(find.text('Semaine du 9 au 15 nov.'), findsOneWidget);
    expect(find.text('Solde de la semaine'), findsOneWidget);
    for (final day in [
      'lun.',
      'mar.',
      'mer.',
      'jeu.',
      'ven.',
      'sam.',
      'dim.',
    ]) {
      expect(find.text(day), findsOneWidget);
    }
    expect(find.text('Comparaison hebdomadaire'), findsOneWidget);
    expect(find.text('Dépenses vs semaine précédente'), findsOneWidget);
    expect(find.text('Cette semaine'), findsOneWidget);
    expect(find.text('Semaine précédente'), findsOneWidget);
    await close(tester);
  });

  testWidgets('E14 avec données : mois puis semaine, depuis « Analyser »', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await expense(
        'salary',
        240000,
        type: FlowType.income,
        on: CivilDate(2026, 6, 28),
      );
      await expense('housing', 198000, on: CivilDate(2026, 6, 5));
      await expense('food', 8000, on: CivilDate(2026, 10, 1));
      await expense('transport', 2000, on: CivilDate(2026, 10, 14));
      await expense('leisure', 5000, on: CivilDate(2026, 10, 20));
      await expense(
        'salary',
        250000,
        type: FlowType.income,
        on: CivilDate(2026, 11, 2),
      );
      await expense('leisure', 22600, on: CivilDate(2026, 11, 2));
      await expense('health', 1000, on: CivilDate(2026, 11, 9));
      await expense('transport', 3500, on: CivilDate(2026, 11, 13));
      await expense('food', 8600, description: 'Marché');
      // Planifiée, autre devise : hors des statistiques.
      await expense('food', 7000, on: CivilDate(2026, 11, 20));
      await expense('food', 1250, currency: Currency.eur);
    });
    await launch(tester);
    await tapText(tester, 'Analyser');
    expect(find.text('Revenus vs dépenses'), findsOneWidget);
    expect(
      find.text('Les opérations en EUR ne sont pas comptées ici.'),
      findsOneWidget,
    );

    // Mois : 250 000 − (22 600 + 1 000 + 3 500 + 8 600).
    expect(find.text('+214${n}300'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          '^Revenus et dépenses des six derniers mois. juin : revenus 240${n}000${sp}FCFA, dépenses 198${n}000${sp}FCFA',
        ),
      ),
      findsOneWidget,
    );

    // Répartition : 35 700 au total, de Loisirs à Santé.
    expect(find.bySemanticsLabel('Total 35${n}700 FCFA'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Loisirs, 63 %, 22${n}600${sp}FCFA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Alimentation, 24 %, 8${n}600${sp}FCFA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Transport, 10 %, 3${n}500${sp}FCFA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Santé, 3 %, 1${n}000${sp}FCFA'),
      findsOneWidget,
    );

    // Cumul au 14 : 35 700 contre 10 000 au 14 octobre.
    expect(find.text('+257 %'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Novembre (au 14), 35${n}700${sp}FCFA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Octobre (au 14), 10${n}000${sp}FCFA'),
      findsOneWidget,
    );
    expect(find.text('Novembre'), findsOneWidget);
    expect(find.text('Octobre'), findsOneWidget);

    // Semaine du 9 au 15 : 13 100 contre 22 600 la semaine précédente.
    await tapText(tester, 'Semaine');
    expect(find.text('−13${n}100'), findsOneWidget);
    expect(find.text('−42 %'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Cette semaine, 13${n}100${sp}FCFA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Semaine précédente, 22${n}600${sp}FCFA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Alimentation, 66 %, 8${n}600${sp}FCFA'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('^Loisirs, ')), findsNothing);
    expect(find.text('Évolution des dépenses'), findsNothing);

    // Une nouvelle dépense apparaît aussitôt.
    await tester.runAsync(
      () => expense('food', 900, on: CivilDate(2026, 11, 14)),
    );
    await settle(tester);
    expect(find.text('−14${n}000'), findsOneWidget);
    await close(tester);
  });
}
