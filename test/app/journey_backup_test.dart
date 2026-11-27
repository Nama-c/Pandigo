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
import 'package:pandigo/features/data_portability/data/backup_codec.dart';
import 'package:pandigo/features/data_portability/data/drift_backup_repository.dart';
import 'package:pandigo/features/data_portability/domain/diagnostic_report.dart';
import 'package:pandigo/features/data_portability/domain/file_sharing.dart';
import 'package:pandigo/features/data_portability/presentation/export_actions.dart';
import 'package:pandigo/features/data_portability/presentation/restore_page.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../core/database/test_database.dart';

/// Feuille de partage simulée : garde le dernier fichier remis.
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

/// Sélecteur de fichier simulé : renvoie [next].
class FakeBackupPicker implements BackupFilePicker {
  PickedBackup? next;

  @override
  Future<PickedBackup?> pick() async => next;
}

/// Sauvegarde chiffrée et restauration par remplacement (étape 12,
/// ADR-0013, D-47 à D-50), sur une vraie base en mémoire.
void main() {
  late PandigoDatabase db;
  late FakeFileSharer sharer;
  late FakeBackupPicker picker;

  setUp(() {
    sharer = FakeFileSharer();
    picker = FakeBackupPicker();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
  });

  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> launch(WidgetTester tester, {bool configured = true}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (configured) {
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
            backupCodec: const BackupCodec(
              argon2: (memoryKiB: 64, iterations: 1, parallelism: 1),
            ),
          ),
          clockProvider.overrideWithValue(clock),
          fileSharerProvider.overrideWithValue(sharer),
          appInfoReaderProvider.overrideWithValue(FakeAppInfoReader()),
          backupFilePickerProvider.overrideWithValue(picker),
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    // Paramètres est une liste paresseuse : faire défiler jusqu'à la ligne.
    if (find.text(text).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text(text),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tap(tester, find.text(text).last);
  }

  Future<void> expense(String description, int amount) =>
      DriftTransactionRepository(db, clock: clock).create(
        TransactionDraft(
          type: FlowType.expense,
          amount: Money(amount, Currency.xof),
          categoryId: presetId('food'),
          occurredOn: CivilDate(2026, 11, 14),
          occurredTime: CivilTime(9, 0),
          description: description,
        ),
      );

  Future<void> fill(WidgetTester tester, int index, String text) async {
    await tester.enterText(find.byType(EditableText).at(index), text);
    await tester.pump();
  }

  Future<List<String?>> descriptions() async => [
    for (final row in await db.select(db.transactions).get()) row.description,
  ];

  const phrase = 'mangue pirogue soleil';

  testWidgets('sauvegarder, puis restaurer avec la sauvegarde de sécurité', (
    tester,
  ) async {
    await tester.runAsync(() => expense('Marché', 8200));
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    await tapText(tester, 'Sauvegarder mes données');
    expect(find.text('Retenez bien votre phrase secrète'), findsOneWidget);

    // Phrase trop courte, puis différente (D-47).
    await fill(tester, 0, 'court');
    await tapText(tester, 'Créer la sauvegarde');
    expect(
      find.text(
        'Au moins 12 caractères. Une phrase de quelques mots est facile à '
        'retenir.',
      ),
      findsOneWidget,
    );
    await fill(tester, 0, phrase);
    await fill(tester, 1, 'mangue pirogue');
    await tapText(tester, 'Créer la sauvegarde');
    expect(find.text('Les deux phrases sont différentes.'), findsOneWidget);
    await fill(tester, 1, phrase);
    await tapText(tester, 'Créer la sauvegarde');
    await settle(tester);
    expect(find.text('Sauvegarde créée · 1 transaction'), findsOneWidget);
    final backup = sharer.shared.single;
    expect(backup.fileName, 'pandigo_sauvegarde_2026-11-14.pandigo');
    expect(utf8.decode(backup.bytes.take(14).toList()), 'PANDIGO-BACKUP');

    // Les données changent.
    await tester.runAsync(() => expense('Taxi', 3500));

    // Restaurer : mauvaise phrase, puis la bonne.
    await tester.pump(const Duration(seconds: 3));
    await tapText(tester, 'Restaurer une sauvegarde');
    picker.next = (name: backup.fileName, bytes: backup.bytes);
    await tapText(tester, 'Choisir le fichier');
    expect(find.text('pandigo_sauvegarde_2026-11-14.pandigo'), findsOneWidget);
    expect(find.text('Créée le 14 nov. 2026'), findsOneWidget);
    await fill(tester, 0, 'pas la bonne phrase');
    await tapText(tester, 'Ouvrir la sauvegarde');
    await settle(tester);
    expect(
      find.text('Phrase secrète incorrecte ou fichier altéré.'),
      findsOneWidget,
    );
    await fill(tester, 0, phrase);
    await tapText(tester, 'Ouvrir la sauvegarde');
    await settle(tester);
    expect(find.text('Sauvegarde du 14 nov. 2026'), findsOneWidget);
    expect(
      find.text(
        '1 transaction · aucune catégorie personnalisée · aucun budget',
      ),
      findsOneWidget,
    );

    // Sauvegarde de sécurité mise en avant (D-49).
    await tapText(tester, 'Sauvegarder d’abord mes données actuelles');
    expect(
      find.text('Sauvegarder d’abord mes données actuelles'),
      findsWidgets,
    );
    await fill(tester, 0, 'une autre phrase sûre');
    await fill(tester, 1, 'une autre phrase sûre');
    await tapText(tester, 'Créer la sauvegarde');
    await settle(tester);
    expect(find.text('Données actuelles sauvegardées'), findsOneWidget);
    expect(sharer.shared, hasLength(2));
    expect(await tester.runAsync(descriptions), hasLength(2));

    await tapText(tester, 'Remplacer mes données');
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Sauvegarde restaurée · 1 transaction'), findsOneWidget);
    expect(await tester.runAsync(descriptions), ['Marché']);
    await close(tester);
  });

  testWidgets('remplacer sans sauvegarder : confirmation', (tester) async {
    final bytes = await tester.runAsync(() async {
      await expense('Marché', 8200);
      return null;
    });
    expect(bytes, isNull);
    await launch(tester);
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    await tapText(tester, 'Sauvegarder mes données');
    await fill(tester, 0, phrase);
    await fill(tester, 1, phrase);
    await tapText(tester, 'Créer la sauvegarde');
    await settle(tester);
    final backup = sharer.shared.single;
    await tester.runAsync(() => expense('Taxi', 3500));

    await tester.pump(const Duration(seconds: 3));
    await tapText(tester, 'Restaurer une sauvegarde');
    picker.next = (name: backup.fileName, bytes: backup.bytes);
    await tapText(tester, 'Choisir le fichier');
    await fill(tester, 0, phrase);
    await tapText(tester, 'Ouvrir la sauvegarde');
    await settle(tester);
    await tapText(tester, 'Remplacer sans sauvegarder');
    expect(find.text('Remplacer sans sauvegarder ?'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(await tester.runAsync(descriptions), hasLength(2));
    await tapText(tester, 'Remplacer sans sauvegarder');
    await tapText(tester, 'Remplacer mes données');
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(await tester.runAsync(descriptions), ['Marché']);
    await close(tester);
  });

  testWidgets('première ouverture : restaurer depuis la présentation (D-48)', (
    tester,
  ) async {
    // Une sauvegarde faite ailleurs.
    const codec = BackupCodec(
      argon2: (memoryKiB: 64, iterations: 1, parallelism: 1),
    );
    final other = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
    final bytes = await tester.runAsync(() async {
      await DriftTransactionRepository(other, clock: clock).create(
        TransactionDraft(
          type: FlowType.expense,
          amount: const Money(8200, Currency.xof),
          categoryId: presetId('food'),
          occurredOn: CivilDate(2026, 11, 14),
          occurredTime: CivilTime(9, 0),
          description: 'Marché',
        ),
      );
      final created = await DriftBackupRepository(
        other,
        clock: clock,
        appInfo: FakeAppInfoReader(),
        codec: codec,
      ).create(phrase);
      await other.close();
      return created.bytes;
    });

    await launch(tester, configured: false);
    expect(find.text('Restaurer une sauvegarde'), findsOneWidget);
    await tapText(tester, 'Restaurer une sauvegarde');

    // Un fichier étranger d'abord.
    picker.next = (name: 'releve.csv', bytes: utf8.encode('date;montant\n'));
    await tapText(tester, 'Choisir le fichier');
    expect(
      find.text('Ce fichier n’est pas une sauvegarde Pandigo.'),
      findsOneWidget,
    );

    picker.next = (name: 'sauvegarde.pandigo', bytes: bytes!);
    await tapText(tester, 'Choisir le fichier');
    await fill(tester, 0, phrase);
    await tapText(tester, 'Ouvrir la sauvegarde');
    await settle(tester);
    // Rien à perdre : pas de sauvegarde de sécurité proposée.
    expect(
      find.text('Sauvegarder d’abord mes données actuelles'),
      findsNothing,
    );
    await tapText(tester, 'Restaurer');
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(await tester.runAsync(descriptions), ['Marché']);
    await close(tester);
  });
}
