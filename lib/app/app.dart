import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/pandigo_theme.dart';
import '../core/widgets/pdg_widgets.dart';
import '../features/budgets/presentation/budget_overview.dart';
import '../features/security/presentation/lock_controller.dart';
import '../features/security/presentation/lock_screen.dart';
import '../features/settings/domain/settings_providers.dart';
import '../features/settings/domain/settings_repository.dart';
import '../features/settings/presentation/erase_data_sheet.dart';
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

  /// Toast après un déverrouillage, sur l'application.
  void _unlocked(String? toast) {
    final overlay = _router.routerDelegate.navigatorKey.currentState?.overlay;
    if (toast != null && overlay != null) PdgToast.showOn(overlay, toast);
  }

  /// Code oublié sans sécurité sur le téléphone (D-46) : la confirmation de
  /// D-39, puis la présentation, sans code.
  Future<bool> _erase(BuildContext context) async {
    final erased = await showEraseDataSheet(context) ?? false;
    if (erased) {
      ref.read(lockControllerProvider.notifier).unlock();
      ref.invalidate(budgetsTabPeriodProvider);
      _router.go(AppRoutes.onboarding);
    }
    return erased;
  }

  @override
  Widget build(BuildContext context) {
    final preference = ref.watch(themePreferenceProvider).value;
    final locked = ref.watch(lockControllerProvider.select((s) => s.locked));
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
      // Le verrouillage est une surcouche au-dessus du routeur (ADR-0003) :
      // la pile et les saisies en cours restent intactes derrière.
      builder: (context, child) => DefaultTextStyle(
        style: context.pdgText.body,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              excluding: locked,
              child: child ?? const SizedBox.shrink(),
            ),
            if (locked)
              LockScreen(onUnlocked: _unlocked, onEraseRequested: _erase),
          ],
        ),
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
