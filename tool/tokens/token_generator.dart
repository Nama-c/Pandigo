/// Génère `lib/core/theme/pandigo_tokens.dart` à partir de `design/design-tokens.json`.
///
/// Fonction pure (JSON → source Dart non formatée) : l'outil en ligne de commande
/// `tool/generate_tokens.dart` l'écrit puis la formate, et un test vérifie que le
/// fichier du dépôt est à jour.
library;

const tokensPath = 'design/design-tokens.json';
const outputPath = 'lib/core/theme/pandigo_tokens.dart';

String generateTokens(Map<String, Object?> json) {
  final b = StringBuffer()
    ..writeln('// GÉNÉRÉ par tool/generate_tokens.dart depuis $tokensPath.')
    ..writeln('// Ne pas modifier à la main : corriger le JSON puis relancer')
    ..writeln('// `dart run tool/generate_tokens.dart`.')
    ..writeln()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln();

  final color = _map(json['color']);
  final dark = _map(color['dark']);
  final light = _map(color['light']);
  _sameKeys('color.dark', dark, 'color.light', light);
  final palette = _map(color['categoryPalette']);
  final paletteDark = _map(palette['dark']);
  final paletteLight = _map(palette['light']);
  _sameKeys('palette.dark', paletteDark, 'palette.light', paletteLight);
  final tint = _map(palette['tintOpacity']);
  final elevation = _map(json['elevation']);
  final shadowsDark = _map(elevation['dark']);
  final shadowsLight = _map(elevation['light']);
  _sameKeys('elevation.dark', shadowsDark, 'elevation.light', shadowsLight);
  final typography = _map(json['typography']);

  _numbers(b, 'PdgSpace', 'Espacements (dp).', _map(json['spacing']));
  _radius(b, _map(json['radius']));
  _sizes(b, _map(json['size']));
  _motion(b, _map(json['motion']));
  _numbers(
    b,
    'PdgState',
    'Opacités d’état (appui, désactivé).',
    _map(json['state']),
  );
  _budget(b, _map(json['budget']));
  _brand(b, _map(color['brand']));
  _fonts(b, typography);
  _paletteEnum(b, paletteDark, tint);
  _colors(b, dark, light, paletteDark, paletteLight, shadowsDark, shadowsLight);
  _textStyles(b, typography, dark);
  return b.toString();
}

// ---------------------------------------------------------------- sections

void _numbers(
  StringBuffer b,
  String name,
  String doc,
  Map<String, Object?> values,
) {
  b
    ..writeln('/// $doc')
    ..writeln('abstract final class $name {');
  for (final MapEntry(:key, :value) in _entries(values)) {
    b.writeln('  static const double $key = ${_num(value)};');
  }
  b
    ..writeln('}')
    ..writeln();
}

void _radius(StringBuffer b, Map<String, Object?> radius) {
  b
    ..writeln('/// Rayons (dp).')
    ..writeln('abstract final class PdgRadius {');
  for (final MapEntry(:key, :value) in _entries(radius)) {
    b.writeln('  static const double $key = ${_num(value)};');
  }
  b
    ..writeln()
    ..writeln(
      '  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));',
    )
    ..writeln(
      '  static const BorderRadius control = BorderRadius.all(Radius.circular(md));',
    )
    ..writeln(
      '  static const BorderRadius chip = BorderRadius.all(Radius.circular(sm));',
    )
    ..writeln(
      '  static const BorderRadius sheet = BorderRadius.vertical(top: Radius.circular(xl));',
    )
    ..writeln('}')
    ..writeln();
}

void _sizes(StringBuffer b, Map<String, Object?> sizes) {
  b
    ..writeln('/// Tailles de composants (dp).')
    ..writeln('abstract final class PdgSize {');
  for (final MapEntry(:key, :value) in _entries(sizes)) {
    if (value is List) {
      if (value.length != 2) {
        throw FormatException('size.$key : [largeur, hauteur] attendu');
      }
      b.writeln(
        '  static const Size $key = Size(${_num(value[0])}, ${_num(value[1])});',
      );
    } else {
      b.writeln('  static const double $key = ${_num(value)};');
    }
  }
  b
    ..writeln('}')
    ..writeln();
}

