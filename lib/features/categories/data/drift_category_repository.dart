import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../../../core/error/result.dart';
import '../domain/category.dart';
import '../domain/category_name.dart';
import '../domain/category_repository.dart';

/// Catégories en base SQLite.
final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(
    this._db, {
    required this._clock,
    this._newId = newUuid,
  });

  final PandigoDatabase _db;
  final Clock _clock;
  final String Function() _newId;

  @override
  Stream<List<Category>> watchActive(FlowType type) =>
      (_db.select(_db.categories)
            ..where(
              (c) => c.type.equals(type.storageKey) & c.archivedAt.isNull(),
            )
            ..orderBy([
              (c) => OrderingTerm.desc(c.isFavorite),
              (c) => OrderingTerm.asc(c.sortOrder),
            ]))
          .watch()
          .map(_toDomainList);

  @override
  Stream<List<Category>> watchAll() =>
      (_db.select(_db.categories)
            ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
          .watch()
          .map(_toDomainList);

  @override
  Future<Category?> findById(String id) async {
    final row = await _find(id);
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<Result<Category, CategoryFailure>> create({
    required String name,
    required FlowType type,
    required String iconKey,
    required String colorKey,
  }) => _db.transaction(() async {
    final appearance = _checkAppearance(iconKey, colorKey);
    if (appearance != null) return Err(appearance);
    final named = await _checkName(name, type, exceptId: null);
    if (named case Err(:final failure)) return Err(failure);
    final cleaned = named.valueOrNull!;
    final maxOrder = _db.categories.sortOrder.max();
    final last = await (_db.selectOnly(
      _db.categories,
    )..addColumns([maxOrder])).map((row) => row.read(maxOrder)).getSingle();
    final now = nowMillis(_clock);
    final id = _newId();
    await _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            name: cleaned,
            nameNormalized: normalizeName(cleaned),
            type: type.storageKey,
            iconKey: iconKey,
            colorKey: colorKey,
            sortOrder: (last ?? -1) + 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return Ok(_toDomain((await _find(id))!));
  });

  @override
  Future<Result<Category, CategoryFailure>> update(
    String id, {
    String? name,
    String? iconKey,
    String? colorKey,
  }) => _db.transaction(() async {
    final row = await _find(id);
    if (row == null) return const Err(CategoryNotFound());
    final appearance = _checkAppearance(
      iconKey ?? row.iconKey,
      colorKey ?? row.colorKey,
      // Une prédéfinie garde le droit à son icône d'origine (`other`…).
      presetIcon: row.presetKey != null && iconKey == null,
    );
    if (appearance != null) return Err(appearance);
    var companion = CategoriesCompanion(
      iconKey: Value.absentIfNull(iconKey),
      colorKey: Value.absentIfNull(colorKey),
      updatedAt: Value(nowMillis(_clock)),
    );
    if (name != null && cleanCategoryName(name) != row.name) {
      if (row.presetKey != null) return const Err(CategoryPresetNameLocked());
      final type = FlowType.fromStorage(row.type);
      final named = await _checkName(name, type, exceptId: id);
      if (named case Err(:final failure)) return Err(failure);
      final cleaned = named.valueOrNull!;
      companion = companion.copyWith(
        name: Value(cleaned),
        nameNormalized: Value(normalizeName(cleaned)),
      );
    }
    return _write(id, companion);
  });

  @override
  Future<Result<Category, CategoryFailure>> setFavorite(
    String id, {
    required bool favorite,
  }) => _write(
    id,
    CategoriesCompanion(
      isFavorite: Value(favorite ? 1 : 0),
      updatedAt: Value(nowMillis(_clock)),
    ),
  );

  @override
  Future<Result<Category, CategoryFailure>> archive(String id) async {
    final row = await _find(id);
    if (row == null) return const Err(CategoryNotFound());
    if (row.archivedAt != null) return Ok(_toDomain(row));
    final now = nowMillis(_clock);
    return _write(
      id,
      CategoriesCompanion(archivedAt: Value(now), updatedAt: Value(now)),
    );
  }

  @override
  Future<Result<Category, CategoryFailure>> unarchive(String id) => _write(
    id,
    CategoriesCompanion(
      archivedAt: const Value(null),
      updatedAt: Value(nowMillis(_clock)),
    ),
  );

  Future<Result<Category, CategoryFailure>> _write(
    String id,
    CategoriesCompanion companion,
  ) async {
    final count = await (_db.update(
      _db.categories,
    )..where((c) => c.id.equals(id))).write(companion);
    if (count == 0) return const Err(CategoryNotFound());
    return Ok(_toDomain((await _find(id))!));
  }

  Future<CategoryRow?> _find(String id) => (_db.select(
    _db.categories,
  )..where((c) => c.id.equals(id))).getSingleOrNull();

  /// Nom nettoyé, ou l'erreur qui l'interdit.
  Future<Result<String, CategoryFailure>> _checkName(
    String input,
    FlowType type, {
    required String? exceptId,
  }) async {
    final cleaned = cleanCategoryName(input);
    if (cleaned.isEmpty) return const Err(CategoryNameEmpty());
    if (nameLength(cleaned) > categoryNameMaxLength) {
      return const Err(CategoryNameTooLong());
    }
    final existing =
        await (_db.select(_db.categories)..where(
              (c) =>
                  c.type.equals(type.storageKey) &
                  c.nameNormalized.equals(normalizeName(cleaned)) &
                  (exceptId == null
                      ? const Constant(true)
                      : c.id.equals(exceptId).not()),
            ))
            .getSingleOrNull();
    if (existing != null) {
      return Err(CategoryNameTaken(existing: _toDomain(existing)));
    }
    return Ok(cleaned);
  }

  static CategoryFailure? _checkAppearance(
    String iconKey,
    String colorKey, {
    bool presetIcon = false,
  }) {
    if (!presetIcon && !customCategoryIcons.contains(iconKey)) {
      return const CategoryAppearanceInvalid();
    }
    if (!categoryColors.contains(colorKey)) {
      return const CategoryAppearanceInvalid();
    }
    return null;
  }

  static List<Category> _toDomainList(List<CategoryRow> rows) =>
      rows.map(_toDomain).toList(growable: false);

  static Category _toDomain(CategoryRow row) => Category(
    id: row.id,
    presetKey: row.presetKey,
    name: row.name,
    type: FlowType.fromStorage(row.type),
    iconKey: row.iconKey,
    colorKey: row.colorKey,
    isFavorite: row.isFavorite == 1,
    sortOrder: row.sortOrder,
    archivedAt: fromMillis(row.archivedAt),
  );
}
