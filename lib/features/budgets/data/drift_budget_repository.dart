import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../../../core/database/predicates.dart';
import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction_rules.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';

/// Budgets en base SQLite, avec leur journal de révisions (D-17).
final class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(
    this._db, {
    required this._clock,
    this._newId = newUuid,
  });

  final PandigoDatabase _db;
  final Clock _clock;
  final String Function() _newId;

  Budgets get _b => _db.budgets;

  @override
  Future<Result<Budget, BudgetFailure>> create({
    required String categoryId,
    required PeriodKind period,
    required Money limit,
  }) => _db.transaction(() async {
    final limitFailure = _checkLimit(limit);
    if (limitFailure != null) return Err(limitFailure);
    final category = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(categoryId))).getSingleOrNull();
    if (category == null) return const Err(BudgetCategoryNotFound());
    if (category.type != FlowType.expense.storageKey) {
      return const Err(BudgetCategoryNotExpense());
    }
    if (await _slotTaken(categoryId, period)) {
      return const Err(BudgetAlreadyExists());
    }
    final now = nowMillis(_clock);
    final id = _newId();
    await _db
        .into(_b)
        .insert(
          BudgetsCompanion.insert(
            id: id,
            categoryId: categoryId,
            period: period.name,
            limitMinor: limit.minor,
            currencyCode: limit.currency.code,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _journal(id, 'created', limit.minor, now);
    return Ok(_toDomain((await _find(id))!));
  });

  @override
  Future<Result<Budget, BudgetFailure>> changeLimit(String id, Money limit) =>
      _db.transaction(() async {
        final row = await _findActive(id);
        if (row == null) return const Err(BudgetNotFound());
        if (limit.currency.code != row.currencyCode) {
          throw CurrencyMismatchError(
            Currency.fromCode(row.currencyCode),
            limit.currency,
          );
        }
        final limitFailure = _checkLimit(limit);
        if (limitFailure != null) return Err(limitFailure);
        if (limit.minor == row.limitMinor) return Ok(_toDomain(row));
        final now = nowMillis(_clock);
        await _write(
          id,
          BudgetsCompanion(
            limitMinor: Value(limit.minor),
            updatedAt: Value(now),
          ),
        );
        await _journal(id, 'limit_changed', limit.minor, now);
        return Ok(_toDomain((await _find(id))!));
      });

  @override
  Future<Result<Budget, BudgetFailure>> suspend(String id) =>
      _db.transaction(() async {
        final row = await _findActive(id);
        if (row == null) return const Err(BudgetNotFound());
        if (row.suspendedAt != null) return Ok(_toDomain(row));
        final now = nowMillis(_clock);
        await _write(
          id,
          BudgetsCompanion(suspendedAt: Value(now), updatedAt: Value(now)),
        );
        await _journal(id, 'suspended', row.limitMinor, now);
        return Ok(_toDomain((await _find(id))!));
      });

  @override
  Future<Result<Budget, BudgetFailure>> resume(String id) => _db.transaction(
    () async {
      final row = await _findActive(id);
      if (row == null) return const Err(BudgetNotFound());
      if (row.suspendedAt == null) return Ok(_toDomain(row));
      final now = nowMillis(_clock);
      await _write(
        id,
        BudgetsCompanion(suspendedAt: const Value(null), updatedAt: Value(now)),
      );
      await _journal(id, 'resumed', row.limitMinor, now);
      return Ok(_toDomain((await _find(id))!));
    },
  );

  @override
  Future<Result<Budget, BudgetFailure>> delete(String id) =>
      _db.transaction(() async {
        final row = await _findActive(id);
        if (row == null) return const Err(BudgetNotFound());
        final now = nowMillis(_clock);
        await _write(
          id,
          BudgetsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
        await _journal(id, 'deleted', row.limitMinor, now);
        return Ok(_toDomain((await _find(id))!));
      });

  @override
  Future<Result<Budget, BudgetFailure>> restore(String id) =>
      _db.transaction(() async {
        final now = nowMillis(_clock);
        final row = await (_db.select(
          _b,
        )..where((b) => b.id.equals(id) & b.isInTrash(now))).getSingleOrNull();
        if (row == null) return const Err(BudgetNotFound());
        final period = PeriodKind.values.byName(row.period);
        if (await _slotTaken(row.categoryId, period)) {
          return const Err(BudgetAlreadyExists());
        }
        await _write(
          id,
          BudgetsCompanion(deletedAt: const Value(null), updatedAt: Value(now)),
        );
        await _journal(id, 'restored', row.limitMinor, now);
        return Ok(_toDomain((await _find(id))!));
      });

  @override
  Stream<List<BudgetUsage>> watchUsage(
    PeriodKind period, {
    required CivilDate today,
  }) {
    final current = Period.containing(period, today);
    final t = _db.transactions;
    final spent = t.amountMinor.sum();
    final query =
        _db.select(_b).join([
            leftOuterJoin(
              t,
              t.categoryId.equalsExp(_b.categoryId) &
                  t.currencyCode.equalsExp(_b.currencyCode) &
                  t.type.equals(FlowType.expense.storageKey) &
                  t.isRealised(today) &
                  t.isBetween(current.start, current.end),
            ),
          ])
          ..addColumns([spent])
          ..where(_b.isActive & _b.period.equals(period.name))
          ..groupBy([_b.id])
          ..orderBy([OrderingTerm.asc(_b.createdAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          () {
            final budget = _toDomain(row.readTable(_b));
            return BudgetUsage(
              budget: budget,
              period: current,
              spent: Money(row.read(spent) ?? 0, budget.limit.currency),
            );
          }(),
      ],
    );
  }

  @override
  Stream<List<Budget>> watchTrash({required DateTime now}) =>
      (_db.select(_b)
            ..where((b) => b.isInTrash(toMillis(now)))
            ..orderBy([(b) => OrderingTerm.desc(b.deletedAt)]))
          .watch()
          .map((rows) => rows.map(_toDomain).toList(growable: false));

  @override
  Future<int> emptyTrash() {
    final now = nowMillis(_clock);
    // Le journal suit par ON DELETE CASCADE (D-16).
    return (_db.delete(_b)..where((b) => b.isInTrash(now))).go();
  }

  Future<bool> _slotTaken(String categoryId, PeriodKind period) async =>
      await (_db.select(_b)..where(
            (b) =>
                b.categoryId.equals(categoryId) &
                b.period.equals(period.name) &
                b.isActive,
          ))
          .getSingleOrNull() !=
      null;

  Future<void> _journal(String budgetId, String event, int limit, int at) => _db
      .into(_db.budgetRevisions)
      .insert(
        BudgetRevisionsCompanion.insert(
          id: _newId(),
          budgetId: budgetId,
          event: event,
          limitMinor: limit,
          occurredAt: at,
        ),
      );

  Future<void> _write(String id, BudgetsCompanion companion) =>
      (_db.update(_b)..where((b) => b.id.equals(id))).write(companion);

  Future<BudgetRow?> _find(String id) =>
      (_db.select(_b)..where((b) => b.id.equals(id))).getSingleOrNull();

  Future<BudgetRow?> _findActive(String id) => (_db.select(
    _b,
  )..where((b) => b.id.equals(id) & b.isActive)).getSingleOrNull();

  static BudgetFailure? _checkLimit(Money limit) {
    if (!limit.isPositive) return const BudgetLimitNotPositive();
    if (limit.minor ~/ limit.currency.minorPerMajor > amountMaxMajor) {
      return const BudgetLimitTooLarge();
    }
    return null;
  }

  static Budget _toDomain(BudgetRow row) => Budget(
    id: row.id,
    categoryId: row.categoryId,
    period: PeriodKind.values.byName(row.period),
    limit: Money(row.limitMinor, Currency.fromCode(row.currencyCode)),
    suspendedAt: fromMillis(row.suspendedAt),
    createdAt: fromMillis(row.createdAt)!,
    updatedAt: fromMillis(row.updatedAt)!,
    deletedAt: fromMillis(row.deletedAt),
  );
}