void _motion(StringBuffer b, Map<String, Object?> motion) {
  b
    ..writeln('/// Durées, courbes et décalages d’animation.')
    ..writeln('abstract final class PdgMotion {');
  for (final MapEntry(:key, :value) in _entries(motion)) {
    if (value is num) {
      b.writeln(
        '  static const Duration ${_stripMs(key)} = Duration(milliseconds: ${value.toInt()});',
      );
      continue;
    }
    for (final MapEntry(key: field, value: v) in _entries(_map(value))) {
      if (field == 'durationMs') {
        b.writeln(
          '  static const Duration $key = Duration(milliseconds: ${_int(v)});',
        );
      } else if (field.endsWith('Ms')) {
        final name = '$key${_cap(_stripMs(field))}';
        b.writeln(
          '  static const Duration $name = Duration(milliseconds: ${_int(v)});',
        );
      } else if (field == 'curve') {
        b.writeln('  static const Curve ${key}Curve = ${_curve(v as String)};');
      } else if (field == 'offsetY') {
        b.writeln('  static const double ${key}OffsetY = ${_num(v)};');
      } else {
        throw FormatException('motion.$key.$field : champ inconnu');
      }
    }
  }
  b
    ..writeln('}')
    ..writeln();
}

void _budget(StringBuffer b, Map<String, Object?> budget) {
  b
    ..writeln(
      '/// Seuils d’affichage des budgets (limites souples, jamais bloquantes).',
    )
    ..writeln('abstract final class PdgBudgetRules {')
    ..writeln(
      '  static const double warnThreshold = ${_num(budget['warnThreshold'])};',
    )
    ..writeln(
      '  static const double overThreshold = ${_num(budget['overThreshold'])};',
    )
    ..writeln('}')
    ..writeln();
}

void _brand(StringBuffer b, Map<String, Object?> brand) {
  b
    ..writeln('/// Couleurs de marque (identiques en clair et en sombre).')
    ..writeln('abstract final class PdgBrand {');
  for (final MapEntry(:key, :value) in _entries(brand)) {
    b.writeln('  static const Color $key = ${_color(value)};');
  }
  b
    ..writeln('}')
    ..writeln();
}

void _fonts(StringBuffer b, Map<String, Object?> typography) {
  final families = _map(typography['fontFamilies']);
  final weights = _map(typography['weights']);
  final scale = _map(typography['scale']);
  b
    ..writeln(
      '/// Familles de polices déclarées dans pubspec.yaml (assets/fonts/).',
    )
    ..writeln('abstract final class PdgFonts {')
    ..writeln(
      "  static const String display = '${_family(families['display'])}';",
    )
    ..writeln("  static const String text = '${_family(families['text'])}';")
    ..writeln()
    ..writeln('  /// Graisses embarquées pour chaque famille.')
    ..writeln(
      '  static const List<int> displayWeights = [${_ints(weights['display']).join(', ')}];',
    )
    ..writeln(
      '  static const List<int> textWeights = [${_ints(weights['text']).join(', ')}];',
    )
    ..writeln('}')
    ..writeln();
  for (final (name, family, doc) in [
    ('PdgTextSize', 'text', 'Inter'),
    ('PdgDisplaySize', 'display', 'Space Grotesk'),
  ]) {
    final sizes = _ints(scale[family]);
    b
      ..writeln(
        '/// Tailles de texte $doc utilisées par le prototype (DECISIONS_LOG D-09).',
      )
      ..writeln('enum $name {');
    for (final s in sizes) {
      b.writeln('  s$s($s),');
    }
    b
      ..writeln('  ;')
      ..writeln()
      ..writeln('  const $name(this.value);')
      ..writeln()
      ..writeln('  final double value;')
      ..writeln('}')
      ..writeln();
  }
}

void _paletteEnum(
  StringBuffer b,
  Map<String, Object?> palette,
  Map<String, Object?> tint,
) {
  b
    ..writeln('/// Clés de la palette des catégories ; la base stocke `name`.')
    ..writeln('enum PdgCategoryColor {');
  for (final key in palette.keys) {
    b.writeln('  $key,');
  }
  b
    ..writeln('}')
    ..writeln()
    ..writeln('/// Opacités des teintes de catégorie.')
    ..writeln('abstract final class PdgCategoryTint {');
  for (final MapEntry(:key, :value) in _entries(tint)) {
    b.writeln('  static const double $key = ${_num(value)};');
  }
  b
    ..writeln('}')
    ..writeln();
}

