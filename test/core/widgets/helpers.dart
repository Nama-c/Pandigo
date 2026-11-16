import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/l10n/generated/app_localizations.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';

/// Les deux thèmes, pour répéter chaque test.
final pdgThemes = <String, ThemeData>{
  'sombre': PandigoTheme.dark(),
  'clair': PandigoTheme.light(),
};

/// Monte [child] dans l'application de test (thème, français, style de texte).
Future<void> pumpPdg(
  WidgetTester tester,
  Widget child, {
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? PandigoTheme.dark(),
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => DefaultTextStyle(
          style: context.pdgText.body,
          child: ColoredBox(
            color: context.pdg.bg,
            child: Center(
              child: Padding(padding: const EdgeInsets.all(20), child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Couleurs du thème actif au point [finder].
PdgColors colorsAt(WidgetTester tester, Finder finder) =>
    tester.element(finder).pdg;

/// Opacité effective du premier [Opacity] ancêtre de [finder].
double opacityOf(WidgetTester tester, Finder finder) => tester
    .widget<Opacity>(
      find.ancestor(of: finder, matching: find.byType(Opacity)).first,
    )
    .opacity;
