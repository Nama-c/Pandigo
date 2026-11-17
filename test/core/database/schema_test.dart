import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/preset_categories.dart';
import 'package:pandigo/core/l10n/generated/app_localizations_fr.dart';
import 'package:pandigo/core/theme/pandigo_icons.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';
import 'package:uuid/uuid.dart';

import 'migrations/pandigo/generated/schema.dart';

const _t = 1763121600000; // 14/11/2026, horodatage fixe des tests.

PandigoDatabase _open() =>
    PandigoDatabase(NativeDatabase.memory(), now: () => _t);

String _id(String key) => presetCategories.firstWhere((p) => p.key == key).id;

void main() {
  late PandigoDatabase db;

  setUp(() => db = _open());
  tearDown(() => db.close());

  Future<void> sql(String statement, [List<Object?> args = const []]) =>
      db.customStatement(statement, args);

  Matcher refused([String? code]) => throwsA(
    isA<SqliteException>().having(
      (e) => e.message,
      'message',
      code == null ? anything : contains(code),
    ),
  );

  Future<void> insertTransaction({
    String id = 't1',
    String type = 'expense',
    int amount = 8200,
    String category = 'food',
    String on = '2026-11-14',
    String time = '12:40',
    String source = 'manual',
    int? deletedAt,
  }) => sql(
    'INSERT INTO transactions (id, type, amount_minor, currency_code, '
    'category_id, occurred_on, occurred_time, source, created_at, updated_at, '
    'deleted_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      type,
      amount,
      'XOF',
      _id(category),
      on,
      time,
      source,
      _t,
      _t,
      deletedAt,
    ],
  );

  Future<void> insertBudget({
    String id = 'b1',
    String category = 'food',
    String period = 'monthly',
    int limit = 10000,
    int? deletedAt,
  }) => sql(
    'INSERT INTO budgets (id, category_id, period, limit_minor, '
    'currency_code, created_at, updated_at, deleted_at) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
    [id, _id(category), period, limit, 'XOF', _t, _t, deletedAt],
  );

  group('création', () {
    test('le schéma correspond à l\'instantané drift_schemas/ v1', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      await verifier.migrateAndValidate(db, 1);
    });

    test('clés étrangères activées', () async {
      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(row.data.values.single, 1);
    });

    test('14 catégories prédéfinies : 9 dépenses puis 5 revenus', () async {
      final rows = await (db.select(
        db.categories,
      )..orderBy([(c) => OrderingTerm(expression: c.sortOrder)])).get();
      expect(rows, hasLength(14));
      expect(rows.where((r) => r.type == 'expense'), hasLength(9));
      expect(rows.take(9).every((r) => r.type == 'expense'), isTrue);
      expect(rows.map((r) => r.presetKey), presetCategories.map((p) => p.key));
      expect(
        rows.every(
          (r) => r.archivedAt == null && r.isFavorite == 0 && r.createdAt == _t,
        ),
        isTrue,
      );
    });
  });

  group('catégories prédéfinies (DATA_MODEL.md §6)', () {
    test('identifiants fixes : UUID v5 de leur clé', () {
      for (final preset in presetCategories) {
        expect(
          preset.id,
          const Uuid().v5(
            Namespace.url.value,
            'https://pandigo.app/category/${preset.key}',
          ),
          reason: preset.key,
        );
      }
    });

    test('icônes et couleurs existent dans le design system', () {
      final icons = PdgCategoryIcon.values.map((i) => i.name).toSet();
      final colors = PdgCategoryColor.values.map((c) => c.name).toSet();
      for (final preset in presetCategories) {
        expect(icons, contains(preset.iconKey), reason: preset.key);
        expect(colors, contains(preset.colorKey), reason: preset.key);
      }
    });

    test('les noms stockés sont ceux des fichiers de localisation', () {
      final l10n = AppLocalizationsFr();
      final arb = {
        'food': l10n.presetCategoryFood,
        'transport': l10n.presetCategoryTransport,
        'housing': l10n.presetCategoryHousing,
        'health': l10n.presetCategoryHealth,
        'leisure': l10n.presetCategoryLeisure,
        'shopping': l10n.presetCategoryShopping,
        'education': l10n.presetCategoryEducation,
        'utilities': l10n.presetCategoryUtilities,
        'communication': l10n.presetCategoryCommunication,
        'salary': l10n.presetCategorySalary,
        'freelance': l10n.presetCategoryFreelance,
        'business': l10n.presetCategoryBusiness,
        'investments': l10n.presetCategoryInvestments,
        'other_income': l10n.presetCategoryOtherIncome,
      };
      expect({for (final p in presetCategories) p.key: p.name}, arb);
    });
  });

  group('catégories', () {
    Future<void> insertCategory(
      String id,
      String name,
      String normalized, {
      String type = 'expense',
    }) => sql(
      'INSERT INTO categories (id, name, name_normalized, type, icon_key, '
      'color_key, sort_order, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [id, name, normalized, type, 'gift', 'pink', 20, _t, _t],
    );

    test('nom de 1 à 24 caractères, comptés en caractères', () async {
      await insertCategory('c1', 'Électricité et eau ×24ab', 'x24');
      await expectLater(insertCategory('c2', '', 'vide'), refused());
      await expectLater(
        insertCategory('c3', 'A' * 25, 'a' * 25),
        refused('CHECK'),
      );
    });

    test('unicité du nom normalisé par type, archivées comprises', () async {
      await sql('UPDATE categories SET archived_at = ? WHERE id = ?', [
        _t,
        _id('leisure'),
      ]);
      await expectLater(
        insertCategory('c1', 'LOISIRS', 'loisirs'),
        refused('UNIQUE'),
      );
      await insertCategory('c2', 'Loisirs', 'loisirs', type: 'income');
    });

    test('type immuable', () async {
      await expectLater(
        sql('UPDATE categories SET type = ? WHERE id = ?', [
          'income',
          _id('food'),
        ]),
        refused('category_type_immutable'),
      );
      await sql('UPDATE categories SET name = name WHERE id = ?', [
        _id('food'),
      ]);
    });

    test('type limité à expense et income', () async {
      await expectLater(
        insertCategory('c1', 'Divers', 'divers', type: 'other'),
        refused('CHECK'),
      );
    });
  });

  group('transactions', () {
    test('une transaction valide', () async {
      await insertTransaction();
      final row = await db.select(db.transactions).getSingle();
      expect(row.amountMinor, 8200);
      expect(row.description, isNull);
    });

    test('montant strictement positif', () async {
      await expectLater(insertTransaction(amount: 0), refused('CHECK'));
      await expectLater(insertTransaction(amount: -5), refused('CHECK'));
    });

    test('tables STRICT : un montant texte est refusé', () async {
      await expectLater(
        sql(
          'INSERT INTO transactions (id, type, amount_minor, currency_code, '
          'category_id, occurred_on, occurred_time, source, created_at, '
          'updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            't1',
            'expense',
            'huit mille',
            'XOF',
            _id('food'),
            '2026-11-14',
            '12:40',
            'manual',
            _t,
            _t,
          ],
        ),
        refused(),
      );
    });

    test('type identique à celui de la catégorie (§7.8, règle 1)', () async {
      await expectLater(
        insertTransaction(type: 'income'),
        refused('transaction_category_type_mismatch'),
      );
      await insertTransaction();
      await expectLater(
        sql('UPDATE transactions SET category_id = ? WHERE id = ?', [
          _id('salary'),
          't1',
        ]),
        refused('transaction_category_type_mismatch'),
      );
      await sql(
        'UPDATE transactions SET category_id = ?, type = ? WHERE id = ?',
        [_id('salary'), 'income', 't1'],
      );
    });

    test('catégorie existante obligatoire', () async {
      await expectLater(
        sql(
          'INSERT INTO transactions (id, type, amount_minor, currency_code, '
          'category_id, occurred_on, occurred_time, source, created_at, '
          'updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            't1',
            'expense',
            1,
            'XOF',
            'inconnue',
            '2026-11-14',
            '12:40',
            'manual',
            _t,
            _t,
          ],
        ),
        refused(),
      );
    });

    test('formats du jour, de l\'heure et de la source', () async {
      await expectLater(insertTransaction(on: '14/11/2026'), refused('CHECK'));
      await expectLater(insertTransaction(time: '12h40'), refused('CHECK'));
      await expectLater(insertTransaction(source: 'bank'), refused('CHECK'));
    });

    test('une catégorie utilisée ne peut pas disparaître', () async {
      await insertTransaction();
      await expectLater(
        sql('DELETE FROM categories WHERE id = ?', [_id('food')]),
        refused('FOREIGN KEY'),
      );
    });
  });

  group('budgets', () {
    test('catégorie de dépense uniquement (§7.8, règle 6)', () async {
      await expectLater(
        insertBudget(category: 'salary'),
        refused('budget_category_not_expense'),
      );
      await insertBudget();
      await expectLater(
        sql('UPDATE budgets SET category_id = ? WHERE id = ?', [
          _id('salary'),
          'b1',
        ]),
        refused('budget_category_not_expense'),
      );
    });

    test('un seul budget par (catégorie, période) non supprimé', () async {
      await insertBudget();
      await insertBudget(id: 'b2', period: 'weekly');
      await expectLater(insertBudget(id: 'b3'), refused('UNIQUE'));
      await sql('UPDATE budgets SET deleted_at = ? WHERE id = ?', [_t, 'b1']);
      await insertBudget(id: 'b4');
    });

    test('limite strictement positive', () async {
      await expectLater(insertBudget(limit: 0), refused('CHECK'));
    });

    test('le journal disparaît avec son budget à la purge', () async {
      await insertBudget();
      await sql(
        'INSERT INTO budget_revisions (id, budget_id, event, limit_minor, '
        'occurred_at) VALUES (?, ?, ?, ?, ?)',
        ['r1', 'b1', 'created', 10000, _t],
      );
      await sql('DELETE FROM budgets WHERE id = ?', ['b1']);
      expect(await db.select(db.budgetRevisions).get(), isEmpty);
    });

    test('événements du journal', () async {
      await insertBudget();
      await expectLater(
        sql(
          'INSERT INTO budget_revisions (id, budget_id, event, limit_minor, '
          'occurred_at) VALUES (?, ?, ?, ?, ?)',
          ['r1', 'b1', 'renamed', 10000, _t],
        ),
        refused('CHECK'),
      );
    });
  });

  group('solde initial', () {
    Future<void> insertRevision(String id, String currency, int amount) => sql(
      'INSERT INTO opening_balance_revisions (id, currency_code, amount_minor, '
      'created_at) VALUES (?, ?, ?, ?)',
      [id, currency, amount, _t],
    );

    test('montant signé, une seule révision courante par devise', () async {
      await insertRevision('o1', 'XOF', -15000);
      await insertRevision('o2', 'EUR', 0);
      await expectLater(insertRevision('o3', 'XOF', 5000), refused('UNIQUE'));
      await sql(
        'UPDATE opening_balance_revisions SET superseded_at = ? WHERE id = ?',
        [_t, 'o1'],
      );
      await insertRevision('o4', 'XOF', 5000);
    });
  });

  group('suggestions de paiement', () {
    test('une transaction purgée détache sa suggestion', () async {
      await insertTransaction();
      await sql(
        'INSERT INTO payment_suggestions (id, amount_minor, currency_code, '
        'source_package, detected_at, status, transaction_id) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['s1', 8200, 'XOF', 'com.example.wallet', _t, 'accepted', 't1'],
      );
      await sql('DELETE FROM transactions WHERE id = ?', ['t1']);
      final row = await db.select(db.paymentSuggestions).getSingle();
      expect(row.transactionId, isNull);
    });
  });
}
