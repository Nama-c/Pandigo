import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/pandigo_theme.dart';
import '../features/settings/domain/settings_providers.dart';
import '../features/settings/domain/settings_repository.dart';
import 'router/app_router.dart';

/// Racine de l'application.
///
/// `MaterialApp` ne sert que de conteneur pour la navigation, le thème et la
/// localisation ; aucun widget Material visible n'est utilisé (ADR-0016). Le
/// thème suit le réglage de l'utilisateur, en direct ; sombre tant qu'il n'a
/// rien choisi (D-19).
class PandigoApp extends ConsumerStatefulWidget {
  const PandigoApp({super.key, this.initialLocation = AppRoutes.splash});

  /// Première route affichée (les tests partent d'un onglet précis).
  final String initialLocation;

  @override
  ConsumerState<PandigoApp> createState() => _PandigoAppState();
}

class _PandigoAppState extends ConsumerState<PandigoApp> {
  late final GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preference = ref.watch(themePreferenceProvider).value;
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: PandigoTheme.light(),
      darkTheme: PandigoTheme.dark(),
      themeMode: themeModeFor(preference),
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
    );
  }
}

/// Mode de thème de Flutter pour une préférence ; sombre sans préférence
/// (D-19).
ThemeMode themeModeFor(ThemePreference? preference) => switch (preference) {
  null || ThemePreference.dark => ThemeMode.dark,
  ThemePreference.light => ThemeMode.light,
  ThemePreference.system => ThemeMode.system,
};
