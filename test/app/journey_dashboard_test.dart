import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/database_providers.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/diagnostics_providers.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/money/money.dart';
import 'package:pandigo/core/time/period.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/balance/domain/balance_providers.dart';
import 'package:pandigo/features/balance/domain/balance_repository.dart';
import 'package:pandigo/features/budgets/data/drift_budget_repository.dart';
import 'package:pandigo/features/budgets/domain/budget_providers.dart';
import 'package:pandigo/features/budgets/presentation/new_budget_page.dart';
import 'package:pandigo/features/categories/data/drift_category_repository.dart';
import 'package:pandigo/features/categories/domain/category.dart';
import 'package:pandigo/features/categories/domain/category_providers.dart';
import 'package:pandigo/features/payment_detection/data/android_notification_source.dart';
import 'package:pandigo/features/payment_detection/data/drift_payment_detection_repository.dart';
import 'package:pandigo/features/payment_detection/domain/payment_detection_providers.dart';
import 'package:pandigo/features/security/data/secret_store.dart';
import 'package:pandigo/features/security/data/stored_security_repository.dart';
import 'package:pandigo/features/security/domain/security_providers.dart';
import 'package:pandigo/features/settings/data/drift_settings_repository.dart';
import 'package:pandigo/features/settings/domain/settings_providers.dart';
import 'package:pandigo/features/transactions/data/drift_transaction_repository.dart';
import 'package:pandigo/features/transactions/domain/transaction.dart';
import 'package:pandigo/features/transactions/domain/transaction_providers.dart';
import 'package:pandigo/features/transactions/presentation/transaction_detail_page.dart';
import 'package:riverpod/misc.dart' show Override;

import '../core/database/test_database.dart';

