import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/app/dependencies.dart';
import 'package:pandigo/core/database/pandigo_database.dart';
import 'package:pandigo/core/error/file_diagnostics_log.dart';
import 'package:pandigo/core/time/time_providers.dart';
import 'package:pandigo/features/voice/domain/voice_session.dart';

/// Reconnaissance simulée : chaque écoute « entend » la phrase suivante de
/// [phrases], mot à mot, et se termine sur « stop ».
class FakeSpeech implements SpeechRecognizer {
  FakeSpeech(this.phrases);

  final List<String> phrases;
  bool isAvailable = true;
  SpeechStart startResult = SpeechStart.started;
  void Function()? _done;

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<SpeechStart> start({
    required void Function(String text) onText,
    required void Function(double level) onLevel,
    required void Function() onDone,
  }) async {
    if (startResult != SpeechStart.started) return startResult;
    _done = onDone;
    final phrase = phrases.isEmpty ? '' : phrases.removeAt(0);
    final words = phrase.split(' ');
    for (var i = 1; i <= words.length; i++) {
      onText(words.take(i).join(' '));
    }
    onLevel(0.6);
    return SpeechStart.started;
  }

  @override
  Future<void> stop() async => _done?.call();

  @override
  Future<void> cancel() async {}
}

/// Parcours C (§6) : créer une dépense à la voix, avec la précision, les
/// erreurs, la correction et l'abandon (étape 13, D-52 à D-55), sur une
/// vraie base en mémoire.
void main() {
  late PandigoDatabase db;
  late FakeSpeech speech;

  setUp(() {
    speech = FakeSpeech([]);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
  });

  final clock = Clock.fixed(DateTime(2026, 11, 14, 12, 40));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> launch(WidgetTester tester) async {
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
          ...pandigoOverrides(
            database: db,
            log: MemoryDiagnosticsLog(),
            speech: speech,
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

  Future<void> openVoice(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Ajouter une transaction'));
    await tapText(tester, 'Dicter');
    expect(
      find.text('Dites simplement ce que vous avez dépensé ou reçu.'),
      findsOneWidget,
    );
  }

  /// Micro, puis stop : la phrase est « entendue », analysée.
  Future<void> dictate(WidgetTester tester, String label) async {
    await tap(tester, find.bySemanticsLabel(label));
    await tap(tester, find.bySemanticsLabel('Arrêter l’enregistrement'));
    // « Enregistrement terminé » 0,45 s, lecture des catégories, analyse
    // 0,6 s.
    await settle(tester);
    await settle(tester);
  }

  testWidgets('C : dictée, vérification, confirmation', (tester) async {
    speech.phrases.add(
      'J’ai dépensé 3 500 francs pour le déjeuner avec mes collègues.',
    );
    await launch(tester);
    await openVoice(tester);
    await tap(tester, find.bySemanticsLabel('Commencer à parler'));
    expect(find.text('Touchez pour terminer'), findsOneWidget);
    expect(find.textContaining('Écoute · 0:0'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Arrêter l’enregistrement'));
    await settle(tester);
    await settle(tester);

    // Vérification.
    expect(find.text('Vérification'), findsOneWidget);
    expect(find.text('Déduit de « déjeuner »'), findsOneWidget);
    expect(
      find.text('Rien n’est enregistré avant votre confirmation.'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is EditableText &&
            w.controller.text == 'Déjeuner avec mes collègues',
      ),
      findsOneWidget,
    );
    // Correction de la date : hier.
    await tapText(tester, 'Hier');
    await tapText(tester, 'Confirmer la dépense');
    expect(find.text('Dépense enregistrée par la voix'), findsOneWidget);
    final rows = await tester.runAsync(() => db.select(db.transactions).get());
    expect(rows, hasLength(1));
    expect(rows!.single.amountMinor, 3500);
    expect(rows.single.source, 'voice');
    expect(rows.single.occurredOn, '2026-11-13');
    expect(rows.single.description, 'Déjeuner avec mes collègues');
    await close(tester);
  });

  testWidgets(
    'les exemples deux fois, puis « Dicter » écoute aussitôt (D-69)',
    (tester) async {
      await launch(tester);
      for (var i = 0; i < 2; i++) {
        await openVoice(tester);
        expect(find.text('Touchez pour parler'), findsOneWidget);
        await tap(tester, find.bySemanticsLabel('Annuler la saisie vocale'));
      }
      await tap(tester, find.bySemanticsLabel('Ajouter une transaction'));
      await tapText(tester, 'Dicter');
      expect(
        find.text('Dites simplement ce que vous avez dépensé ou reçu.'),
        findsNothing,
      );
      expect(find.text('Touchez pour terminer'), findsOneWidget);
      await close(tester);
    },
  );

  testWidgets('vérification : « Toutes » ouvre E11 et change la catégorie', (
    tester,
  ) async {
    speech.phrases.add('J’ai dépensé 3 500 francs pour le déjeuner.');
    await launch(tester);
    await openVoice(tester);
    await dictate(tester, 'Commencer à parler');
    expect(find.text('Vérification'), findsOneWidget);
    await tapText(tester, 'Toutes');
    expect(find.text('Choisir une catégorie'), findsOneWidget);
    await tap(tester, find.text('Éducation').last);
    expect(find.text('Choisir une catégorie'), findsNothing);
    await tapText(tester, 'Confirmer la dépense');
    final rows = await tester.runAsync(() => db.select(db.transactions).get());
    final categories = await tester.runAsync(
      () => db.select(db.categories).get(),
    );
    final education = categories!.singleWhere(
      (cat) => cat.presetKey == 'education',
    );
    expect(rows!.single.categoryId, education.id);
    await close(tester);
  });

  testWidgets('précision : répondre, puis « Modifier » vers E09', (
    tester,
  ) async {
    speech.phrases.addAll(['J’ai acheté des courses.', 'Huit mille francs.']);
    await launch(tester);
    await openVoice(tester);
    await dictate(tester, 'Commencer à parler');
    expect(find.text('Combien avez-vous dépensé ?'), findsOneWidget);
    await dictate(tester, 'Répondre à voix haute');
    expect(find.text('Vérification'), findsOneWidget);
    expect(find.textContaining('8\u202F000', findRichText: true), findsWidgets);

    // « Modifier » : E09 prérempli, en mode voix.
    await tapText(tester, 'Modifier');
    expect(find.text('Confirmer la dépense'), findsOneWidget);
    await tapText(tester, 'Confirmer la dépense');
    expect(find.text('Dépense enregistrée par la voix'), findsOneWidget);
    final rows = await tester.runAsync(() => db.select(db.transactions).get());
    expect(rows!.single.amountMinor, 8000);
    expect(rows.single.source, 'voice');
    await close(tester);
  });

  testWidgets('erreurs, « Saisir à la main », abandon', (tester) async {
    speech.phrases.addAll(['Combien j’ai dépensé ce mois-ci ?', '']);
    await launch(tester);
    await openVoice(tester);
    await dictate(tester, 'Commencer à parler');
    expect(find.text('Je n’ai pas reconnu de transaction'), findsOneWidget);
    // Réessayer : rien entendu.
    await tapText(tester, 'Réessayer');
    await tap(tester, find.bySemanticsLabel('Arrêter l’enregistrement'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Je n’ai rien entendu'), findsOneWidget);
    await tapText(tester, 'Saisir à la main');
    expect(find.text('Enregistrer la dépense'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Fermer').last);

    // Abandon depuis la vérification : rien n'est enregistré.
    speech.phrases.add('taxi 2 000 francs');
    await openVoice(tester);
    await dictate(tester, 'Commencer à parler');
    expect(find.text('Vérification'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Annuler, ne rien enregistrer'));
    expect(
      find.text('Saisie vocale annulée · rien n’a été enregistré'),
      findsOneWidget,
    );
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      isEmpty,
    );
    await close(tester);
  });

  testWidgets('micro refusé (D-53) et dictée indisponible (D-52)', (
    tester,
  ) async {
    speech.startResult = SpeechStart.permissionDenied;
    await launch(tester);
    await openVoice(tester);
    await tap(tester, find.bySemanticsLabel('Commencer à parler'));
    expect(find.text('Micro non autorisé'), findsWidgets);
    expect(find.text('Ouvrir les réglages'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Annuler la saisie vocale'));

    // Reconnaissance locale indisponible : « Dicter » est désactivée.
    speech.isAvailable = false;
    await close(tester);
  });
}
