import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/pandigo_icons.dart';
import '../theme/pandigo_theme.dart';

export '../theme/pandigo_icons.dart';

/// Icône du canevas (grille de 24, trait arrondi), colorée par le thème.
///
/// - [color] : couleur du trait ; par défaut `text` du thème.
/// - [strokeWidth] : épaisseur du trait dans la grille de 24 ; le prototype
///   emploie 2 le plus souvent, puis 2,2 et 2,4.
/// - [semanticLabel] : libellé lu par les lecteurs d'écran ; sans libellé,
///   l'icône est décorative et exclue de l'arbre d'accessibilité.
class PdgIcon extends StatelessWidget {
  const PdgIcon(
    PdgUiIcon this.icon, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  }) : category = null;

  const PdgIcon.category(
    PdgCategoryIcon this.category, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  }) : icon = null;

  final PdgUiIcon? icon;
  final PdgCategoryIcon? category;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  String get asset => icon?.asset ?? category!.asset;

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture(
      PdgIconLoader(
        asset,
        strokeWidth: strokeWidth,
        theme: SvgTheme(currentColor: color ?? context.pdg.text),
      ),
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: picture);
    return Semantics(label: label, image: true, child: picture);
  }
}

/// Charge une icône et remplace l'épaisseur de trait de l'élément racine.
///
/// Les épaisseurs posées sur un tracé (par exemple les points de « other »)
/// restent celles du canevas.
@visibleForTesting
class PdgIconLoader extends SvgAssetLoader {
  const PdgIconLoader(
    super.assetName, {
    required this.strokeWidth,
    super.assetBundle,
    super.theme,
  });

  final double strokeWidth;

  static final _rootStrokeWidth = RegExp(
    r'^(<svg\b[^>]*?)stroke-width="[^"]*"',
  );

  /// Remplace `stroke-width` sur la balise `<svg>` uniquement.
  static String applyStrokeWidth(String svg, double strokeWidth) =>
      svg.replaceFirstMapped(
        _rootStrokeWidth,
        (m) => '${m.group(1)}stroke-width="$strokeWidth"',
      );

  @override
  String provideSvg(ByteData? message) => applyStrokeWidth(
    utf8.decode(Uint8List.sublistView(message!), allowMalformed: true),
    strokeWidth,
  );

  @override
  SvgCacheKey cacheKey(BuildContext? context) => SvgCacheKey(
    theme: getTheme(context),
    colorMapper: colorMapper,
    keyData: (assetName, strokeWidth, assetBundle),
  );

  @override
  int get hashCode => Object.hash(super.hashCode, strokeWidth);

  @override
  bool operator ==(Object other) =>
      other is PdgIconLoader &&
      super == other &&
      other.strokeWidth == strokeWidth;
}
