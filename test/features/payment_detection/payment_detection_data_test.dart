import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/diagnostics_providers.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/error/result.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/civil_date.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';
import 'package:pandigo/features/payment_detection/data/drift_payment_detection_repository.dart';
import 'package:pandigo/features/payment_detection/domain/payment_detection_providers.dart';
import 'package:pandigo/features/payment_detection/domain/payment_detection_repository.dart';
import 'package:pandigo/features/payment_detection/domain/payment_notification.dart';
import 'package:pandigo/features/payment_detection/domain/payment_suggestion.dart';
import 'package:pandigo/features/settings/data/drift_settings_repository.dart';
import 'package:pandigo/features/settings/domain/settings_providers.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:pandigo/features/transactions/domain/transaction_repository.dart';
import 'package:riverpod/riverpod.dart';

import '../../core/database/test_database.dart';

/// Service Android simulé.
class FakeNotificationSource implements PaymentNotificationSource {
  FakeNotificationSource({this.access = true});

  bool access;
  bool listening = false;
  final queue = <PaymentNotification>[];
  int drains = 0;

  @override
  bool get supported => true;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<bool> requestAccess() async => access;

  @override
  Future<void> setListening({required bool listening}) async =>
      this.listening = listening;

  @override
  Future<List<PaymentNotification>> drain() async {
    drains++;
    final items = [...queue];
    queue.clear();
    return items;
  }
}

PaymentNotification notification(String key, String text) =>
    PaymentNotification(
      key: key,
      packageName: 'com.wave.personal',
      postedAt: DateTime(2026, 11, 14, 13, 52),
      title: '',
      text: text,
    );

void main() {
  late TestClock time;
  late PandigoDatabase db;
  late DriftPaymentDetectionRepository repository;

  setUp(() {
    time = TestClock();
    db = memoryDatabase(time);
    repository = DriftPaymentDetectionRepository(db, clock: time.clock);
  });

  tearDown(() => db.close());

  DetectedPayment payment(String key, int amount) => (
    key: key,
    amount: Money(amount, Currency.xof),
    sourcePackage: 'com.wave.personal',
    detectedAt: DateTime(2026, 11, 14, 13, 52),
  );

  test('détection compilée par défaut ; la version site la retire (D-68)', () {
    expect(AndroidNotificationSource.detectionBuilt, isTrue);
    expect(AndroidNotificationSource(supported: false).supported, isFalse);
  });

  group('DriftPaymentDetectionRepository', () {
    test('une même notification ne crée qu’une suggestion (D-59)', () async {
      expect(await repository.addDetected([payment('a', 3500)]), 1);
      expect(
        await repository.addDetected([payment('a', 3500), payment('b', 900)]),
        1,
      );
      final pending = await repository.watchPending().first;
      expect(pending.map((s) => s.amount.minor), [3500, 900]);
      expect(pending.first.detectedAt, DateTime(2026, 11, 14, 13, 52));
    });

    test('ignorée ou acceptée, elle ne revient pas', () async {
      await repository.addDetected([payment('a', 3500), payment('b', 900)]);
      final [first, second] = await repository.watchPending().first;
      await repository.ignore(first.id);
      final created = await DriftTransactionRepository(db, clock: time.clock)
          .create(
            TransactionDraft(
              type: FlowType.expense,
              amount: const Money(900, Currency.xof),
              categoryId: presetId('food'),
              description: null,
              occurredOn: CivilDate(2026, 11, 14),
              occurredTime: CivilTime(13, 52),
              source: TransactionSource.notification,
            ),
          );
      final txId = (created as Ok<Transaction, TransactionFailure>).value.id;
      await repository.accept(second.id, txId);
      expect(await repository.watchPending().first, isEmpty);
      expect(await repository.addDetected([payment('a', 3500)]), 0);
      final rows = await db.select(db.paymentSuggestions).get();
      expect(
        {for (final r in rows) r.status: r.transactionId},
        {'ignored': null, 'accepted': txId},
      );
    });

    test('détection désactivée par défaut, réglage de l’appareil', () async {
      expect(await repository.watchEnabled().first, isFalse);
      await repository.setEnabled(enabled: true);
      expect(await repository.watchEnabled().first, isTrue);
      expect(
        DriftPaymentDetectionRepository.enabledKey,
        isNot(isIn(['onboarding_completed', 'main_currency'])),
      );
    });

    test('effacée avec toutes les données (D-39)', () async {
      await repository.addDetected([payment('a', 3500)]);
      await db.eraseAllData();
      expect(await db.select(db.paymentSuggestions).get(), isEmpty);
    });
  });

  group('PaymentDetectionSync', () {
    late FakeNotificationSource source;
    late ProviderContainer container;

    setUp(() {
      source = FakeNotificationSource();
      container = ProviderContainer(
        overrides: [
          paymentDetectionRepositoryProvider.overrideWithValue(repository),
          paymentNotificationSourceProvider.overrideWithValue(source),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db, clock: time.clock),
          ),
          diagnosticsLogProvider.overrideWithValue(MemoryDiagnosticsLog()),
        ],
      );
    });

    tearDown(() => container.dispose());

    PaymentDetectionSync sync() => container.read(paymentDetectionSyncProvider);

    test('désactivée : la file est vidée, rien n’est créé', () async {
      source.queue.add(notification('a', 'Paiement de 3 500 F effectué'));
      expect(await sync().run(), 0);
      expect(source.queue, isEmpty);
      expect(await repository.watchPending().first, isEmpty);
    });

    test('activée : seuls les paiements deviennent des suggestions', () async {
      await repository.setEnabled(enabled: true);
      source.queue.addAll([
        notification('a', 'Paiement de 3 500 F effectué'),
        notification('b', 'Vous avez reçu 5 000 F de Moussa'),
        notification('c', 'Bonus de 20 % ce week-end'),
      ]);
      expect(await sync().run(), 1);
      final [suggestion] = await repository.watchPending().first;
      expect(suggestion.amount, const Money(3500, Currency.xof));
    });

    test('accès retiré dans le système : la détection s’arrête', () async {
      await repository.setEnabled(enabled: true);
      source
        ..access = false
        ..listening = true
        ..queue.add(notification('a', 'Paiement de 3 500 F effectué'));
      expect(await sync().run(), 0);
      expect(await repository.watchEnabled().first, isFalse);
      expect(source.listening, isFalse);
    });
  });
}