void _colors(
  StringBuffer b,
  Map<String, Object?> dark,
  Map<String, Object?> light,
  Map<String, Object?> paletteDark,
  Map<String, Object?> paletteLight,
  Map<String, Object?> shadowsDark,
  Map<String, Object?> shadowsLight,
) {
  final names = dark.keys.where((k) => k != 'note').toList();
  final shadows = shadowsDark.keys.where((k) => k != 'note').toList();
  String shadowField(String k) => '${k}Shadow';

  b
    ..writeln('/// Couleurs et ombres d’un thème, lues par `context.pdg`.')
    ..writeln('@immutable')
    ..writeln('class PdgColors extends ThemeExtension<PdgColors> {')
    ..writeln('  const PdgColors({');
  for (final n in names) {
    b.writeln('    required this.$n,');
  }
  b.writeln('    required this.palette,');
  for (final s in shadows) {
    b.writeln('    required this.${shadowField(s)},');
  }
  b.writeln('  });');
  b.writeln();
  for (final n in names) {
    b.writeln('  final Color $n;');
  }
  b
    ..writeln()
    ..writeln('  /// Les 11 couleurs proposées aux catégories.')
    ..writeln('  final Map<PdgCategoryColor, Color> palette;');
  for (final s in shadows) {
    b.writeln('  final List<BoxShadow> ${shadowField(s)};');
  }
  b
    ..writeln()
    ..writeln('  Color category(PdgCategoryColor key) => palette[key]!;')
    ..writeln()
    ..writeln('  Color categoryTint(')
    ..writeln('    PdgCategoryColor key, {')
    ..writeln('    double opacity = PdgCategoryTint.iconBackground,')
    ..writeln('  }) => category(key).withValues(alpha: opacity);')
    ..writeln();

  for (final (theme, values, pal, sh) in [
    ('dark', dark, paletteDark, shadowsDark),
    ('light', light, paletteLight, shadowsLight),
  ]) {
    b.writeln('  static const $theme = PdgColors(');
    for (final n in names) {
      b.writeln('    $n: ${_color(values[n])},');
    }
    b.writeln('    palette: {');
    for (final MapEntry(:key, :value) in _entries(pal)) {
      b.writeln('      PdgCategoryColor.$key: ${_color(value)},');
    }
    b.writeln('    },');
    for (final s in shadows) {
      b.writeln('    ${shadowField(s)}: ${_shadow(sh[s] as String)},');
    }
    b.writeln('  );');
    b.writeln();
  }

  b
    ..writeln('  @override')
    ..writeln('  PdgColors copyWith() => this;')
    ..writeln()
    ..writeln('  @override')
    ..writeln('  PdgColors lerp(ThemeExtension<PdgColors>? other, double t) {')
    ..writeln('    if (other is! PdgColors) return this;')
    ..writeln('    Color l(Color a, Color b) => Color.lerp(a, b, t)!;')
    ..writeln('    return PdgColors(');
  for (final n in names) {
    b.writeln('      $n: l($n, other.$n),');
  }
  b
    ..writeln('      palette: {')
    ..writeln('        for (final k in PdgCategoryColor.values)')
    ..writeln('          k: l(category(k), other.category(k)),')
    ..writeln('      },');
  for (final s in shadows) {
    final f = shadowField(s);
    b.writeln('      $f: BoxShadow.lerpList($f, other.$f, t)!,');
  }
  b
    ..writeln('    );')
    ..writeln('  }')
    ..writeln('}')
    ..writeln();
}

