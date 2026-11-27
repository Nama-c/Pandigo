import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../../../core/database/predicates.dart';
import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/period.dart';
import '../../categories/domain/category.dart';
import '../domain/import_batch.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import '../domain/transaction_rules.dart';

/// Transactions en base SQLite.
final class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(
    this._db, {
    required this._clock,
    this._newId = newUuid,
  });

  final PandigoDatabase _db;
  final Clock _clock;
  final String Function() _newId;

  Transactions get _t => _db.transactions;

  @override
  Future<Result<Transaction, TransactionFailure>> create(
    TransactionDraft draft,
  ) => _db.transaction(() async {
    final failure = await _check(draft);
    if (failure != null) return Err(failure);
    final now = nowMillis(_clock);
    final id = _newId();
    await _db
        .into(_t)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            type: draft.type.storageKey,
            amountMinor: draft.amount.minor,
            currencyCode: draft.amount.currency.code,
            categoryId: draft.categoryId,
            description: Value(cleanDescription(draft.description)),
            occurredOn: draft.occurredOn.toIso(),
            occurredTime: draft.occurredTime.toIso(),
            source: draft.source.storageKey,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return Ok(_toDomain((await _find(id))!));
  });

  @override
  Future<Result<ImportBatch, TransactionFailure>> importAll({
    required String fileName,
    required ImportFormat format,
    required List<TransactionDraft> drafts,
  }) async {
    final failures = <TransactionFailure>[];
    final batch = await _db.transaction(() async {
      for (final draft in drafts) {
        final failure = await _check(draft);
        if (failure != null) {
          failures.add(failure);
          return null;
        }
      }
      final now = nowMillis(_clock);
      final batchId = _newId();
      await _db
          .into(_db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              id: batchId,
              fileName: fileName,
              format: format.storageKey,
              createdAt: now,
            ),
          );
      for (final draft in drafts) {
        await _db
            .into(_t)
            .insert(
              TransactionsCompanion.insert(
                id: _newId(),
                type: draft.type.storageKey,
                amountMinor: draft.amount.minor,
                currencyCode: draft.amount.currency.code,
                categoryId: draft.categoryId,
                description: Value(cleanDescription(draft.description)),
                occurredOn: draft.occurredOn.toIso(),
                occurredTime: draft.occurredTime.toIso(),
                source: TransactionSource.import.storageKey,
                createdAt: now,
                updatedAt: now,
                importBatchId: Value(batchId),
              ),
            );
      }
      return ImportBatch(
        id: batchId,
        fileName: fileName,
        format: format,
        createdAt: fromMillis(now)!,
      );
    });
    return batch == null ? Err(failures.first) : Ok(batch);
  }

  @override
  Future<ImportBatch?> findImportBatch(String id) async {
    final row = await (_db.select(
      _db.importBatches,
    )..where((b) => b.id.equals(id))).getSingleOrNull();
    return row == null
        ? null
        : ImportBatch(
            id: row.id,
            fileName: row.fileName,
            format: ImportFormat.fromStorage(row.format),
            createdAt: fromMillis(row.createdAt)!,
          );
  }

  @override
  Future<int> undoImport(String batchId) {
    final now = nowMillis(_clock);
    return (_db.update(
      _t,
    )..where((t) => t.importBatchId.equals(batchId) & t.isActive)).write(
      TransactionsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  @override
  Future<List<Transaction>> findActiveBetween(CivilDate from, CivilDate to) =>
      (_db.select(_t)..where((t) => t.isActive & t.isBetween(from, to)))
          .get()
          .then(_toDomainList);

  @override
  Future<List<Transaction>> findAllActive() =>
      (_db.select(_t)
            ..where((t) => t.isActive)
            ..orderBy([
              (t) => OrderingTerm.asc(t.occurredOn),
              (t) => OrderingTerm.asc(t.occurredTime),
              (t) => OrderingTerm.asc(t.createdAt),
            ]))
          .get()
          .then(_toDomainList);

  @override
  Stream<int> watchActiveCount() {
    final count = _t.id.count();
    final query = _db.selectOnly(_t)
      ..addColumns([count])
      ..where(_t.isActive);
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  @override
  Future<Result<Transaction, TransactionFailure>> update(
    String id,
    TransactionDraft draft,
  ) => _db.transaction(() async {
    final row = await _find(id);
    if (row == null || row.deletedAt != null) {
      return const Err(TransactionNotFound());
    }
    final failure = await _check(draft);
    if (failure != null) return Err(failure);
    await (_db.update(_t)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        type: Value(draft.type.storageKey),
        amountMinor: Value(draft.amount.minor),
        currencyCode: Value(draft.amount.currency.code),
        categoryId: Value(draft.categoryId),
        description: Value(cleanDescription(draft.description)),
        occurredOn: Value(draft.occurredOn.toIso()),
        occurredTime: Value(draft.occurredTime.toIso()),
        source: Value(draft.source.storageKey),
        updatedAt: Value(nowMillis(_clock)),
      ),
    );
    return Ok(_toDomain((await _find(id))!));
  });

  @override
  Future<Result<Transaction, TransactionFailure>> delete(String id) {
    final now = nowMillis(_clock);
    return _mark(
      id,
      where: (t) => t.isActive,
      companion: TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<Result<Transaction, TransactionFailure>> restore(String id) {
    final now = nowMillis(_clock);
    return _mark(
      id,
      where: (t) => t.isInTrash(now),
      companion: TransactionsCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<int> restoreAll() {
    final now = nowMillis(_clock);
    return (_db.update(_t)..where((t) => t.isInTrash(now))).write(
      TransactionsCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<int> emptyTrash() {
    final now = nowMillis(_clock);
    return (_db.delete(_t)..where((t) => t.isInTrash(now))).go();
  }

  @override
  Stream<Transaction?> watchById(String id) =>
      (_db.select(_t)..where((t) => t.id.equals(id) & t.isActive))
          .watchSingleOrNull()
          .map((row) => row == null ? null : _toDomain(row));

  @override
  Stream<List<Transaction>> watchHistory({
    required CivilDate today,
    FlowType? type,
    int? limit,
  }) =>
      (_db.select(_t)
            ..where(
              (t) =>
                  t.isRealised(today) &
                  (type == null
                      ? const Constant(true)
                      : t.type.equals(type.storageKey)),
            )
            ..orderBy([
              (t) => OrderingTerm.desc(t.occurredOn),
              (t) => OrderingTerm.desc(t.occurredTime),
              (t) => OrderingTerm.desc(t.createdAt),
            ])
            ..limit(limit ?? -1))
          .watch()
          .map(_toDomainList);

  @override
  Stream<Map<String, int>> watchCountsByCategory() {
    final count = _t.id.count();
    return (_db.selectOnly(_t)
          ..addColumns([_t.categoryId, count])
          ..where(_t.isActive)
          ..groupBy([_t.categoryId]))
        .watch()
        .map(
          (rows) => {
            for (final row in rows)
              row.read(_t.categoryId)!: row.read(count) ?? 0,
          },
        );
  }

  @override
  Stream<List<Transaction>> watchPlanned({required CivilDate today}) =>
      (_db.select(_t)
            ..where((t) => t.isPlanned(today))
            ..orderBy([
              (t) => OrderingTerm.asc(t.occurredOn),
              (t) => OrderingTerm.asc(t.occurredTime),
            ]))
          .watch()
          .map(_toDomainList);

  @override
  Stream<List<Transaction>> watchTrash({required DateTime now}) =>
      (_db.select(_t)
            ..where((t) => t.isInTrash(toMillis(now)))
            ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
          .watch()
          .map(_toDomainList);

  @override
  Stream<Map<Currency, FlowTotals>> watchPeriodTotals(
    Period period, {
    required CivilDate today,
  }) {
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([_t.currencyCode, _t.type, sum])
      ..where(_t.isRealised(today) & _t.isBetween(period.start, period.end))
      ..groupBy([_t.currencyCode, _t.type]);
    return query.watch().map((rows) {
      final totals = <Currency, FlowTotals>{};
      for (final row in rows) {
        final currency = Currency.fromCode(row.read(_t.currencyCode)!);
        final amount = Money(row.read(sum) ?? 0, currency);
        final current = totals[currency] ?? FlowTotals.zero(currency);
        totals[currency] = switch (FlowType.fromStorage(row.read(_t.type)!)) {
          FlowType.income => FlowTotals(
            income: amount,
            expense: current.expense,
          ),
          FlowType.expense => FlowTotals(
            income: current.income,
            expense: amount,
          ),
        };
      }
      return totals;
    });
  }

  @override
  Stream<Map<Currency, Map<CivilDate, FlowTotals>>> watchDailyTotals(
    CivilDate from,
    CivilDate to, {
    required CivilDate today,
  }) {
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([_t.currencyCode, _t.occurredOn, _t.type, sum])
      ..where(_t.isRealised(today) & _t.isBetween(from, to))
      ..groupBy([_t.currencyCode, _t.occurredOn, _t.type]);
    return query.watch().map((rows) {
      final result = <Currency, Map<CivilDate, FlowTotals>>{};
      for (final row in rows) {
        final currency = Currency.fromCode(row.read(_t.currencyCode)!);
        final day = CivilDate.parse(row.read(_t.occurredOn)!);
        final amount = Money(row.read(sum) ?? 0, currency);
        final days = result[currency] ??= {};
        final current = days[day] ?? FlowTotals.zero(currency);
        days[day] = switch (FlowType.fromStorage(row.read(_t.type)!)) {
          FlowType.income => FlowTotals(
            income: amount,
            expense: current.expense,
          ),
          FlowType.expense => FlowTotals(
            income: current.income,
            expense: amount,
          ),
        };
      }
      return result;
    });
  }

  @override
  Stream<Map<Currency, Map<String, Money>>> watchExpensesByCategory(
    Period period, {
    required CivilDate today,
  }) {
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([_t.currencyCode, _t.categoryId, sum])
      ..where(
        _t.isRealised(today) &
            _t.type.equals(FlowType.expense.storageKey) &
            _t.isBetween(period.start, period.end),
      )
      ..groupBy([_t.currencyCode, _t.categoryId]);
    return query.watch().map((rows) {
      final result = <Currency, Map<String, Money>>{};
      for (final row in rows) {
        final currency = Currency.fromCode(row.read(_t.currencyCode)!);
        (result[currency] ??= {})[row.read(_t.categoryId)!] = Money(
          row.read(sum) ?? 0,
          currency,
        );
      }
      return result;
    });
  }

  Future<Result<Transaction, TransactionFailure>> _mark(
    String id, {
    required Expression<bool> Function(Transactions t) where,
    required TransactionsCompanion companion,
  }) => _db.transaction(() async {
    final count = await (_db.update(
      _t,
    )..where((t) => t.id.equals(id) & where(t))).write(companion);
    if (count == 0) return const Err(TransactionNotFound());
    return Ok(_toDomain((await _find(id))!));
  });

  /// Règles vérifiées avant d'écrire ; les déclencheurs SQL en sont le dernier
  /// rempart.
  Future<TransactionFailure?> _check(TransactionDraft draft) async {
    final amount = checkAmount(draft.amount);
    if (amount != null) return amount;
    final category = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(draft.categoryId))).getSingleOrNull();
    if (category == null) return const TransactionCategoryNotFound();
    if (category.type != draft.type.storageKey) {
      return const TransactionCategoryTypeMismatch();
    }
    return null;
  }

  Future<TransactionRow?> _find(String id) =>
      (_db.select(_t)..where((t) => t.id.equals(id))).getSingleOrNull();

  static List<Transaction> _toDomainList(List<TransactionRow> rows) =>
      rows.map(_toDomain).toList(growable: false);

  static Transaction _toDomain(TransactionRow row) => Transaction(
    id: row.id,
    type: FlowType.fromStorage(row.type),
    amount: Money(row.amountMinor, Currency.fromCode(row.currencyCode)),
    categoryId: row.categoryId,
    description: row.description,
    occurredOn: CivilDate.parse(row.occurredOn),
    occurredTime: CivilTime.parse(row.occurredTime),
    source: TransactionSource.fromStorage(row.source),
    createdAt: fromMillis(row.createdAt)!,
    updatedAt: fromMillis(row.updatedAt)!,
    deletedAt: fromMillis(row.deletedAt),
    importBatchId: row.importBatchId,
  );
}
