import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/theme/pandigo_icons.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';
import 'package:pandigo/features/categories/data/drift_category_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/categories/domain/category_name.dart';
import 'package:pandigo/features/categories/domain/category_repository.dart';

import '../../core/database/test_database.dart';

void main() {
  group('noms (§5 de la spécification)', () {
    test('normalisation : minuscules, sans accents, espaces réduits', () {
      expect(normalizeName('  Électricité   &  Eau '), 'electricite & eau');
      expect(normalizeName('Cœur'), 'coeur');
      expect(normalizeName('SANTÉ'), 'sante');
      expect(normalizeName('Noël à Ouaga'), 'noel a ouaga');
    });

    test('nettoyage du nom enregistré', () {
      expect(cleanCategoryName('  Tontine   du  mois '), 'Tontine du mois');
    });

    test('longueur en caractères perçus', () {
      expect(nameLength('Éducation'), 9);
      expect(nameLength('Fête 🎉'), 6);
    });
  });

  test('icônes et couleurs proposées existent dans le design system', () {
    expect(customCategoryIcons, hasLength(22));
    expect(categoryColors, hasLength(11));
    final icons = PdgCategoryIcon.values.map((i) => i.name).toSet();
    expect(icons.containsAll(customCategoryIcons), isTrue);
    expect(
      categoryColors.toSet(),
      PdgCategoryColor.values.map((c) => c.name).toSet(),
    );
  });

  group('DriftCategoryRepository', () {
    late TestClock time;
    late PandigoDatabase db;
    late CategoryRepository repo;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      repo = DriftCategoryRepository(
        db,
        clock: time.clock,
        newId: sequentialIds('cat'),
      );
    });
    tearDown(() => db.close());

    Future<Category> create(
      String name, {
      FlowType type = FlowType.expense,
    }) async => (await repo.create(
      name: name,
      type: type,
      iconKey: 'gift',
      colorKey: 'pink',
    )).valueOrNull!;

    test(
      'sélecteurs : actives du type, favorites d\'abord (règle 12)',
      () async {
        await repo.setFavorite(presetId('leisure'), favorite: true);
        await repo.archive(presetId('food'));
        final expenses = await repo.watchActive(FlowType.expense).first;
        expect(expenses.first.presetKey, 'leisure');
        expect(expenses.map((c) => c.presetKey), isNot(contains('food')));
        expect(expenses, hasLength(8));
        expect(expenses.every((c) => c.type == FlowType.expense), isTrue);
        final incomes = await repo.watchActive(FlowType.income).first;
        expect(incomes.map((c) => c.presetKey), [
          'salary',
          'freelance',
          'business',
          'investments',
          'other_income',
        ]);
      },
    );

    test('création d\'une catégorie personnalisée', () async {
      final result = await repo.create(
        name: '  Tontine ',
        type: FlowType.expense,
        iconKey: 'users',
        colorKey: 'teal',
      );
      final category = result.valueOrNull!;
      expect(category.name, 'Tontine');
      expect(category.isCustom, isTrue);
      expect(category.sortOrder, 14);
      expect(category.isArchived, isFalse);
      final all = await repo.watchAll().first;
      expect(all.last.id, category.id);
    });

    test('nom : vide et plus de 24 caractères refusés', () async {
      Future<CategoryFailure?> failure(String name) async => (await repo.create(
        name: name,
        type: FlowType.expense,
        iconKey: 'gift',
        colorKey: 'pink',
      )).failureOrNull;
      expect(await failure('   '), isA<CategoryNameEmpty>());
      expect(await failure('A' * 25), isA<CategoryNameTooLong>());
      expect(await failure('A' * 24), isNull);
    });

    test('anti-doublon par type, archivées comprises', () async {
      final voyage = await create('Voyage');
      await repo.archive(voyage.id);
      final taken = (await repo.create(
        name: 'VOYAGE ',
        type: FlowType.expense,
        iconKey: 'plane',
        colorKey: 'blue',
      )).failureOrNull;
      expect(taken, isA<CategoryNameTaken>());
      final existing = (taken! as CategoryNameTaken).existing;
      expect(existing.id, voyage.id);
      expect(existing.isArchived, isTrue);
      expect(
        (await repo.create(
          name: 'santé',
          type: FlowType.expense,
          iconKey: 'gift',
          colorKey: 'pink',
        )).failureOrNull,
        isA<CategoryNameTaken>(),
      );
      // Même nom dans l'autre type : autorisé (Q-26).
      expect((await create('Voyage', type: FlowType.income)).name, 'Voyage');
    });

    test('icône et couleur limitées aux listes proposées', () async {
      final result = await repo.create(
        name: 'Divers',
        type: FlowType.expense,
        iconKey: 'rocket',
        colorKey: 'pink',
      );
      expect(result.failureOrNull, isA<CategoryAppearanceInvalid>());
      final color = await repo.update(presetId('food'), colorKey: 'red');
      expect(color.failureOrNull, isA<CategoryAppearanceInvalid>());
    });

    test('prédéfinie : nom verrouillé, icône et couleur modifiables', () async {
      final renamed = await repo.update(presetId('food'), name: 'Courses');
      expect(renamed.failureOrNull, isA<CategoryPresetNameLocked>());
      final same = await repo.update(presetId('food'), name: 'Alimentation');
      expect(same.isOk, isTrue);
      final restyled = await repo.update(
        presetId('food'),
        iconKey: 'coffee',
        colorKey: 'green',
      );
      expect(restyled.valueOrNull!.iconKey, 'coffee');
      expect(restyled.valueOrNull!.colorKey, 'green');
    });

    test('renommer une personnalisée vérifie l\'anti-doublon', () async {
      final tontine = await create('Tontine');
      expect(
        (await repo.update(tontine.id, name: 'Loisirs')).failureOrNull,
        isA<CategoryNameTaken>(),
      );
      expect(
        (await repo.update(tontine.id, name: 'tontine')).valueOrNull!.name,
        'tontine',
      );
    });

    test('archivage réversible, jamais de suppression', () async {
      final archived = (await repo.archive(presetId('housing'))).valueOrNull!;
      expect(archived.isArchived, isTrue);
      expect(archived.archivedAt, time.current.toUtc());
      expect(await repo.watchAll().first, hasLength(14));
      final back = (await repo.unarchive(presetId('housing'))).valueOrNull!;
      expect(back.isArchived, isFalse);
    });

    test('catégorie inconnue', () async {
      expect(
        (await repo.archive('inconnue')).failureOrNull,
        isA<CategoryNotFound>(),
      );
      expect(await repo.findById('inconnue'), isNull);
    });

    test('les flux se mettent à jour après une écriture', () async {
      final stream = repo.watchActive(FlowType.income);
      final emissions = <int>[];
      final subscription = stream.listen((list) => emissions.add(list.length));
      await pumpEventQueue();
      await create('Tontine', type: FlowType.income);
      await pumpEventQueue();
      await subscription.cancel();
      expect(emissions, [5, 6]);
    });
  });
}