/// Tableau de bord (E05, étape 8) sur une vraie base en mémoire, le samedi
/// 14 novembre 2026 : états vides, solde, période, ligne budget, alertes,
/// répartition, dernières transactions et accès aux autres écrans.
void main() {
  late PandigoDatabase db;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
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

  /// Ouvre l'application déjà configurée, sur l'accueil.
  Future<void> launch(
    WidgetTester tester, {
    List<Override>? repositories,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'onboarding_completed',
              value: 'true',
              updatedAt: 0,
            ),
          ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...?repositories,
          if (repositories == null)
            ...pandigoOverrides(database: db, log: MemoryDiagnosticsLog()),
          clockProvider.overrideWithValue(
            Clock.fixed(DateTime(2026, 11, 14, 12, 40)),
          ),
        ],
        child: const PandigoApp(),
      ),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ouvrir Pandigo'));
    await settle(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(db.close);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  const n = ' ';
  const sp = ' ';
  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  Future<void> expense(
    String category,
    int amount, {
    CivilDate? on,
    String? description,
    FlowType type = FlowType.expense,
    Currency currency = Currency.xof,
  }) async {
    final repo = DriftTransactionRepository(db, clock: clock);
    await repo.create(
      TransactionDraft(
        type: type,
        amount: Money(amount, currency),
        categoryId: presetId(category),
        occurredOn: on ?? CivilDate(2026, 11, 14),
        occurredTime: CivilTime(9, 0),
        description: description,
      ),
    );
  }

  Future<void> budget(String category, int limit, PeriodKind period) =>
      DriftBudgetRepository(db, clock: clock).create(
        categoryId: presetId(category),
        period: period,
        limit: Money(limit, Currency.xof),
      );

  testWidgets('E05 vide : solde, budget, répartition, dernières', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('SOLDE DU COMPTE'), findsOneWidget);
    expect(
      find.text('Ajoutez un revenu ou une dépense pour le calculer'),
      findsOneWidget,
    );
    expect(find.text('Nov. 2026'), findsOneWidget);
    expect(find.text('Revenus · ce mois'), findsOneWidget);
    expect(find.text('Aucun budget mensuel'), findsOneWidget);
    expect(
      find.text('La répartition apparaîtra dès votre première dépense.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Aucune transaction pour l’instant. Commencez par votre dépense du '
        'jour.',
      ),
      findsOneWidget,
    );

    await tapText(tester, 'Semaine');
    expect(find.text('9–15 nov.'), findsOneWidget);
    expect(find.text('Revenus · cette semaine'), findsOneWidget);
    expect(find.text('Aucun budget hebdomadaire'), findsOneWidget);

    // « Ajouter une dépense » ouvre E08.
    await tapText(tester, 'Ajouter une dépense');
    expect(find.text('Nouvelle transaction'), findsOneWidget);
    await close(tester);
  });

  testWidgets('E05 avec données : solde, tuiles, alertes, répartition', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await expense('salary', 220000, type: FlowType.income);
      await expense('food', 8600, description: 'Marché');
      await expense('transport', 3500, on: CivilDate(2026, 11, 13));
      await expense('leisure', 22600, on: CivilDate(2026, 11, 2));
      await expense('health', 1000, on: CivilDate(2026, 11, 3));
      await expense('housing', 900, on: CivilDate(2026, 11, 4));
      await expense('education', 500, on: CivilDate(2026, 11, 5));
      // Hors du mois, planifiée, autre devise : hors des tuiles.
      await expense('food', 5000, on: CivilDate(2026, 10, 31));
      await expense('food', 7000, on: CivilDate(2026, 11, 20));
      await expense('food', 1250, currency: Currency.eur);
      await budget('food', 10000, PeriodKind.monthly);
      await budget('leisure', 20000, PeriodKind.monthly);
      await budget('transport', 30000, PeriodKind.monthly);
    });
    await launch(tester);

    // Solde : toutes dates réalisées, devise principale seulement.
    // 220 000 − (8 600 + 3 500 + 22 600 + 1 000 + 900 + 500 + 5 000).
    expect(find.text('177${n}900 FCFA', findRichText: true), findsOneWidget);
    expect(
      find.text('Au 14 nov. 2026 · revenus moins dépenses enregistrés'),
      findsOneWidget,
    );
    expect(
      find.text('Les opérations en EUR ne sont pas comptées ici.'),
      findsOneWidget,
    );
    // Tuile des revenus et ligne du salaire.
    expect(find.text('+220${n}000'), findsNWidgets(2));
    expect(find.text('−${'37${n}100'}'), findsOneWidget);

    // Ligne budget : 60 000 budgétés, 34 700 dépensés dans les catégories.
    expect(find.text('Reste à dépenser'), findsOneWidget);
    expect(find.text('25${n}300 FCFA', findRichText: true), findsOneWidget);
    expect(
      find.text('sur 60${n}000 budgétés · 16 jours restants'),
      findsOneWidget,
    );

    // Alertes : Loisirs dépassé, puis Alimentation à 86 %.
    expect(find.text('Loisirs dépasse son budget'), findsOneWidget);
    expect(
      find.text('+2${n}600${sp}FCFA au-delà de 20${n}000'),
      findsOneWidget,
    );
    expect(find.text('Alimentation à 86 %'), findsOneWidget);
    expect(find.text('1${n}400${sp}FCFA restants'), findsOneWidget);

    // Répartition : 4 catégories, puis « Autres (2) ».
    expect(find.text('Loisirs'), findsWidgets);
    expect(find.text('Autres (2)'), findsOneWidget);

    // Dernières transactions : les 4 plus récentes, réalisées.
    expect(find.text('Marché'), findsOneWidget);
    expect(find.text('Alimentation · Aujourd’hui'), findsWidgets);
    expect(find.text('Transport · Hier'), findsOneWidget);

    // Une alerte mène à E12 sur la même période.
    await tapText(tester, 'Semaine');
    expect(find.text('Aucun budget hebdomadaire'), findsOneWidget);
    expect(find.text('Loisirs dépasse son budget'), findsNothing);
    await tapText(tester, 'Mois');
    await tapText(tester, 'Loisirs dépasse son budget');
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('DÉPASSEMENT TOTAL'), findsNothing);
    expect(find.text('RESTANT'), findsOneWidget);

    // « Alertes de budget » désactivé : plus d'alerte (E15).
    await tester.runAsync(
      () => DriftSettingsRepository(
        db,
        clock: clock,
      ).setBudgetAlertsEnabled(enabled: false),
    );
    await tapText(tester, 'Accueil');
    expect(find.text('Loisirs dépasse son budget'), findsNothing);

    // Une ligne ouvre E07.
    await tapText(tester, 'Marché');
    expect(find.byType(TransactionDetailPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('« Créer un budget » de E05 : E13 sur la période, puis E12', (
    tester,
  ) async {
    await launch(tester);
    await tapText(tester, 'Semaine');
    await tapText(tester, 'Créer un budget');
    expect(find.byType(NewBudgetPage), findsOneWidget);
    await tapText(tester, 'Transport');
    await tapText(tester, '10${n}000');
    await tapText(tester, 'Créer le budget');
    expect(
      find.text('Budget Transport créé · 10${n}000${sp}FCFA / semaine'),
      findsOneWidget,
    );
    // E12 sur les budgets hebdomadaires.
    expect(find.text('Semaine du 9 au 15 nov.'), findsOneWidget);

    // De retour sur l'accueil, la ligne budget de la semaine est là.
    await tapText(tester, 'Accueil');
    expect(find.text('Reste à dépenser'), findsOneWidget);
    expect(
      find.text('sur 10${n}000 budgétés · 1 jour restant'),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('E05 en erreur : carte d\'erreur, puis « Réessayer »', (
    tester,
  ) async {
    final balance = _FlakyBalanceRepository();
    await launch(
      tester,
      // Les dépôts de l'application, sauf celui du solde.
      repositories: [
        databaseProvider.overrideWithValue(db),
        diagnosticsLogProvider.overrideWithValue(MemoryDiagnosticsLog()),
        categoryRepositoryProvider.overrideWithValue(
          DriftCategoryRepository(db, clock: clock),
        ),
        transactionRepositoryProvider.overrideWithValue(
          DriftTransactionRepository(db, clock: clock),
        ),
        budgetRepositoryProvider.overrideWithValue(
          DriftBudgetRepository(db, clock: clock),
        ),
        settingsRepositoryProvider.overrideWithValue(
          DriftSettingsRepository(db, clock: clock),
        ),
        balanceRepositoryProvider.overrideWithValue(balance),
        securityRepositoryProvider.overrideWithValue(
          StoredSecurityRepository(const SystemSecretStore(), db, clock: clock),
        ),
        paymentDetectionRepositoryProvider.overrideWithValue(
          DriftPaymentDetectionRepository(db, clock: clock),
        ),
        paymentNotificationSourceProvider.overrideWithValue(
          AndroidNotificationSource(supported: false),
        ),
      ],
    );
    expect(find.text('Impossible de charger vos données'), findsOneWidget);
    expect(
      find.text(
        'Vos transactions sont intactes sur l’appareil. Réessayez dans un '
        'instant.',
      ),
      findsOneWidget,
    );
    balance.failing = false;
    await tapText(tester, 'Réessayer');
    expect(find.text('Impossible de charger vos données'), findsNothing);
    expect(find.text('SOLDE DU COMPTE'), findsOneWidget);
    await close(tester);
  });
}

/// Dépôt du solde qui échoue tant que [failing] est vrai.
class _FlakyBalanceRepository implements BalanceRepository {
  bool failing = true;

  @override
  Stream<Map<Currency, Money>> watchBalances({required CivilDate today}) =>
      failing
      ? Stream.error(StateError('base illisible'))
      : Stream.value(const {});

  @override
  Stream<Map<Currency, OpeningBalance>> watchOpeningBalances() =>
      Stream.value(const {});

  @override
  Future<OpeningBalance> setOpeningBalance(Money amount) =>
      throw UnimplementedError();

  @override
  Future<void> removeOpeningBalance(Currency currency) async {}
}
