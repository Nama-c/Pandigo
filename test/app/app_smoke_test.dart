import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/app/app.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/theme/pandigo_tokens.dart';

void main() {
  testWidgets('l\'application démarre en français, en thème sombre', (
    tester,
  ) async {
    await tester.pumpWidget(const PandigoApp());
    await tester.pumpAndSettle();

    expect(find.text('Pandigo'), findsOneWidget);

    final context = tester.element(find.text('Pandigo'));
    expect(Localizations.localeOf(context), const Locale('fr'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(context.pdg.bg, PdgColors.dark.bg);
  });

  testWidgets('un style de texte Pandigo est posé à la racine', (tester) async {
    await tester.pumpWidget(const PandigoApp());
    await tester.pumpAndSettle();

    // Sans lui, Flutter souligne les textes en jaune (style de secours).
    final context = tester.element(find.text('Pandigo'));
    final style = DefaultTextStyle.of(context).style;
    expect(style.fontFamily, PdgFonts.text);
    expect(style.decoration, isNot(TextDecoration.underline));
  });

  testWidgets('le thème clair s\'applique', (tester) async {
    await tester.pumpWidget(const PandigoApp(themeMode: ThemeMode.light));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Pandigo'));
    expect(Theme.of(context).brightness, Brightness.light);
    expect(context.pdg.bg, PdgColors.light.bg);
  });
}
