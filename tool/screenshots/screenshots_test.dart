import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/preset_categories.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

/// Captures du README, avec des données fictives (jamais celles d'un
/// téléphone) et les vraies polices :
///
/// ```sh
/// flutter test tool/screenshots/screenshots_test.dart --update-goldens
/// ```
///
/// Les images vont dans `docs/images/`. Hors de `test/` : `tool/check.sh`
/// ne les compare pas.
void main() {
  final clock = Clock.fixed(DateTime(2026, 11, 14, 18, 30));
  late PandigoDatabase db;

  Future<void> loadFonts() async {
    for (final (family, files) in [
      (
        PdgFonts.text,
        ['inter/Inter-Regular', 'inter/Inter-Medium', 'inter/Inter-SemiBold'],
      ),
      (
        PdgFonts.display,
        [
          'space_grotesk/SpaceGrotesk-Medium',
          'space_grotesk/SpaceGrotesk-SemiBold',
          'space_grotesk/SpaceGrotesk-Bold',
        ],
      ),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        final bytes = File('assets/fonts/$f.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  }

  setUpAll(loadFonts);

  setUp(() {
    // Trousseau en mémoire, comme dans test/flutter_test_config.dart.
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14, 17, 30).millisecondsSinceEpoch,
    );
  });

  String preset(String key) =>
      presetCategories.firstWhere((p) => p.key == key).id;

  Future<void> seed({required String theme}) async {
    for (final (key, value) in [
      ('onboarding_completed', 'true'),
      ('theme_mode', theme),
    ]) {
      await db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(key: key, value: value, updatedAt: 0),
          );
    }
    final transactions = DriftTransactionRepository(db, clock: clock);
    Future<void> add(
      String category,
      int amount,
      int day,
      String description, {
      FlowType type = FlowType.expense,
      int hour = 12,
    }) => transactions.create(
      TransactionDraft(
        type: type,
        amount: Money(amount, Currency.xof),
        categoryId: preset(category),
        description: description,
        occurredOn: CivilDate(2026, 11, day),
        occurredTime: CivilTime(hour, 15),
      ),
    );
    await add('salary', 350000, 2, 'Salaire', type: FlowType.income);
    await add('freelance', 60000, 9, 'Site web', type: FlowType.income);
    await add('housing', 90000, 3, 'Loyer');
    await add('utilities', 18500, 5, 'Senelec');
    await add('food', 12500, 6, 'Marché Sandaga');
    await add('transport', 3500, 7, 'Taxi');
    await add('communication', 5000, 8, 'Forfait internet');
    await add('food', 8200, 10, 'Courses');
    await add('leisure', 6000, 11, 'Cinéma');
    await add('health', 4300, 12, 'Pharmacie');
    await add('food', 2500, 13, 'Dibiterie');
    await add('transport', 2000, 14, 'Taxi', hour: 9);
    await add('food', 1500, 14, 'Pain', hour: 8);
    await add('shopping', 15000, 14, 'Pagne', hour: 17);
    await add('housing', 90000, 30, 'Loyer');
    final budgets = DriftBudgetRepository(db, clock: clock);
    for (final (key, limit) in [
      ('food', 30000),
      ('transport', 10000),
      ('leisure', 7000),
    ]) {
      await budgets.create(
        categoryId: preset(key),
        period: PeriodKind.monthly,
        limit: Money(limit, Currency.xof),
      );
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> launch(WidgetTester tester, {String theme = 'dark'}) async {
    tester.view.physicalSize = const Size(390, 844) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => seed(theme: theme));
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
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(db.close);
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    // Les icônes SVG se chargent hors du temps simulé.
    await settle(tester);
    await expectLater(
      find.byType(PandigoApp),
      matchesGoldenFile('../../docs/images/$name.png'),
    );
  }

  Future<void> tab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await settle(tester);
  }

  testWidgets('captures en thème sombre', (tester) async {
    await launch(tester);
    await shoot(tester, 'dashboard');
    await tab(tester, 'Historique');
    await shoot(tester, 'history');
    await tab(tester, 'Budgets');
    await shoot(tester, 'budgets');
    await tab(tester, 'Statistiques');
    await shoot(tester, 'statistics');
    await close(tester);
  });

  testWidgets('capture en thème clair', (tester) async {
    await launch(tester, theme: 'light');
    await shoot(tester, 'dashboard_light');
    await close(tester);
  });
}
