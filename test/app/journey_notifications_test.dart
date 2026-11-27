import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/database/preset_categories.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/notifications/domain/notifications.dart';
import 'package:pandigo/features/notifications/domain/notifications_repository.dart';
import 'package:pandigo/features/notifications/presentation/notification_coordinator.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';

/// Notificateur simulé : ce qui est affiché et programmé.
class FakeNotifier implements LocalNotifier {
  bool grant = true;
  int requests = 0;
  final shown = <String>[];
  final scheduled = <int, DateTime>{};
  final daily = <int, int>{};

  @override
  Future<bool> permissionGranted() async => false;

  @override
  Future<bool> requestPermission() async {
    requests++;
    return grant;
  }

  @override
  Future<void> show(
    int id, {
    required NoticeChannel channel,
    required String title,
    required String body,
  }) async => shown.add('$title | $body');

  @override
  Future<void> scheduleAt(
    int id,
    DateTime at, {
    required NoticeChannel channel,
    required String title,
    required String body,
  }) async => scheduled[id] = at;

  @override
  Future<void> scheduleDaily(
    int id,
    int hour, {
    required NoticeChannel channel,
    required String title,
    required String body,
  }) async => daily[id] = hour;

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    daily.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    scheduled.clear();
    daily.clear();
  }

  @override
  Future<void> setDetectionNotices({
    required bool enabled,
    required String title,
    required String body,
  }) async {}
}

/// Notifications (D-67) : réglages, autorisation refusée puis accordée,
/// opérations à venir, rappel du soir et seuil de budget ; sur une vraie
/// base.
void main() {
  late PandigoDatabase db;
  late FakeNotifier notifier;
  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  setUp(() {
    notifier = FakeNotifier();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14, 11, 40).millisecondsSinceEpoch,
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

  String preset(String key) =>
      presetCategories.firstWhere((p) => p.key == key).id;

  Future<void> expense(int amount, CivilDate on, String description) async {
    await DriftTransactionRepository(db, clock: clock).create(
      TransactionDraft(
        type: FlowType.expense,
        amount: Money(amount, Currency.xof),
        categoryId: preset('food'),
        description: description,
        occurredOn: on,
        occurredTime: CivilTime(10, 0),
      ),
    );
  }

  Future<void> launch(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'onboarding_completed',
              value: 'true',
              updatedAt: 0,
            ),
          );
      await DriftBudgetRepository(db, clock: clock).create(
        categoryId: preset('food'),
        period: PeriodKind.monthly,
        limit: const Money(10000, Currency.xof),
      );
      await expense(75000, CivilDate(2026, 11, 20), 'Loyer');
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pandigoOverrides(
            database: db,
            log: MemoryDiagnosticsLog(),
            notifications: AndroidNotificationSource(supported: false),
            notifier: notifier,
          ),
          clockProvider.overrideWithValue(clock),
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
    await tester.pump(const Duration(seconds: 6));
    await tester.runAsync(db.close);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  testWidgets('réglages, autorisation, rappels et budget', (tester) async {
    await launch(tester);
    // Dans l'application, AppLifecycleHooks le démarre (bootstrap).
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PandigoApp)),
    );
    container.read(notificationCoordinatorProvider).start();
    await settle(tester);
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    await tester.scrollUntilVisible(
      find.text('Notifications'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Désactivées'), findsOneWidget);
    await tapText(tester, 'Notifications');
    expect(find.textContaining('sans connexion'), findsOneWidget);

    // Autorisation refusée : rien n'est activé, le toast propose les
    // réglages.
    notifier.grant = false;
    await tapText(tester, 'Budgets');
    expect(notifier.requests, 1);
    expect(find.textContaining('Notifications refusées'), findsOneWidget);
    expect(find.text('Réglages'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));

    notifier.grant = true;
    await tapText(tester, 'Budgets');
    await tapText(tester, 'Opérations à venir');
    expect(
      notifier.scheduled[NoticeIds.plannedFirst],
      DateTime(2026, 11, 20, 9),
    );
    await tapText(tester, 'Rappel de saisie');
    expect(notifier.daily[NoticeIds.reminder], 20);
    await tapText(tester, '22 h');
    expect(notifier.daily[NoticeIds.reminder], 22);

    // Une dépense fait passer le budget Alimentation à 85 %.
    await tester.runAsync(
      () => expense(8500, CivilDate(2026, 11, 14), 'Marché'),
    );
    await settle(tester);
    expect(
      notifier.shown.single,
      startsWith('Budget Alimentation bientôt atteint | 85 % consommés'),
    );
    // Une seconde dépense dans la même zone : pas de nouvelle notification.
    await tester.runAsync(() => expense(500, CivilDate(2026, 11, 14), 'Pain'));
    await settle(tester);
    expect(notifier.shown, hasLength(1));

    // Désactiver les opérations à venir annule leurs rappels.
    await tapText(tester, 'Opérations à venir');
    expect(notifier.scheduled, isEmpty);
    expect(find.byType(PdgToast), findsNothing);
    await close(tester);
  });
}
