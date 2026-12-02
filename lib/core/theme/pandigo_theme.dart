// Pandigo — thème unifié iOS / Android.
//
// Principe : ni l'apparence Material ni Cupertino par défaut (ADR-0016).
// MaterialApp sert uniquement de conteneur (navigation, localisation) ;
// chaque composant Pdg* lit ses couleurs via `context.pdg` et ses styles via
// `context.pdgText`. Les valeurs viennent de `pandigo_tokens.dart`, généré
// depuis design/design-tokens.json.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'pandigo_tokens.dart';

export 'pandigo_tokens.dart';

abstract final class PandigoTheme {
  static ThemeData dark() => _build(Brightness.dark, PdgColors.dark);
  static ThemeData light() => _build(Brightness.light, PdgColors.light);

  static ThemeData _build(Brightness b, PdgColors c) {
    return ThemeData(
      brightness: b,
      useMaterial3: true,
      fontFamily: PdgFonts.text,
      scaffoldBackgroundColor: c.bg,
      // Neutralise les effets Material visibles (ondulation, surbrillance) :
      // le retour au toucher se fait par l'opacité dans les composants Pdg.
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      colorScheme: ColorScheme(
        brightness: b,
        primary: c.primary,
        onPrimary: c.onPrimary,
        secondary: c.spark,
        onSecondary: c.onSpark,
        error: c.statusOver,
        onError: c.onPrimary,
        surface: c.surface,
        onSurface: c.text,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.spark,
        selectionColor: c.primary.withValues(alpha: 0.3),
        selectionHandleColor: c.primary,
      ),
      // Même transition sur toutes les plateformes, celle du prototype.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const PdgPageTransitionsBuilder(),
        },
      ),
      extensions: [c, PdgTextStyles(c)],
    );
  }
}

/// Transition d'entrée d'écran du prototype : fondu et montée de
/// [PdgMotion.screenEnterOffsetY] dp, en [PdgMotion.screenEnter].
class PdgPageTransitionsBuilder extends PageTransitionsBuilder {
  const PdgPageTransitionsBuilder();

  @override
  Duration get transitionDuration => PdgMotion.screenEnter;

  @override
  Duration get reverseTransitionDuration => PdgMotion.screenEnter;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: PdgMotion.screenEnterCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, PdgMotion.screenEnterOffsetY * (1 - curved.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Fond opaque derrière la barre d'état : l'application est dessinée bord à
/// bord, et sans lui le contenu qui défile passe sous l'heure et les icônes
/// du système. Posé sur chaque écran par le routeur et par les feuilles
/// plein écran.
class PdgStatusBarScrim extends StatelessWidget {
  const PdgStatusBarScrim({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    if (top <= 0) return child;
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top,
          child: ColoredBox(color: context.pdg.bg),
        ),
      ],
    );
  }
}

extension PdgThemeContext on BuildContext {
  PdgColors get pdg => Theme.of(this).extension<PdgColors>()!;
  PdgTextStyles get pdgText => Theme.of(this).extension<PdgTextStyles>()!;

  /// Marge latérale des écrans : [PdgSpace.screenGutter] (20, prototype),
  /// [iosScreenGutter] sur iPhone, plus près de la barre d'onglets iOS
  /// (D-40, après D-29).
  double get pdgGutter => defaultTargetPlatform == TargetPlatform.iOS
      ? iosScreenGutter
      : PdgSpace.screenGutter;
}

/// Marge latérale des écrans sur iOS (D-40).
const double iosScreenGutter = 16;
