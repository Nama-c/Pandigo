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
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/app_update/domain/app_update.dart';
import 'package:pandigo/features/settings/presentation/settings_page.dart';

final class _FakeReleases implements ReleaseSource {
  String? latest = '1.0.3';
  int calls = 0;

  @override
  Future<AppVersion?> latestVersion() async {
    calls++;
    final tag = latest;
    return tag == null ? null : AppVersion.tryParse(tag);
  }
}

/// Écrans bord à bord : le contenu qui défile ne passe pas sous la barre
/// d'état (retour PO du 02/12).
void main() {
  late PandigoDatabase db;
  late _FakeReleases releases;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 12, 2).millisecondsSinceEpoch,
    );
    releases = _FakeReleases();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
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
            releases: releases,
            installedVersion: AppVersion.tryParse('1.0.2'),
          ),
          clockProvider.overrideWithValue(
            Clock.fixed(DateTime(2026, 12, 2, 12)),
          ),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(db.close);
  }

  testWidgets('accueil et paramètres : fond opaque sous la barre d’état', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 120);
    tester.view.viewPadding = const FakeViewPadding(top: 120);
    await launch(tester);

    void expectScrim() {
      final scrims = find.descendant(
        of: find.byType(PdgStatusBarScrim).last,
        matching: find.byType(ColoredBox),
      );
      // Le fond couvre la barre d'état (120 px physiques = 40 dp) et il est
      // dessiné après le contenu.
      expect(tester.getRect(scrims.last), const Rect.fromLTWH(0, 0, 390, 40));
    }

    expect(find.byType(PdgStatusBarScrim), findsWidgets);
    expectScrim();
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    expect(
      find.ancestor(
        of: find.byType(SettingsPage),
        matching: find.byType(PdgStatusBarScrim),
      ),
      findsOneWidget,
    );
    expectScrim();
    await close(tester);
  });
}