void _textStyles(
  StringBuffer b,
  Map<String, Object?> typography,
  Map<String, Object?> colors,
) {
  final styles = _map(typography['styles']);
  final weights = _map(typography['weights']);
  final scale = _map(typography['scale']);
  b
    ..writeln('/// Styles de texte, lus par `context.pdgText`.')
    ..writeln('///')
    ..writeln(
      '/// Les styles nommés couvrent les usages récurrents du prototype ;',
    )
    ..writeln('/// [text] et [display] donnent accès aux 22 tailles (D-09).')
    ..writeln('@immutable')
    ..writeln('class PdgTextStyles extends ThemeExtension<PdgTextStyles> {')
    ..writeln('  const PdgTextStyles(this.c);')
    ..writeln()
    ..writeln('  final PdgColors c;')
    ..writeln()
    ..writeln('  static const _tabular = [FontFeature.tabularFigures()];')
    ..writeln();

  for (final MapEntry(:key, :value) in _entries(styles)) {
    final s = _map(value);
    final family = s['family'] as String;
    final size = _int(s['size']);
    final weight = _int(s['weight']);
    final colorKey = s['color'] as String;
    if (!_ints(scale[family]).contains(size)) {
      throw FormatException(
        'styles.$key : taille $size absente de scale.$family',
      );
    }
    if (!_ints(weights[family]).contains(weight)) {
      throw FormatException(
        'styles.$key : graisse $weight non embarquée pour $family',
      );
    }
    if (!colors.containsKey(colorKey)) {
      throw FormatException('styles.$key : couleur « $colorKey » inconnue');
    }
    final height = s['height'];
    final em = (s['letterSpacingEm'] as num?) ?? 0;
    final doc = [
      '${family == 'display' ? 'Space Grotesk' : 'Inter'} $size/$weight',
      if (s['uppercase'] == true) 'à afficher en majuscules',
    ].join(', ');
    b
      ..writeln('  /// $doc.')
      ..writeln('  TextStyle get $key => TextStyle(')
      ..writeln(
        '    fontFamily: PdgFonts.${family == 'display' ? 'display' : 'text'},',
      )
      ..writeln('    fontSize: $size,')
      ..writeln('    fontWeight: FontWeight.w$weight,');
    if (height != null) {
      b
        ..writeln('    height: ${_num(height)},')
        // Interligne réparti comme en CSS (moitié au-dessus, moitié dessous).
        ..writeln('    leadingDistribution: TextLeadingDistribution.even,');
    }
    if (em != 0) b.writeln('    letterSpacing: ${_num(_round(em * size))},');
    b.writeln('    color: c.$colorKey,');
    if (s['tabular'] == true) b.writeln('    fontFeatures: _tabular,');
    b
      ..writeln('  );')
      ..writeln();
  }

  for (final (method, family, sizeType, fontConst) in [
    ('text', 'text', 'PdgTextSize', 'PdgFonts.text'),
    ('display', 'display', 'PdgDisplaySize', 'PdgFonts.display'),
  ]) {
    final ws = _ints(weights[family]);
    b
      ..writeln(
        '  /// Style ${family == 'display' ? 'Space Grotesk' : 'Inter'} de taille [size].',
      )
      ..writeln('  ///')
      ..writeln(
        '  /// [weight] : ${ws.join(', ')}. [height] null : interligne de la police.',
      )
      ..writeln(
        '  /// [letterSpacingEm] : espacement en em. [tabular] : chiffres à chasse fixe.',
      )
      ..writeln('  TextStyle $method(')
      ..writeln('    $sizeType size, {')
      ..writeln('    int weight = ${ws.first},')
      ..writeln('    double? height,')
      ..writeln('    double letterSpacingEm = 0,')
      ..writeln('    bool tabular = false,')
      ..writeln('    Color? color,')
      ..writeln('  }) {')
      ..writeln('    assert(')
      ..writeln('      const [${ws.join(', ')}].contains(weight),')
      ..writeln("      'Graisse \$weight non embarquée',")
      ..writeln('    );')
      ..writeln('    return TextStyle(')
      ..writeln('      fontFamily: $fontConst,')
      ..writeln('      fontSize: size.value,')
      ..writeln('      fontWeight: FontWeight.values[weight ~/ 100 - 1],')
      ..writeln('      height: height,')
      ..writeln('      leadingDistribution: TextLeadingDistribution.even,')
      ..writeln(
        '      letterSpacing: letterSpacingEm == 0 ? null : letterSpacingEm * size.value,',
      )
      ..writeln('      color: color ?? c.text,')
      ..writeln('      fontFeatures: tabular ? _tabular : null,')
      ..writeln('    );')
      ..writeln('  }')
      ..writeln();
  }

  b
    ..writeln('  @override')
    ..writeln(
      '  PdgTextStyles copyWith({PdgColors? c}) => PdgTextStyles(c ?? this.c);',
    )
    ..writeln()
    ..writeln('  @override')
    ..writeln(
      '  PdgTextStyles lerp(ThemeExtension<PdgTextStyles>? other, double t) =>',
    )
    ..writeln(
      '      other is PdgTextStyles ? PdgTextStyles(c.lerp(other.c, t)) : this;',
    )
    ..writeln('}');
}

