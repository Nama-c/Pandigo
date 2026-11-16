import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/pandigo_theme.dart';

/// Racine de l'application.
///
/// `MaterialApp` ne sert que de conteneur pour la navigation, le thème et la
/// localisation ; aucun widget Material visible n'est utilisé (ADR-0016).
class PandigoApp extends StatelessWidget {
  const PandigoApp({super.key, this.themeMode = ThemeMode.dark});

  /// Sombre par défaut. Le choix de l'utilisateur sera lu dans les réglages.
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: PandigoTheme.light(),
      darkTheme: PandigoTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      // Sans Scaffold Material, aucun style de texte par défaut n'est fourni :
      // on pose celui du thème Pandigo à la racine.
      builder: (context, child) => DefaultTextStyle(
        style: context.pdgText.body,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _PlaceholderHome(),
    );
  }
}

/// Écran provisoire, remplacé par le splash à l'étape 4.
class _PlaceholderHome extends StatelessWidget {
  const _PlaceholderHome();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.pdg.bg,
      child: Center(
        child: Text(
          AppLocalizations.of(context).appTitle,
          style: context.pdgText.titleLarge,
        ),
      ),
    );
  }
}
