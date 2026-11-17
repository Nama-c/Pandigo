import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../theme/pandigo_theme.dart';
import 'pdg_icon.dart';
import 'pdg_pressable.dart';

/// Hauteur, écart au-dessus de la zone sûre et marges latérales d'une
/// [PdgTabBar].
typedef PdgTabBarGeometry = ({
  double height,
  double bottomOffset,
  double sideMargin,
});

/// Onglet d'une [PdgTabBar].
class PdgTab {
  const PdgTab({required this.icon, required this.label});

  final PdgUiIcon icon;
  final String label;
}

/// Barre d'onglets flottante du prototype : marges de 16, bas à 26 dp + zone
/// sûre, hauteur 66, rayon 22, `surface`, bordure `line2`, ombre de carte ;
/// cinq colonnes : deux onglets, le bouton d'ajout lime de 50 × 50 (rayon 16,
/// « + » `onSpark` de 2,5), deux onglets. Onglet actif en `accent` 600,
/// inactif `text4` 500 ; icône de 22, libellé de 10, écart de 4.
///
/// Sur iOS seulement (D-29, exception à l'identité unique demandée par le
/// Product Owner) : bas à 10 dp + zone sûre, hauteur 72, marges de 12.
///
/// À placer dans [PdgScaffold.overlay] avec `withTabBar: true`.
class PdgTabBar extends StatelessWidget {
  const PdgTabBar({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelected,
    required this.onAdd,
    required this.addLabel,
    required this.semanticLabel,
  }) : assert(tabs.length == 4, 'Quatre onglets, le bouton d’ajout au centre');

  final List<PdgTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  /// Libellé du bouton central (« Ajouter une transaction »).
  final String addLabel;

  /// Nom de la navigation (« Navigation principale »).
  final String semanticLabel;

  /// Géométrie du prototype (Android).
  static const PdgTabBarGeometry standard = (
    height: 66,
    bottomOffset: 26,
    sideMargin: 16,
  );

  /// Géométrie iOS : plus basse et plus grande (D-29).
  static const PdgTabBarGeometry ios = (
    height: 72,
    bottomOffset: 10,
    sideMargin: 12,
  );

  /// Géométrie de la plateforme de l'appareil.
  static PdgTabBarGeometry geometryOf(BuildContext context) =>
      defaultTargetPlatform == TargetPlatform.iOS ? ios : standard;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final g = geometryOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom + g.bottomOffset;
    Widget tab(int i) => Expanded(child: _tab(context, i, g.height));
    return Positioned(
      left: g.sideMargin,
      right: g.sideMargin,
      bottom: bottom,
      child: Semantics(
        label: semanticLabel,
        container: true,
        explicitChildNodes: true,
        child: Container(
          height: g.height,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(PdgRadius.tabBar),
            border: Border.all(color: c.line2),
            boxShadow: c.cardShadow,
          ),
          child: Row(
            children: [
              tab(0),
              tab(1),
              Expanded(
                child: Center(
                  child: PdgPressable(
                    onPressed: onAdd,
                    semanticLabel: addLabel,
                    child: Container(
                      width: PdgSize.fab,
                      height: PdgSize.fab,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.spark,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: PdgIcon(
                        PdgUiIcon.plus,
                        size: 24,
                        color: c.onSpark,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
              tab(2),
              tab(3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int i, double height) {
    final c = context.pdg;
    final t = context.pdgText;
    final active = i == currentIndex;
    final color = active ? c.accent : c.text4;
    return PdgPressable(
      onPressed: () => onSelected(i),
      selected: active,
      semanticLabel: tabs[i].label,
      child: SizedBox(
        height: height,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PdgIcon(tabs[i].icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              tabs[i].label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.tabLabel.copyWith(
                color: color,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
