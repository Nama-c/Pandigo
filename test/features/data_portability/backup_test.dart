import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/result.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/data/drift_category_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/data_portability/data/backup_codec.dart';
import 'package:pandigo/features/data_portability/data/drift_backup_repository.dart';
import 'package:pandigo/features/data_portability/domain/backup.dart';
import 'package:pandigo/features/data_portability/domain/diagnostic_report.dart';
import 'package:pandigo/features/data_portability/domain/file_sharing.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../../core/database/test_database.dart';

class _AppInfo implements AppInfoReader {
  @override
  Future<AppInfo> read() async =>
      const AppInfo(version: '1.0.0', build: '1', system: 'test');
}

/// Paramètres réduits : la mesure réelle est l'essai E-2 (D-51).
const _fast = BackupCodec(
  argon2: (memoryKiB: 64, iterations: 1, parallelism: 1),
);
const _phrase = 'mangue pirogue soleil';

void main() {
  test('règle de la phrase secrète (D-47)', () {
    expect(backupPassphraseIsValid('12345678901'), isFalse);
    expect(backupPassphraseIsValid('  court  mot '), isFalse);
    expect(backupPassphraseIsValid(_phrase), isTrue);
    expect(
      backupFileName(CivilDate(2026, 11, 22)),
      'pandigo_sauvegarde_2026-11-22.pandigo',
    );
  });

  group('conteneur (ADR-0013)', () {
    Future<List<int>> seal() => _fast.seal(
      payload: {'hello': 'Pandigo'},
      schemaVersion: 2,
      appVersion: '1.0.0',
      createdAt: DateTime.utc(2026, 11, 22, 9),
      passphrase: _phrase,
    );

    test('aller-retour et en-tête lisible', () async {
      final bytes = await seal();
      expect(ascii.decode(bytes.take(14).toList()), 'PANDIGO-BACKUP');
      final header = _fast.readHeader(bytes).valueOrNull!.header;
      expect(header.schemaVersion, 2);
      expect(header.salt, hasLength(16));
      expect(header.nonce, hasLength(12));
      expect(header.createdAt, DateTime.utc(2026, 11, 22, 9).toLocal());
      final opened = await _fast.open(bytes, _phrase);
      expect(opened.valueOrNull!.payload, {'hello': 'Pandigo'});
      // Rien du contenu n'apparaît en clair.
      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('hello')),
      );
    });

    test('sel et nonce nouveaux à chaque sauvegarde', () async {
      final a = _fast.readHeader(await seal()).valueOrNull!.header;
      final b = _fast.readHeader(await seal()).valueOrNull!.header;
      expect(a.salt, isNot(b.salt));
      expect(a.nonce, isNot(b.nonce));
    });

    test('mauvaise phrase et altération : même erreur', () async {
      final bytes = await seal();
      expect(
        (await _fast.open(bytes, 'pas la bonne phrase')).failureOrNull,
        isA<BackupWrongPassphraseOrCorrupt>(),
      );
      // Un octet de la charge utile modifié.
      final payload = List<int>.of(bytes)..[bytes.length - 20] ^= 1;
      expect(
        (await _fast.open(payload, _phrase)).failureOrNull,
        isA<BackupWrongPassphraseOrCorrupt>(),
      );
      // L'en-tête est authentifié : changer sa date fait échouer.
      final text = latin1.decode(bytes);
      final forged = latin1.encode(
        text.replaceFirst('2026-11-22T09', '2026-11-23T09'),
      );
      expect(
        (await _fast.open(forged, _phrase)).failureOrNull,
        isA<BackupWrongPassphraseOrCorrupt>(),
      );
    });

    test('fichier étranger ou format plus récent', () async {
      expect(
        _fast.readHeader(utf8.encode('date;montant\n2026-11-22;-8200')),
        isA<Err<Object, BackupFailure>>().having(
          (e) => e.failure,
          'erreur',
          isA<BackupNotPandigo>(),
        ),
      );
      final text = latin1.decode(await seal());
      final newer = latin1.encode(
        text.replaceFirst('"format":1', '"format":9'),
      );
      expect(_fast.readHeader(newer).failureOrNull, isA<BackupTooNew>());
    });
  });

  group('DriftBackupRepository', () {
    late TestClock time;
    late PandigoDatabase db;
    late DriftBackupRepository repo;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      repo = DriftBackupRepository(
        db,
        clock: time.clock,
        appInfo: _AppInfo(),
        codec: _fast,
      );
    });
    tearDown(() => db.close());

    Future<void> seed() async {
      final categories = DriftCategoryRepository(db, clock: time.clock);
      final tontine = (await categories.create(
        type: FlowType.expense,
        name: 'Tontine',
        iconKey: 'users',
        colorKey: 'teal',
      )).valueOrNull!;
      final txs = DriftTransactionRepository(db, clock: time.clock);
      TransactionDraft draft(String category, int amount, {FlowType? type}) =>
          TransactionDraft(
            type: type ?? FlowType.expense,
            amount: Money(amount, Currency.xof),
            categoryId: category,
            occurredOn: CivilDate(2026, 11, 14),
            occurredTime: CivilTime(9, 0),
            description: 'Marché',
          );
      await txs.create(draft(presetId('food'), 8200));
      await txs.create(draft(tontine.id, 10000));
      await txs.create(
        draft(presetId('salary'), 250000, type: FlowType.income),
      );
      final deleted = (await txs.create(
        draft(presetId('food'), 1),
      )).valueOrNull!;
      await txs.delete(deleted.id);
      await DriftBudgetRepository(db, clock: time.clock).create(
        categoryId: presetId('food'),
        period: PeriodKind.monthly,
        limit: const Money(50000, Currency.xof),
      );
      for (final (key, value) in [
        ('main_currency', 'XOF'),
        ('theme_mode', 'light'),
        ('auto_lock_delay', 'immediate'),
      ]) {
        await db.customStatement(
          'INSERT INTO settings ("key", value, updated_at) VALUES (?, ?, 0)',
          [key, value],
        );
      }
    }

    Future<List<Map<String, Object?>>> dump(String table) async => [
      for (final row
          in await db.customSelect('SELECT * FROM $table ORDER BY 1').get())
        row.data,
    ];

    test('aller-retour complet, réglages de l\'appareil gardés', () async {
      expect(await repo.hasData(), isFalse);
      await seed();
      expect(await repo.hasData(), isTrue);
      final before = {
        for (final t in DriftBackupRepository.tables)
          if (t != 'settings') t: await dump(t),
      };
      final created = await repo.create(_phrase);
      expect(created.transactions, 3);

      // Les données changent, puis la sauvegarde les remplace.
      await db.eraseAllData();
      await db.customStatement(
        'INSERT INTO settings ("key", value, updated_at) '
        "VALUES ('auto_lock_delay', 'never', 0)",
      );
      final opened = (await repo.open(created.bytes, _phrase)).valueOrNull!;
      expect(opened.summary.transactions, 3);
      expect(opened.summary.customCategories, 1);
      expect(opened.summary.budgets, 1);
      expect(opened.summary.createdAt, time.current);
      // Ouvrir ne modifie rien.
      expect(await repo.hasData(), isFalse);

      expect(await repo.restore(opened), isA<Ok<void, BackupFailure>>());
      for (final t in before.keys) {
        expect(await dump(t), before[t], reason: t);
      }
      final settings = {
        for (final r in await dump('settings')) r['key']: r['value'],
      };
      expect(settings['theme_mode'], 'light');
      expect(settings['onboarding_completed'], 'true');
      // Lié à l'appareil : ni sauvegardé ni remplacé.
      expect(settings['auto_lock_delay'], 'never');
    });

    test('version de schéma plus récente : refusée sans rien lire', () async {
      final bytes = await _fast.seal(
        payload: const {},
        schemaVersion: 99,
        appVersion: '9.0.0',
        createdAt: time.current,
        passphrase: _phrase,
      );
      expect(repo.inspect(bytes).failureOrNull, isA<BackupTooNew>());
    });

    test('contenu incohérent : refusé, données intactes', () async {
      await seed();
      final before = await dump('transactions');
      // Une transaction qui référence une catégorie absente.
      final bytes = await _fast.seal(
        payload: {
          'schemaVersion': 2,
          'tables': {
            'transactions': [
              {
                'id': 'x',
                'type': 'expense',
                'amount_minor': 100,
                'currency_code': 'XOF',
                'category_id': 'inconnue',
                'description': null,
                'occurred_on': '2026-11-14',
                'occurred_time': '09:00',
                'source': 'manual',
                'created_at': 0,
                'updated_at': 0,
                'deleted_at': null,
                'import_batch_id': null,
              },
            ],
          },
          'counts': {'transactions': 1},
        },
        schemaVersion: 2,
        appVersion: '1.0.0',
        createdAt: time.current,
        passphrase: _phrase,
      );
      expect(
        (await repo.open(bytes, _phrase)).failureOrNull,
        isA<BackupInvalidContent>(),
      );
      expect(await dump('transactions'), before);
    });

    test('nombre de lignes faux : refusé', () async {
      final bytes = await _fast.seal(
        payload: {
          'schemaVersion': 2,
          'tables': {'transactions': <Object>[]},
          'counts': {'transactions': 4},
        },
        schemaVersion: 2,
        appVersion: '1.0.0',
        createdAt: time.current,
        passphrase: _phrase,
      );
      expect(
        (await repo.open(bytes, _phrase)).failureOrNull,
        isA<BackupInvalidContent>(),
      );
    });

    test('restauration atomique : un échec ne change rien', () async {
      await seed();
      final created = await repo.create(_phrase);
      final opened = (await repo.open(created.bytes, _phrase)).valueOrNull!;
      await db.eraseAllData();
      await db.customStatement(
        'INSERT INTO settings ("key", value, updated_at) '
        "VALUES ('theme_mode', 'dark', 0)",
      );
      // Un déclencheur fait échouer l'insertion d'une transaction.
      await db.customStatement('''
        CREATE TRIGGER fail_restore BEFORE INSERT ON transactions
        BEGIN SELECT RAISE(ABORT, 'échec simulé'); END
      ''');
      final before = {
        for (final t in DriftBackupRepository.tables) t: await dump(t),
      };
      expect(
        (await repo.restore(opened)).failureOrNull,
        isA<BackupInvalidContent>(),
      );
      for (final t in before.keys) {
        expect(await dump(t), before[t], reason: t);
      }
      final row = await db
          .customSelect(
            'SELECT value FROM settings WHERE "key" = ?',
            variables: const [Variable<String>('theme_mode')],
          )
          .getSingle();
      expect(row.read<String>('value'), 'dark');
    });
  });
}
