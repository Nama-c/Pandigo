import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';

void main() {
  final themes = {'sombre': PandigoTheme.dark(), 'clair': PandigoTheme.light()};

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    group('thème $name', () {
      test('expose PdgColors et PdgTextStyles', () {
        expect(theme.extension<PdgColors>(), isNotNull);
        expect(theme.extension<PdgTextStyles>(), isNotNull);
      });

      test('utilise Inter pour le texte et Space Grotesk pour les titres', () {
        final text = theme.extension<PdgTextStyles>()!;
        expect(PdgFonts.text, 'Inter');
        expect(PdgFonts.display, 'SpaceGrotesk');
        expect(text.body.fontFamily, PdgFonts.text);
        expect(text.titleLarge.fontFamily, PdgFonts.display);
        expect(text.amountHero.fontFamily, PdgFonts.display);
      });

      test('neutralise les effets Material visibles', () {
        expect(theme.splashFactory, NoSplash.splashFactory);
        expect(theme.highlightColor, Colors.transparent);
      });

      test('a la transition du prototype sur toutes les plateformes', () {
        final builders = theme.pageTransitionsTheme.builders;
        for (final platform in TargetPlatform.values) {
          expect(builders[platform], isA<PdgPageTransitionsBuilder>());
        }
      });
    });
  }

  test('les deux thèmes ont la luminosité attendue', () {
    expect(themes['sombre']!.brightness, Brightness.dark);
    expect(themes['clair']!.brightness, Brightness.light);
  });

  testWidgets('la transition fait un fondu avec une montée de 6 dp', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        theme: PandigoTheme.dark(),
        home: const SizedBox(),
      ),
    );
    unawaited(
      key.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('écran')),
      ),
    );
    // Première image : la route est construite hors écran ; la seconde
    // l'affiche au début de l'animation.
    await tester.pump();
    await tester.pump();
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('écran'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, 0);
    final start = tester.getTopLeft(find.text('écran')).dy;
    await tester.pump(PdgMotion.screenEnter);
    await tester.pumpAndSettle();
    expect(
      start - tester.getTopLeft(find.text('écran')).dy,
      closeTo(PdgMotion.screenEnterOffsetY, 0.01),
    );
  });
}
