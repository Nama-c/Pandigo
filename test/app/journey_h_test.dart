import 'dart:convert';
import 'dart:io';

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
import 'package:pandigo/features/data_portability/domain/diagnostic_report.dart';
import 'package:pandigo/features/data_portability/domain/file_sharing.dart';
import 'package:pandigo/features/data_portability/presentation/export_actions.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:riverpod/misc.dart' show Override;

import '../core/database/test_database.dart';

/// Feuille de partage simulée : garde le dernier fichier remis, ou échoue.
class FakeFileSharer implements FileSharer {
  final shared = <({String fileName, List<int> bytes, String mimeType})>[];
  bool fail = false;

  @override
  Future<void> share({
    required String fileName,
    required List<int> bytes,
    required String mimeType,
  }) async {
    if (fail) throw const FileSystemException('disque plein');
    shared.add((fileName: fileName, bytes: bytes, mimeType: mimeType));
  }

  String get lastText => utf8.decode(shared.last.bytes);
}

class FakeAppInfoReader implements AppInfoReader {
  @override
  Future<AppInfo> read() async =>
      const AppInfo(version: '1.0.0', build: '1', system: 'Android 16');
}

/// Parcours H (§6) : exporter l'historique en CSV depuis E06 et E15 (D-41),
/// exporter le rapport de diagnostic (D-42), et les préférences de E15, sur
/// une vraie base en mémoire, le samedi 14 novembre 2026.
void main() {
  late PandigoDatabase db;
  late FakeFileSharer sharer;
  late MemoryDiagnosticsLog log;

  setUp(() {
    sharer = FakeFileSharer();
    log = MemoryDiagnosticsLog();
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
          if (repositories == null) ...pandigoOverrides(database: db, log: log),
          fileSharerProvider.overrideWithValue(sharer),
          appInfoReaderProvider.overrideWithValue(FakeAppInfoReader()),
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

  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  Future<void> expense(
    String category,
    int amount, {
    CivilDate? on,
    String? description,
    CivilTime? at,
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
        occurredTime: at ?? CivilTime(9, 0),
        description: description,
      ),
    );
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    expect(find.text('PRÉFÉRENCES'), findsOneWidget);
  }

  testWidgets('sans transaction : rien à exporter', (tester) async {
    await launch(tester);
    await tapText(tester, 'Historique');
    await tap(tester, find.bySemanticsLabel('Exporter en CSV'));
    expect(
      find.text('Aucune transaction à exporter pour l’instant'),
      findsOneWidget,
    );
    expect(sharer.shared, isEmpty);
    await close(tester);
  });

  testWidgets('export depuis E06 : CSV de D-41, planifiées comprises', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await expense('food', 8200, description: 'Marché', at: CivilTime(12, 40));
      await expense(
        'salary',
        250000,
        type: FlowType.income,
        on: CivilDate(2026, 11, 2),
      );
      await expense(
        'leisure',
        1250,
        currency: Currency.eur,
        description: 'Cinéma; avant-première',
        at: CivilTime(10, 15),
      );
      // Planifiée : exportée (D-41).
      await expense('transport', 3500, on: CivilDate(2026, 11, 20));
      // Supprimée : jamais exportée.
      final repo = DriftTransactionRepository(db, clock: clock);
      final deleted = await repo.create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(999, Currency.xof),
          categoryId: presetId('food'),
          occurredOn: CivilDate(2026, 11, 14),
          occurredTime: CivilTime(8, 0),
          description: 'Supprimée',
        ),
      );
      await repo.delete(deleted.valueOrNull!.id);
    });
    await launch(tester);
    await tapText(tester, 'Historique');
    await tap(tester, find.bySemanticsLabel('Exporter en CSV'));

    expect(find.text('Export CSV prêt · 4 transactions'), findsOneWidget);
    expect(
      sharer.shared.single.fileName,
      'pandigo_transactions_2026-11-14.csv',
    );
    expect(sharer.shared.single.mimeType, 'text/csv');
    expect(sharer.shared.single.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(
      sharer.lastText,
      'date;heure;type;categorie;description;montant;devise\r\n'
      '2026-11-02;09:00;revenu;Salaire;;250000;XOF\r\n'
      '2026-11-14;10:15;depense;Loisirs;"Cinéma; avant-première";-12,50;EUR\r\n'
      '2026-11-14;12:40;depense;Alimentation;Marché;-8200;XOF\r\n'
      '2026-11-20;09:00;depense;Transport;;-3500;XOF',
    );
    await close(tester);
  });

  testWidgets('E15 : export, échec, diagnostic et alertes de budget', (
    tester,
  ) async {
    await tester.runAsync(() => expense('food', 8200));
    await launch(tester);
    await openSettings(tester);

    // Préférences : alertes de budget, activées par défaut.
    expect(find.text('Alertes de budget'), findsOneWidget);
    expect(find.text('À 80 % et en cas de dépassement'), findsOneWidget);
    await tapText(tester, 'Alertes de budget');
    final settings = await tester.runAsync(() => db.select(db.settings).get());
    expect(
      settings!.where((s) => s.key == 'budget_alerts_enabled').single.value,
      'false',
    );

    // Données : « Exporter l'historique ».
    expect(find.text('Fichier CSV · 1 transaction'), findsOneWidget);
    await tapText(tester, 'Exporter l’historique');
    expect(find.text('Export CSV prêt · 1 transaction'), findsOneWidget);
    expect(sharer.shared, hasLength(1));

    // Échec : toast d'échec, journalisé sans détail.
    sharer.fail = true;
    await tester.pump(const Duration(seconds: 3));
    await tapText(tester, 'Exporter l’historique');
    expect(find.text('L’export a échoué. Réessayez.'), findsOneWidget);
    final journal = await tester.runAsync(log.read);
    expect(journal, contains('export.csv_failed'));
    expect(journal, isNot(contains('disque plein')));
    sharer.fail = false;

    // Rapport de diagnostic : version, système et journal, sans montant.
    await tester.pump(const Duration(seconds: 3));
    expect(
      find.text('Fichier texte · aucun montant ni description'),
      findsOneWidget,
    );
    await tapText(tester, 'Exporter un rapport de diagnostic');
    expect(find.text('Rapport de diagnostic prêt'), findsOneWidget);
    expect(sharer.shared.last.fileName, 'pandigo_diagnostic_2026-11-14.txt');
    expect(sharer.shared.last.mimeType, 'text/plain');
    final report = sharer.lastText;
    expect(report, startsWith('Pandigo · rapport de diagnostic\n'));
    expect(report, contains('Version : 1.0.0 (1)\n'));
    expect(report, contains('Système : Android 16\n'));
    expect(report, contains('export.csv_done'));
    expect(report, contains('export.csv_failed'));
    expect(report, isNot(contains('8200')));
    expect(report, isNot(contains('Alimentation')));
    await close(tester);
  });
}
