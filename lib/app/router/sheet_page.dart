import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/pandigo_theme.dart';

/// Page d'une feuille plein écran (E03, E09, E10, E13, E17, E20, E21, E24) :
/// entrée du prototype (`.sheet`, fondu et montée de 48 dp en 340 ms),
/// identique sur iOS et Android (ADR-0003).
///
/// La feuille rend son résultat avec `context.pop(result)` ; l'écran d'origine
/// le reçoit par `await context.push<T>(…)` et affiche le toast.
final class PdgSheetPage<T> extends CustomTransitionPage<T> {
  const PdgSheetPage({
    required super.child,
    super.key,
    super.name,
    super.arguments,
  }) : super(
         fullscreenDialog: true,
         transitionDuration: PdgMotion.sheetEnter,
         reverseTransitionDuration: PdgMotion.sheetEnter,
         transitionsBuilder: _transition,
       );

  static Widget _transition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: PdgMotion.sheetEnterCurve,
      reverseCurve: PdgMotion.sheetEnterCurve.flipped,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(
          offset: Offset(0, PdgMotion.sheetEnterOffsetY * (1 - curved.value)),
          child: child,
        ),
      ),
      child: PdgStatusBarScrim(child: child),
    );
  }
}