// ---------------------------------------------------------------- helpers

Map<String, Object?> _map(Object? v) {
  if (v is Map<String, Object?>) return v;
  if (v is Map) return v.cast<String, Object?>();
  throw FormatException('Objet JSON attendu, reçu : $v');
}

Iterable<MapEntry<String, Object?>> _entries(Map<String, Object?> m) =>
    m.entries.where((e) => e.key != 'note');

void _sameKeys(
  String a,
  Map<String, Object?> x,
  String b,
  Map<String, Object?> y,
) {
  final kx = x.keys.toSet(), ky = y.keys.toSet();
  if (kx.length != ky.length || !kx.containsAll(ky)) {
    throw FormatException(
      '$a et $b doivent avoir les mêmes clés : ${kx.difference(ky)} / ${ky.difference(kx)}',
    );
  }
}

List<int> _ints(Object? v) => (v as List).map(_int).toList();

int _int(Object? v) {
  if (v is int) return v;
  if (v is num && v == v.roundToDouble()) return v.toInt();
  throw FormatException('Entier attendu : $v');
}

String _num(Object? v) {
  if (v is! num) throw FormatException('Nombre attendu : $v');
  if (v is int || v == v.roundToDouble()) return v.toInt().toString();
  return v.toString();
}

double _round(num v) => double.parse(v.toStringAsFixed(4));

String _family(Object? v) => (v as String).replaceAll(' ', '');

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

String _stripMs(String s) =>
    s.endsWith('Ms') ? s.substring(0, s.length - 2) : s;

/// `#RRGGBB` ou `#RRGGBBAA` (ordre CSS) → `Color(0xAARRGGBB)`.
String _color(Object? v) {
  final s = v as String;
  final m = RegExp(r'^#([0-9A-Fa-f]{6})([0-9A-Fa-f]{2})?$').firstMatch(s);
  if (m == null) throw FormatException('Couleur invalide : $s');
  final rgb = m.group(1)!.toUpperCase();
  final a = (m.group(2) ?? 'FF').toUpperCase();
  return 'Color(0x$a$rgb)';
}

/// Ombre CSS (`none` ou `x y blur rgba(r,g,b,a)`, séparées par des virgules
/// hors parenthèses) → liste de `BoxShadow`.
String _shadow(String css) {
  if (css.trim() == 'none') return '[]';
  final parts = css.split(RegExp(r',(?![^(]*\))'));
  final out = <String>[];
  for (final p in parts) {
    final m = RegExp(
      r'^\s*(-?[\d.]+)(?:px)?\s+(-?[\d.]+)(?:px)?\s+([\d.]+)(?:px)?\s+rgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*([\d.]+)\s*\)\s*$',
    ).firstMatch(p);
    if (m == null) throw FormatException('Ombre non reconnue : $p');
    final alpha = (double.parse(m.group(7)!) * 255).round();
    String hex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
    final color =
        'Color(0x${hex(alpha)}${hex(int.parse(m.group(4)!))}${hex(int.parse(m.group(5)!))}${hex(int.parse(m.group(6)!))})';
    out.add(
      'BoxShadow(color: $color, offset: Offset(${_num(num.parse(m.group(1)!))}, ${_num(num.parse(m.group(2)!))}), blurRadius: ${_num(num.parse(m.group(3)!))})',
    );
  }
  return '[${out.join(', ')}]';
}

String _curve(String v) {
  final named = {
    'linear': 'Curves.linear',
    'ease': 'Curves.ease',
    'easeIn': 'Curves.easeIn',
    'easeOut': 'Curves.easeOut',
    'easeInOut': 'Curves.easeInOut',
  };
  if (named.containsKey(v)) return named[v]!;
  final m = RegExp(r'^cubic\(([^)]*)\)$').firstMatch(v);
  if (m != null) {
    final n = m.group(1)!.split(',').map((e) => _num(num.parse(e.trim())));
    return 'Cubic(${n.join(', ')})';
  }
  throw FormatException('Courbe inconnue : $v');
}
