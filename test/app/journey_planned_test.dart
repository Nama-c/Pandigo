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
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

/// Opérations à venir (D-65) : ligne « À venir » de E06, liste par date
/// croissante, ouverture du détail et suppression ; sur une vraie base.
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

  Future<void> add(
    String category,
    int amount,
    CivilDate on, {
    String? description,
  }) async {
    await DriftTransactionRepository(db, clock: clock).create(
      TransactionDraft(
        type: FlowType.expense,
        amount: Money(amount, Currency.xof),
        categoryId: preset(category),
        description: description,
        occurredOn: on,
        occurredTime: CivilTime(9, 0),
      ),
    );
  }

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

  testWidgets('aucune opération à venir : pas de ligne', (tester) async {
    await tester.runAsync(() => add('food', 1500, CivilDate(2026, 11, 14)));
    await launch(tester);
    await tapText(tester, 'Historique');
    expect(find.text('À venir'), findsNothing);
    await close(tester);
  });

  testWidgets('ligne « À venir », liste, détail et suppression', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await add('food', 1500, CivilDate(2026, 11, 14), description: 'Pain');
      await add('housing', 75000, CivilDate(2026, 12, 1), description: 'Loyer');
      await add('transport', 3500, CivilDate(2026, 11, 20), description: 'Bus');
    });
    await launch(tester);
    await tapText(tester, 'Historique');
    // Les planifiées ne sont pas dans l'historique (ADR-0008).
    expect(find.text('Loyer'), findsNothing);
    expect(find.text('Pain'), findsOneWidget);
    expect(find.text('À venir'), findsOneWidget);
    expect(find.text('2 opérations · prochaine : 20 nov.'), findsOneWidget);

    await tapText(tester, 'À venir');
    expect(
      find.textContaining('deviennent réalisées seules à leur date'),
      findsOneWidget,
    );
    final bus = tester.getTopLeft(find.text('Bus')).dy;
    final rent = tester.getTopLeft(find.text('Loyer')).dy;
    expect(bus, lessThan(rent));

    // Détail, puis suppression : la ligne disparaît de la liste.
    await tapText(tester, 'Bus');
    await tap(tester, find.bySemanticsLabel('Supprimer'));
    await tapText(tester, 'Mettre à la corbeille');
    expect(find.text('Bus'), findsNothing);
    expect(find.text('Loyer'), findsOneWidget);
    await close(tester);
  });
}
