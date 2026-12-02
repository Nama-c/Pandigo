import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/app/router/app_router.dart' show welcomeToastDelay;
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/app_update/data/drift_app_update_repository.dart';
import 'package:pandigo/features/app_update/domain/app_update.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';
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

/// Vérification des mises à jour (D-70) : désactivée par défaut, activée
/// dans E15, carte « Nouvelle version » sur E05, « Plus tard ».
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

  Future<void> launch(WidgetTester tester, {bool firstUse = false}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (!firstUse) {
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
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pandigoOverrides(
            database: db,
            log: MemoryDiagnosticsLog(),
            releases: releases,
            // Sans la détection, proposée avant (D-61).
            notifications: AndroidNotificationSource(supported: false),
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

  testWidgets('désactivée par défaut : aucune requête, aucune carte', (
    tester,
  ) async {
    await launch(tester);
    expect(releases.calls, 0);
    expect(find.text('NOUVELLE VERSION'), findsNothing);
    await close(tester);
  });

  testWidgets('activée dans E15 : carte sur E05, puis « Plus tard »', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    final row = find.text('Vérifier les mises à jour');
    final list = find
        .descendant(
          of: find.byType(SettingsPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(row, 200, scrollable: list);
    // La ligne apparaît tout en bas : on la remonte au milieu de l'écran.
    await tester.drag(list, const Offset(0, -300));
    await tester.pump();
    await tap(tester, row);
    await settle(tester);
    expect(releases.calls, 1);
    final rows = await tester.runAsync(() => db.select(db.settings).get());
    final values = {for (final r in rows!) r.key: r.value};
    expect(values[DriftAppUpdateRepository.enabledKey], 'true');
    expect(values[DriftAppUpdateRepository.latestKey], '1.0.3');

    // Retour au tableau de bord (le bouton est remonté hors de l'écran).
    Navigator.of(tester.element(find.byType(SettingsPage))).pop();
    await settle(tester);
    expect(find.text('NOUVELLE VERSION'), findsOneWidget);
    expect(
      find.text('Pandigo 1.0.3 est disponible. Vous avez la version 1.0.2.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Plus tard'));
    expect(find.text('NOUVELLE VERSION'), findsNothing);
    await close(tester);
  });

  testWidgets('proposée à la première ouverture : « Activer » (D-70)', (
    tester,
  ) async {
    await launch(tester, firstUse: true);
    await tap(tester, find.text('Passer').last);
    await tap(tester, find.text('Passer la configuration').last);
    await tester.pump(welcomeToastDelay);
    await settle(tester);
    expect(find.text('Être prévenu des nouvelles versions ?'), findsOneWidget);
    expect(releases.calls, 0);
    await tap(tester, find.text('Activer').last);
    await settle(tester);
    expect(find.text('Être prévenu des nouvelles versions ?'), findsNothing);
    expect(releases.calls, 1);
    expect(find.text('NOUVELLE VERSION'), findsOneWidget);
    await close(tester);
  });
}
