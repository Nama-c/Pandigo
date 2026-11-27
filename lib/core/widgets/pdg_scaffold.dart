import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';

/// Page standard du prototype (`.scr`) : fond `bg`, marges horizontales de 20
/// (16 sur iOS, D-40 : [PdgThemeContext.pdgGutter]),
/// haut = zone sûre + 10 (la zone sûre reste hors du défilement) ; en bas,
/// 120 dp réservés quand la barre d'onglets flottante est visible, 36 sinon.
/// Contenu en colonne, écart [gap].
class PdgScaffold extends StatelessWidget {
  const PdgScaffold({
    super.key,
    required this.children,
    this.withTabBar = false,
    this.scrollable = true,
    this.gap = PdgSpace.md,
    this.horizontalPadding,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.overlay,
  });

  final List<Widget> children;
  final bool withTabBar;
  final bool scrollable;
  final double gap;

  /// Marge latérale imposée ; par défaut celle de la plateforme.
  final double? horizontalPadding;
  final CrossAxisAlignment crossAxisAlignment;

  /// Élément superposé au contenu (barre d'onglets, bouton fixe).
  final Widget? overlay;

  static const double _topExtra = 10;
  static const double bottomWithTabBar = 120;
  static const double bottomPlain = 36;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    // La zone sûre du haut reste hors du défilement : le contenu ne passe
    // jamais sous la barre d'état.
    final side = horizontalPadding ?? context.pdgGutter;
    final padding = EdgeInsets.fromLTRB(
      side,
      _topExtra,
      side,
      insets.bottom + (withTabBar ? bottomWithTabBar : bottomPlain),
    );
    final column = Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) SizedBox(height: gap),
          child,
        ],
      ],
    );
    final body = Padding(
      padding: EdgeInsets.only(top: insets.top),
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: scrollable
            ? SingleChildScrollView(padding: padding, child: column)
            : Padding(padding: padding, child: column),
      ),
    );
    return ColoredBox(
      color: context.pdg.bg,
      child: overlay == null ? body : Stack(children: [body, overlay!]),
    );
  }
}
