import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';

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

      test('a la même transition de page sur iOS et Android', () {
        final builders = theme.pageTransitionsTheme.builders;
        final android = builders[TargetPlatform.android];
        final ios = builders[TargetPlatform.iOS];
        expect(android, isNotNull);
        expect(ios.runtimeType, android.runtimeType);
      });
    });
  }

  test('les deux thèmes ont la luminosité attendue', () {
    expect(themes['sombre']!.brightness, Brightness.dark);
    expect(themes['clair']!.brightness, Brightness.light);
  });
}
