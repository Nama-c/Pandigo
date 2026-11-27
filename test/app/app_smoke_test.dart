import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/features/settings/domain/settings_repository.dart';

import 'app_test_harness.dart';

void main() {
  testWidgets('l\'application démarre en français, sur l\'accueil', (
    tester,
  ) async {
    await pumpPandigoApp(tester);

    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Bonjour'), findsOneWidget);
    final context = tester.element(find.text('Tableau de bord'));
    expect(Localizations.localeOf(context), const Locale('fr'));
  });

  testWidgets('un style de texte Pandigo est posé à la racine', (tester) async {
    await pumpPandigoApp(tester);

    // Sans lui, Flutter souligne les textes en jaune (style de secours).
    final context = tester.element(find.text('Tableau de bord'));
    final style = DefaultTextStyle.of(context).style;
    expect(style.fontFamily, PdgFonts.text);
    expect(style.decoration, isNot(TextDecoration.underline));
  });

  group('thème (D-19)', () {
    Brightness brightness(WidgetTester tester) =>
        Theme.of(tester.element(find.text('Tableau de bord'))).brightness;

    test('correspondance des préférences', () {
      expect(themeModeFor(null), ThemeMode.dark);
      expect(themeModeFor(ThemePreference.dark), ThemeMode.dark);
      expect(themeModeFor(ThemePreference.light), ThemeMode.light);
      expect(themeModeFor(ThemePreference.system), ThemeMode.system);
    });

    testWidgets('sombre tant que rien n\'est choisi', (tester) async {
      await pumpPandigoApp(tester);
      expect(brightness(tester), Brightness.dark);
      final context = tester.element(find.text('Tableau de bord'));
      expect(context.pdg.bg, PdgColors.dark.bg);
    });

    testWidgets('appliqué en direct quand le réglage change', (tester) async {
      final settings = await pumpPandigoApp(tester);
      await settings.setThemePreference(ThemePreference.light);
      await tester.pumpAndSettle();
      expect(brightness(tester), Brightness.light);
      await settings.setThemePreference(ThemePreference.dark);
      await tester.pumpAndSettle();
      expect(brightness(tester), Brightness.dark);
    });

    testWidgets('« Système » suit le téléphone', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpPandigoApp(
        tester,
        settings: FakeSettingsRepository(theme: ThemePreference.system),
      );
      expect(brightness(tester), Brightness.light);
    });
  });
}
