import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../../../core/database/predicates.dart';
import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';
import '../domain/balance_repository.dart';

/// Solde initial (journal en ajout seul) et solde calculé, en base SQLite.
final class DriftBalanceRepository implements BalanceRepository {
  DriftBalanceRepository(
    this._db, {
    required this._clock,
    this._newId = newUuid,
  });

  final PandigoDatabase _db;
  final Clock _clock;
  final String Function() _newId;

  OpeningBalanceRevisions get _o => _db.openingBalanceRevisions;

  @override
  Stream<Map<Currency, OpeningBalance>> watchOpeningBalances() =>
      (_db.select(_o)..where((o) => o.supersededAt.isNull())).watch().map(
        (rows) => {
          for (final row in rows)
            Currency.fromCode(row.currencyCode): OpeningBalance(
              amount: Money(
                row.amountMinor,
                Currency.fromCode(row.currencyCode),
              ),
              recordedAt: fromMillis(row.createdAt)!,
            ),
        },
      );

  @override
  Future<OpeningBalance> setOpeningBalance(Money amount) =>
      _db.transaction(() async {
        final now = nowMillis(_clock);
        await _supersede(amount.currency, now);
        await _db
            .into(_o)
            .insert(
              OpeningBalanceRevisionsCompanion.insert(
                id: _newId(),
                currencyCode: amount.currency.code,
                amountMinor: amount.minor,
                createdAt: now,
              ),
            );
        return OpeningBalance(amount: amount, recordedAt: fromMillis(now)!);
      });

  @override
  Future<void> removeOpeningBalance(Currency currency) =>
      _supersede(currency, nowMillis(_clock));

  @override
  Stream<Map<Currency, Money>> watchBalances({required CivilDate today}) {
    final t = _db.transactions;
    final signed = CaseWhenExpression<int>(
      cases: [
        CaseWhen(
          t.type.equals(FlowType.expense.storageKey),
          then: -t.amountMinor,
        ),
      ],
      orElse: t.amountMinor,
    ).sum();
    final flows = _db.selectOnly(t)
      ..addColumns([t.currencyCode, signed])
      ..where(t.isRealised(today))
      ..groupBy([t.currencyCode]);
    final openings = _db.selectOnly(_o)
      ..addColumns([_o.currencyCode, _o.amountMinor])
      ..where(_o.supersededAt.isNull());
    // Les deux requêtes sont relues ensemble à chaque écriture sur l'une des
    // deux tables.
    return _db.customSelect('SELECT 1', readsFrom: {t, _o}).watch().asyncMap((
      _,
    ) async {
      final balances = <Currency, Money>{};
      void add(String code, int minor) {
        final currency = Currency.fromCode(code);
        balances[currency] =
            (balances[currency] ?? Money.zero(currency)) +
            Money(minor, currency);
      }

      for (final row in await openings.get()) {
        add(row.read(_o.currencyCode)!, row.read(_o.amountMinor)!);
      }
      for (final row in await flows.get()) {
        add(row.read(t.currencyCode)!, row.read(signed) ?? 0);
      }
      return balances;
    });
  }

  Future<void> _supersede(Currency currency, int now) =>
      (_db.update(_o)..where(
            (o) =>
                o.currencyCode.equals(currency.code) & o.supersededAt.isNull(),
          ))
          .write(OpeningBalanceRevisionsCompanion(supersededAt: Value(now)));
}
