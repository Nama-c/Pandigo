import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/app/router/app_router.dart' show welcomeToastDelay;
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';
import 'package:pandigo/features/payment_detection/domain/payment_detection_providers.dart';
import 'package:pandigo/features/payment_detection/domain/payment_detection_repository.dart';
import 'package:pandigo/features/payment_detection/domain/payment_notification.dart';

/// Service Android simulé : l'accès est accordé à la demande.
class FakeNotificationSource implements PaymentNotificationSource {
  bool access = false;
  bool listening = false;
  int requests = 0;
  final queue = <PaymentNotification>[];

  @override
  bool get supported => true;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<bool> requestAccess() async {
    requests++;
    return access = true;
  }

  @override
  Future<void> setListening({required bool listening}) async =>
      this.listening = listening;

  @override
  Future<List<PaymentNotification>> drain() async {
    final items = [...queue];
    queue.clear();
    return items;
  }
}

/// Détection des paiements (étape 14, §3.20, D-58, D-59) : activation dans
/// E24, cartes de suggestion, « Ignorer », « Vérifier et ajouter » vers E09
/// prérempli, doublon possible, désactivation ; sur une vraie base.
void main() {
  late PandigoDatabase db;
  late FakeNotificationSource source;

  setUp(() {
    source = FakeNotificationSource();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
  });

  final clock = Clock.fixed(DateTime(2026, 11, 14, 15, 10));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> launch(WidgetTester tester, {bool firstUse = false}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (!firstUse) {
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
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pandigoOverrides(
            database: db,
            log: MemoryDiagnosticsLog(),
            notifications: source,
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

  /// Relève des notifications, comme au retour au premier plan.
  Future<void> sync(WidgetTester tester) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PandigoApp)),
    );
    await tester.runAsync(
      () => container.read(paymentDetectionSyncProvider).run(),
    );
    await settle(tester);
  }

  PaymentNotification wave(String key, String text, {int minute = 52}) =>
      PaymentNotification(
        key: key,
        packageName: 'com.wave.personal',
        postedAt: DateTime(2026, 11, 14, 13, minute),
        title: '',
        text: text,
      );

  Future<void> openDetection(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    await tester.scrollUntilVisible(
      find.text('Détection des paiements'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapText(tester, 'Détection des paiements');
    expect(
      find.text('Saisissez vos dépenses mobiles en un geste'),
      findsOneWidget,
    );
  }

  /// E15 est une liste paresseuse : remonter jusqu'au bouton Retour.
  Future<void> leaveSettings(WidgetTester tester) async {
    final back = find.byWidgetPredicate(
      (w) => w is PdgIconButton && w.semanticLabel == 'Retour',
    );
    await tester.scrollUntilVisible(
      back,
      -300,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(tester, back);
    expect(find.text('Tableau de bord'), findsOneWidget);
  }

  testWidgets('activer, ignorer, accepter, doublon, désactiver', (
    tester,
  ) async {
    await launch(tester);
    // Désactivée : aucune carte, même avec une notification en attente.
    source.queue.add(wave('a', 'Paiement de 900 F effectué'));
    await sync(tester);
    expect(find.text('PAIEMENT DÉTECTÉ · À CONFIRMER'), findsNothing);

    await openDetection(tester);
    expect(find.text('Android uniquement'), findsOneWidget);
    await tapText(tester, 'Autoriser l’accès aux notifications');
    expect(source.requests, 1);
    expect(source.listening, isTrue);
    expect(find.text('Détection activée'), findsWidgets);
    expect(find.text('Activée'), findsOneWidget);
    await leaveSettings(tester);

    source.queue.addAll([
      wave('b', 'Vous avez payé 3.500F à Boutique Awa'),
      wave('c', 'Paiement de 1 200 F effectué', minute: 58),
      wave('d', 'Vous avez reçu 5 000 F de Moussa'),
    ]);
    await sync(tester);
    expect(find.text('PAIEMENT DÉTECTÉ · À CONFIRMER'), findsNWidgets(2));
    expect(find.text('Paiement mobile · 13:58'), findsOneWidget);
    expect(find.text('−1 200'), findsOneWidget);

    // Ignorer la plus récente, en haut.
    await tap(tester, find.text('Ignorer').first);
    expect(find.text('Suggestion ignorée'), findsOneWidget);
    expect(find.text('PAIEMENT DÉTECTÉ · À CONFIRMER'), findsOneWidget);

    // Vérifier et ajouter : E09 prérempli, enregistré seulement après.
    await tapText(tester, 'Vérifier et ajouter');
    expect(find.text('Paiement mobile'), findsOneWidget);
    var rows = await tester.runAsync(() => db.select(db.transactions).get());
    expect(rows, isEmpty);
    await tapText(tester, 'Enregistrer la dépense');
    rows = await tester.runAsync(() => db.select(db.transactions).get());
    expect(rows!.single.amountMinor, 3500);
    expect(rows.single.source, 'notification');
    expect(rows.single.occurredTime, '13:52');
    expect(find.text('PAIEMENT DÉTECTÉ · À CONFIRMER'), findsNothing);
    final suggestions = await tester.runAsync(
      () => db.select(db.paymentSuggestions).get(),
    );
    expect(
      {for (final s in suggestions!) s.amountMinor: s.status},
      {3500: 'accepted', 1200: 'ignored'},
    );
    expect(
      suggestions.firstWhere((s) => s.amountMinor == 3500).transactionId,
      rows.single.id,
    );

    // Un second paiement du même montant le même jour : signalé (D-59).
    source.queue.add(wave('e', 'Paiement de 3 500 F effectué', minute: 59));
    await sync(tester);
    expect(find.textContaining('existe déjà ce jour-là'), findsOneWidget);

    await openDetection(tester);
    await tapText(tester, 'Désactiver la détection');
    expect(find.text('Détection désactivée'), findsWidgets);
    expect(source.listening, isFalse);
    expect(find.text('Désactivée'), findsOneWidget);
    await leaveSettings(tester);
    expect(find.text('PAIEMENT DÉTECTÉ · À CONFIRMER'), findsNothing);
    await close(tester);
  });

  /// Première ouverture : présentation passée, configuration passée.
  Future<void> skipOnboarding(WidgetTester tester) async {
    await tapText(tester, 'Passer');
    await tapText(tester, 'Passer la configuration');
    // L'accueil, puis E24 par-dessus après le délai du toast de bienvenue.
    await tester.pump(welcomeToastDelay);
    await settle(tester);
  }

  testWidgets('première ouverture : proposée après la configuration (D-61)', (
    tester,
  ) async {
    await launch(tester, firstUse: true);
    await skipOnboarding(tester);
    expect(
      find.text('Saisissez vos dépenses mobiles en un geste'),
      findsOneWidget,
    );
    // « Plus tard » : l'accueil et le toast de bienvenue, rien d'activé.
    await tapText(tester, 'Plus tard');
    // Puis la vérification des mises à jour (D-70).
    await tapText(tester, 'Plus tard');
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Bienvenue sur Pandigo'), findsOneWidget);
    expect(source.requests, 0);
    await close(tester);
  });

  testWidgets('première ouverture : autorisée tout de suite (D-61)', (
    tester,
  ) async {
    await launch(tester, firstUse: true);
    await skipOnboarding(tester);
    await tapText(tester, 'Autoriser l’accès aux notifications');
    await tapText(tester, 'Plus tard');
    expect(source.listening, isTrue);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Détection activée'), findsOneWidget);
    await close(tester);
  });

  testWidgets('« Plus tard » : rien n’est activé', (tester) async {
    await launch(tester);
    await openDetection(tester);
    await tapText(tester, 'Plus tard');
    expect(source.requests, 0);
    expect(find.text('Désactivée'), findsOneWidget);
    await close(tester);
  });
}
