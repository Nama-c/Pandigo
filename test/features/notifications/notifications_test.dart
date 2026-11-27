import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/features/budgets/domain/budget.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/notifications/data/drift_notifications_repository.dart';
import 'package:pandigo/features/notifications/domain/notifications.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

import '../../core/database/test_database.dart';

/// Règles des notifications (D-67) et leurs réglages.
void main() {
  final now = DateTime(2026, 11, 14, 12, 40);
  Money xof(int v) => Money(v, Currency.xof);

  Transaction planned(String id, CivilDate on) => Transaction(
    id: id,
    type: FlowType.expense,
    amount: xof(75000),
    categoryId: 'c',
    description: 'Loyer',
    occurredOn: on,
    occurredTime: CivilTime(9, 0),
    source: TransactionSource.manual,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
  );

  BudgetUsage usage(String id, int spent, {bool suspended = false}) =>
      BudgetUsage(
        budget: Budget(
          id: id,
          categoryId: 'c',
          period: PeriodKind.monthly,
          limit: xof(10000),
          suspendedAt: suspended ? now : null,
          createdAt: now,
          updatedAt: now,
          deletedAt: null,
        ),
        period: Period.containing(PeriodKind.monthly, CivilDate(2026, 11, 14)),
        spent: xof(spent),
      );

  test('opérations planifiées : le matin de leur date, à venir seulement', () {
    final notices = plannedNotices([
      planned('a', CivilDate(2026, 11, 20)),
      planned('b', CivilDate(2026, 12, 1)),
    ], now: now);
    expect(notices.map((n) => n.at), [
      DateTime(2026, 11, 20, 9),
      DateTime(2026, 12, 1, 9),
    ]);
    expect(notices.map((n) => n.id), [
      NoticeIds.plannedFirst,
      NoticeIds.plannedFirst + 1,
    ]);
    // Le jour même, après 9 h : trop tard.
    expect(
      plannedNotices([planned('c', CivilDate(2026, 11, 14))], now: now),
      isEmpty,
    );
    final many = [
      for (var i = 1; i <= 60; i++)
        planned('$i', CivilDate(2026, 11, 14).addDays(i)),
    ];
    expect(plannedNotices(many, now: now), hasLength(maxPlannedNotices));
  });

  test('budgets : chaque seuil une fois par période', () {
    final key = budgetNoticeKey(usage('b', 0));
    expect(key, 'b:2026-11-01');
    expect(budgetCrossings([usage('b', 7999)], {}), isEmpty);
    expect(
      budgetCrossings([usage('b', 8000)], {}).single.level,
      BudgetStatus.warn,
    );
    expect(budgetCrossings([usage('b', 9000)], {key: 'warn'}), isEmpty);
    expect(
      budgetCrossings([usage('b', 10000)], {key: 'warn'}).single.level,
      BudgetStatus.over,
    );
    expect(budgetCrossings([usage('b', 12000)], {key: 'over'}), isEmpty);
    expect(budgetCrossings([usage('b', 12000, suspended: true)], {}), isEmpty);
  });

  group('DriftNotificationsRepository', () {
    late TestClock time;
    late PandigoDatabase db;
    late DriftNotificationsRepository repo;

    setUp(() {
      time = TestClock();
      db = memoryDatabase(time);
      repo = DriftNotificationsRepository(db, clock: time.clock);
    });
    tearDown(() => db.close());

    test('tout désactivé par défaut, rappel à 20 h', () async {
      expect(await repo.watch().first, const NotificationSettings());
      expect((await repo.watch().first).reminderHour, 20);
    });

    test('réglages enregistrés, effacés avec les données', () async {
      const settings = NotificationSettings(
        budget: true,
        reminder: true,
        reminderHour: 22,
      );
      await repo.save(settings);
      expect(await repo.watch().first, settings);
      await db.eraseAllData();
      expect(await repo.watch().first, const NotificationSettings());
    });

    test('seuils signalés, les anciennes périodes oubliées', () async {
      await repo.markBudgetAlerts({'b:2026-11-01': 'warn'});
      await repo.markBudgetAlerts({
        'b:2026-11-01': 'over',
        'c:2026-08-01': 'warn',
      });
      expect(await repo.sentBudgetAlerts(), {'b:2026-11-01': 'over'});
    });
  });
}
