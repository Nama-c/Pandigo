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
import 'package:pandigo/features/security/data/pin_hasher.dart';
import 'package:pandigo/features/security/data/secret_store.dart';
import 'package:pandigo/features/security/data/stored_security_repository.dart';
import 'package:pandigo/features/security/domain/security.dart';
import 'package:pandigo/features/security/domain/security_repository.dart';

/// Authentification de l'appareil simulée.
class FakeDeviceAuth implements DeviceAuth {
  BiometricKind? biometric = BiometricKind.face;
  bool biometricSucceeds = true;
  DeviceAuthResult deviceResult = DeviceAuthResult.success;
  int biometricCalls = 0;

  @override
  Future<DeviceSecurity> capabilities() async =>
      (biometric: biometric, deviceSecure: biometric != null);

  @override
  Future<bool> authenticateBiometric(String reason) async {
    biometricCalls++;
    return biometricSucceeds;
  }

  @override
  Future<DeviceAuthResult> authenticateDevice(String reason) async =>
      deviceResult;
}

/// Parcours I (activer le code) et J (déverrouiller par la biométrie) de la
/// spécification (§6), avec le blocage (D-43), le délai (D-44), la
/// biométrie à l'ouverture (D-45) et le code oublié (D-46), sur une vraie
/// base en mémoire.
void main() {
  late PandigoDatabase db;
  late FakeDeviceAuth device;
  late DateTime now;

  setUp(() {
    device = FakeDeviceAuth();
    now = DateTime(2026, 11, 14, 12, 40);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = PandigoDatabase(
      NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 14).millisecondsSinceEpoch,
    );
  });

  StoredSecurityRepository security() => StoredSecurityRepository(
    const SystemSecretStore(),
    db,
    clock: Clock(() => now),
    hasher: const PinHasher(iterations: 1000),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Ouvre l'application déjà configurée ; `true` si elle arrive sur
  /// l'accueil sans verrou.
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
            deviceAuth: device,
            hasher: const PinHasher(iterations: 1000),
          ),
          clockProvider.overrideWithValue(Clock(() => now)),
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

  Future<void> typePin(WidgetTester tester, String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(find.bySemanticsLabel(d).last);
      await tester.pump();
    }
    await settle(tester);
  }

  Future<void> openSecurity(WidgetTester tester) async {
    await tap(tester, find.bySemanticsLabel('Paramètres'));
    expect(find.text('Aucun code d’accès'), findsOneWidget);
    await tapText(tester, 'Confidentialité et sécurité');
    expect(find.text('Protégez l’accès à Pandigo'), findsOneWidget);
  }

  testWidgets('I : activer un code, Face ID plus tard, délai, verrou', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('Tableau de bord'), findsOneWidget);
    await openSecurity(tester);
    expect(
      find.text(
        'Le code empêche d’ouvrir Pandigo sans vous. Il ne chiffre pas les '
        'données enregistrées : gardez aussi le verrouillage de votre '
        'téléphone activé.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nécessite un code d’accès'), findsOneWidget);

    // E20 : choisir, confirmation différente, recommencer.
    await tapText(tester, 'Activer un code d’accès');
    expect(find.text('Choisissez un code'), findsOneWidget);
    expect(
      find.text('4 chiffres, demandés à l’ouverture de Pandigo.'),
      findsOneWidget,
    );
    await tapText(tester, 'Utiliser un code à 6 chiffres');
    expect(
      find.text('6 chiffres, demandés à l’ouverture de Pandigo.'),
      findsOneWidget,
    );
    await tapText(tester, 'Utiliser un code à 4 chiffres');
    await typePin(tester, '2580');
    expect(find.text('Confirmez votre code'), findsOneWidget);
    await typePin(tester, '2581');
    expect(
      find.text('Les codes ne correspondent pas. Recommencez.'),
      findsOneWidget,
    );
    expect(find.text('Choisissez un code'), findsOneWidget);
    await typePin(tester, '2580');
    await typePin(tester, '2580');

    // E21 juste après : « Plus tard ».
    expect(find.text('Activer Face ID ?'), findsOneWidget);
    expect(find.text('Code d’accès activé'), findsOneWidget);
    await tapText(tester, 'Plus tard');
    expect(find.text('Code d’accès activé'), findsOneWidget); // toast
    expect(find.text('Activé · 4 chiffres'), findsOneWidget);
    expect(find.text('Déverrouiller sans saisir le code'), findsOneWidget);
    expect(find.text('Après 1 minute'), findsOneWidget);

    // E22 : 5 minutes.
    await tapText(tester, 'Verrouillage automatique');
    expect(
      find.text(
        'Le code est demandé quand vous revenez dans Pandigo après ce délai.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Après 5 minutes');
    expect(
      find.text('Verrouillage automatique : après 5 minutes'),
      findsOneWidget,
    );

    // Face ID depuis l'interrupteur.
    await tester.pump(const Duration(seconds: 3));
    await tapText(tester, 'Face ID');
    expect(find.text('Activer Face ID ?'), findsOneWidget);
    expect(find.text('Code d’accès activé'), findsNothing);
    await tapText(tester, 'Activer Face ID');
    await settle(tester);
    expect(find.text('Face ID activé'), findsOneWidget);

    // « Verrouiller maintenant » : E04 en mode Face ID, lancé seul (D-45),
    // ici refusé ; « Utiliser le code ».
    device.biometricSucceeds = false;
    await tester.pump(const Duration(seconds: 3));
    await tapText(tester, 'Verrouiller maintenant');
    expect(find.text('Pandigo est verrouillé'), findsOneWidget);
    expect(find.text('Déverrouillez pour continuer'), findsOneWidget);
    expect(device.biometricCalls, 2);
    await tapText(tester, 'Utiliser le code');

    // 5 codes faux : blocage de 30 s (D-43).
    for (var i = 4; i >= 1; i--) {
      await typePin(tester, '0000');
      expect(
        find.text(
          'Code incorrect · $i essai${i > 1 ? 's' : ''} '
          'restant${i > 1 ? 's' : ''}',
        ),
        findsOneWidget,
      );
    }
    await typePin(tester, '0000');
    expect(
      find.text('Trop d’essais. Réessayez dans 30 secondes.'),
      findsOneWidget,
    );
    await typePin(tester, '2580');
    expect(find.text('Pandigo est verrouillé'), findsOneWidget);
    now = now.add(const Duration(seconds: 31));
    await tester.pump(const Duration(seconds: 1));
    await typePin(tester, '2580');
    expect(find.text('Pandigo est verrouillé'), findsNothing);
    // Retour sur E19, à l'endroit quitté (ADR-0003 : la pile est gardée).
    expect(find.text('Verrouiller maintenant'), findsOneWidget);
    await close(tester);
  });

  testWidgets('modifier puis désactiver le code (E20, E23)', (tester) async {
    await tester.runAsync(() => security().setPin('2580'));
    await launch(tester);
    // Démarrage à froid : verrouillé ; sans biométrie, le pavé.
    expect(find.text('Pandigo est verrouillé'), findsOneWidget);
    expect(find.text('Code oublié ?'), findsOneWidget);
    await typePin(tester, '2580');
    expect(find.text('Tableau de bord'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Paramètres'));
    expect(find.text('Code activé'), findsOneWidget);
    await tapText(tester, 'Confidentialité et sécurité');
    await tapText(tester, 'Modifier le code');
    expect(find.text('Saisissez votre code actuel'), findsOneWidget);
    await typePin(tester, '1111');
    expect(find.text('Code incorrect · 4 essais restants'), findsOneWidget);
    await typePin(tester, '2580');
    expect(find.text('Choisissez un nouveau code'), findsOneWidget);
    await tapText(tester, 'Utiliser un code à 6 chiffres');
    await typePin(tester, '147258');
    await typePin(tester, '147258');
    expect(find.text('Code d’accès modifié'), findsOneWidget);
    expect(find.text('Activé · 6 chiffres'), findsOneWidget);

    // E23 puis code actuel.
    await tester.pump(const Duration(seconds: 3));
    await tapText(tester, 'Code d’accès');
    expect(find.text('Désactiver le code d’accès ?'), findsOneWidget);
    await tapText(tester, 'Garder le code');
    expect(find.text('Activé · 6 chiffres'), findsOneWidget);
    await tapText(tester, 'Code d’accès');
    await tapText(tester, 'Continuer');
    expect(find.text('Pour confirmer la désactivation.'), findsOneWidget);
    await typePin(tester, '147258');
    expect(find.text('Code d’accès désactivé'), findsOneWidget);
    expect(find.text('Protégez l’accès à Pandigo'), findsOneWidget);
    await close(tester);
  });

  testWidgets('J : déverrouiller par Face ID à l\'ouverture (D-45)', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final repo = security();
      await repo.setPin('2580');
      await repo.setBiometricEnabled(enabled: true);
    });
    await launch(tester);
    await settle(tester);
    expect(device.biometricCalls, 1);
    expect(find.text('Pandigo est verrouillé'), findsNothing);
    expect(find.text('Tableau de bord'), findsOneWidget);
    await close(tester);
  });

  testWidgets('code oublié : appareil, nouveau code (D-46)', (tester) async {
    await tester.runAsync(() => security().setPin('2580'));
    await launch(tester);
    await tapText(tester, 'Code oublié ?');
    expect(find.text('Choisissez un nouveau code'), findsOneWidget);
    await typePin(tester, '9630');
    await typePin(tester, '9630');
    expect(find.text('Pandigo est verrouillé'), findsNothing);
    expect(find.text('Code d’accès modifié'), findsOneWidget);
    final check = await tester.runAsync(() => security().verify('9630'));
    expect(check, isA<PinAccepted>());
    await close(tester);
  });

  testWidgets('code oublié sans sécurité : effacer les données (D-46)', (
    tester,
  ) async {
    device
      ..biometric = null
      ..deviceResult = DeviceAuthResult.unavailable;
    await tester.runAsync(() => security().setPin('2580'));
    await launch(tester);
    await tapText(tester, 'Code oublié ?');
    expect(find.text('Aucun verrouillage sur ce téléphone'), findsOneWidget);
    await tapText(tester, 'Fermer');
    expect(find.text('Pandigo est verrouillé'), findsOneWidget);
    await tapText(tester, 'Code oublié ?');
    await tapText(tester, 'Effacer toutes les données');
    expect(find.text('Effacer toutes les données ?'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'EFFACER');
    await tester.pump();
    await tapText(tester, 'Tout effacer');
    await settle(tester);
    expect(find.text('Pandigo est verrouillé'), findsNothing);
    final state = await tester.runAsync(() => security().read());
    expect(state!.pinEnabled, isFalse);
    await close(tester);
  });
}
