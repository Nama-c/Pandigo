/// Extrait les icônes du canevas Claude Design (ADR-0016, option I).
///
/// - Catégories : `design/canvas/CatIcon.dc.html`, une branche `sc-if` par clé.
/// - Interface : SVG en ligne de `design/canvas/Prototype.dc.html` en grille de 24,
///   reconnus par leur dessin et nommés par [uiIconNames].
///
/// Fonction pure (sources HTML → fichiers à écrire) : `tool/extract_icons.dart`
/// les écrit, et un test vérifie que le dépôt est à jour.
library;

const catIconSource = 'design/canvas/CatIcon.dc.html';
const prototypeSource = 'design/canvas/Prototype.dc.html';
const categoryDir = 'assets/icons/category';
const uiDir = 'assets/icons/ui';
const iconsDartPath = 'lib/core/theme/pandigo_icons.dart';

/// Nom de chaque icône d'interface, indexé par son dessin normalisé.
/// Un nouveau dessin dans le prototype fait échouer l'extraction tant qu'il
/// n'est pas nommé ici.
const uiIconNames = <String, String>{
  '<rect x="9" y="3" width="6" height="11" rx="3"></rect><path d="M5 11a7 7 0 0 0 14 0M12 18v3"></path>':
      'mic',
  '<path d="M5 12l5 5L20 7"></path>': 'check',
  '<rect x="3" y="6" width="18" height="12" rx="2"></rect><path d="M7 10h.01M11 10h.01M15 10h.01M7 14h10"></path>':
      'keyboard',
  '<path d="M15 6l-6 6 6 6"></path>': 'chevron_left',
  '<path d="M9 5h11v14H9l-6-7z"></path><path d="M12.5 9.5l5 5M17.5 9.5l-5 5"></path>':
      'backspace',
  '<path d="M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2"></path><path d="M9 9v1M15 9v1M12 9v4h-1M9 16c1.5 1 4.5 1 6 0"></path>':
      'face_id',
  '<path d="M5 10a7.5 7.5 0 0 1 14 1.5"></path><path d="M7.5 13a4.5 4.5 0 0 1 9 0c0 2.5-.5 4.5-1.5 6.5"></path><path d="M12 12.5c0 3-.6 5.5-2 7.5"></path><path d="M4.5 14.5c.2 1.5.6 2.8 1.2 4"></path><path d="M19.4 15c-.2 1.4-.6 2.7-1.1 3.8"></path>':
      'fingerprint',
  '<circle cx="12" cy="12" r="3"></circle><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"></path>':
      'settings',
  '<ellipse cx="12" cy="6" rx="7" ry="3"></ellipse><path d="M5 6v6c0 1.7 3.1 3 7 3M19 6v4"></path><path d="M5 12v6c0 1.7 3.1 3 7 3"></path><path d="M16 15l5 5M21 15l-5 5"></path>':
      'database_error',
  '<path d="M6 16V11a6 6 0 0 1 12 0v5l2 2H4z"></path><path d="M10 21h4"></path>':
      'bell',
  '<path d="M7 7l10 10M17 9v8H9"></path>': 'arrow_down_right',
  '<path d="M17 17L7 7M7 15V7h8"></path>': 'arrow_up_left',
  '<path d="M9 6l6 6-6 6"></path>': 'chevron_right',
  '<path d="M12 4v11M7 10l5 5 5-5M5 20h14"></path>': 'download',
  '<circle cx="11" cy="11" r="7"></circle><path d="M20 20l-4-4"></path>':
      'search',
  '<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"></path>': 'list',
  '<path d="M4 20h4L19 9l-4-4L4 16z"></path>': 'pencil',
  '<path d="M12 5v14M5 12h14"></path>': 'plus',
  '<path d="M6 6l12 12M18 6L6 18"></path>': 'close',
  '<path d="M12 3l7 3v5c0 4.5-3 8-7 10-4-2-7-5.5-7-10V6z"></path>': 'shield',
  '<rect x="7" y="3" width="10" height="18" rx="2"></rect>': 'smartphone_blank',
  '<rect x="5" y="11" width="14" height="9" rx="2"></rect><path d="M8 11V8a4 4 0 0 1 8 0v3"></path>':
      'lock_compact',
  '<path d="M4 12a8 8 0 1 0 3-6.2M4 4v4h4"></path>': 'rotate_ccw',
  '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"></path>':
      'trash',
  '<path d="M12 16V4M7 9l5-5 5 5M5 20h14"></path>': 'upload',
  '<path d="M12 4l9 16H3z"></path><path d="M12 10v4M12 17v.5"></path>':
      'alert_triangle',
  '<rect x="5" y="5" width="14" height="14" rx="3" fill="currentColor"></rect>':
      'stop',
  '<circle cx="12" cy="12" r="9"></circle><path d="M12 7v6M12 16.5v.5"></path>':
      'alert_circle',
  '<rect x="5" y="11" width="14" height="10" rx="2.5"></rect><path d="M8 11V8a4 4 0 0 1 8 0v3"></path>':
      'lock',
  '<rect x="7" y="3" width="10" height="18" rx="2"></rect><path d="M11 18h2"></path>':
      'smartphone',
  '<circle cx="12" cy="12" r="9"></circle><path d="M12 11v5M12 7.5v.5"></path>':
      'info',
  '<rect x="3" y="4" width="18" height="5" rx="1"></rect><path d="M5 9v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V9M10 13h4"></path>':
      'archive',
  '<path d="M4 11l8-6 8 6v8a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z"></path>':
      'home',
  '<circle cx="12" cy="12" r="8"></circle><path d="M12 4a8 8 0 0 1 8 8h-8z"></path>':
      'pie_chart',
  '<path d="M5 20V12M12 20V5M19 20v-9"></path>': 'bar_chart',
  '<rect x="5" y="11" width="14" height="10" rx="2.5"></rect><path d="M8 11V8a4 4 0 0 1 7.5-2"></path>':
      'unlock',
};

/// Attributs de présentation repris de l'élément `<svg>` source.
const _keptRootAttributes = [
  'fill',
  'stroke',
  'stroke-width',
  'stroke-linecap',
  'stroke-linejoin',
];

/// Résultat : chemin relatif → contenu.
Map<String, String> extractIcons({
  required String catIconHtml,
  required String prototypeHtml,
}) {
  final files = <String, String>{};

  // Catégories.
  final catSvg = RegExp(
    r'<svg\b([^>]*)>(.*?)</svg>',
    dotAll: true,
  ).firstMatch(catIconHtml);
  if (catSvg == null) throw const FormatException('CatIcon : <svg> absent');
  final catRoot = _rootAttributes(catSvg.group(1)!);
  final categoryKeys = <String>[];
  for (final m in RegExp(
    r'<sc-if value="\{\{is\.(\w+)\}\}"[^>]*>(.*?)</sc-if>',
    dotAll: true,
  ).allMatches(catSvg.group(2)!)) {
    final key = m.group(1)!;
    categoryKeys.add(key);
    files['$categoryDir/$key.svg'] = _svg(catRoot, _normalize(m.group(2)!));
  }
  if (categoryKeys.length != 23) {
    throw FormatException(
      'CatIcon : 23 icônes attendues, ${categoryKeys.length} trouvées',
    );
  }

  // Interface.
  final seen = <String>{};
  final unknown = <String>[];
  for (final m in RegExp(
    r'<svg\b([^>]*)>(.*?)</svg>',
    dotAll: true,
  ).allMatches(prototypeHtml)) {
    final attrs = m.group(1)!;
    if (!attrs.contains('viewBox="0 0 24 24"')) continue;
    final body = _normalize(m.group(2)!);
    final name = uiIconNames[body];
    if (name == null) {
      unknown.add(body);
      continue;
    }
    if (seen.add(name)) {
      files['$uiDir/$name.svg'] = _svg(_rootAttributes(attrs), body);
    }
  }
  if (unknown.isNotEmpty) {
    throw FormatException(
      'Icônes du prototype sans nom dans uiIconNames :\n${unknown.toSet().join('\n')}',
    );
  }
  final missing = uiIconNames.values.toSet().difference(seen);
  if (missing.isNotEmpty) {
    throw FormatException('Icônes nommées absentes du prototype : $missing');
  }

  files[iconsDartPath] = _dart(
    categoryKeys,
    uiIconNames.values.toSet().toList(),
  );
  return files;
}

Map<String, String> _rootAttributes(String attrs) {
  final out = <String, String>{};
  for (final m in RegExp(r'([\w-]+)="([^"]*)"').allMatches(attrs)) {
    if (_keptRootAttributes.contains(m.group(1))) {
      out[m.group(1)!] = m.group(2)!;
    }
  }
  // Épaisseur de référence : 2. PdgIcon la remplace selon l'usage.
  if (out.containsKey('stroke')) out['stroke-width'] = '2';
  return out;
}

String _normalize(String body) =>
    body.replaceAll(RegExp(r'\s+'), ' ').replaceAll('> <', '><').trim();

String _svg(Map<String, String> root, String body) {
  final attrs = [
    'xmlns="http://www.w3.org/2000/svg"',
    'viewBox="0 0 24 24"',
    for (final MapEntry(:key, :value) in root.entries) '$key="$value"',
  ].join(' ');
  return '<svg $attrs>$body</svg>\n';
}

String _camel(String snake) {
  final parts = snake.split('_');
  return parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

String _dart(List<String> categories, List<String> ui) {
  final b = StringBuffer()
    ..writeln('// GÉNÉRÉ par tool/extract_icons.dart depuis design/canvas/.')
    ..writeln('// Ne pas modifier à la main.')
    ..writeln()
    ..writeln(
      '/// Icônes de catégorie (`CatIcon.dc.html`), dans l\'ordre du canevas.',
    )
    ..writeln('///')
    ..writeln(
      '/// La base stocke `name` ; [grid] est l\'icône d\'interface « grille ».',
    )
    ..writeln('enum PdgCategoryIcon {');
  for (final k in categories) {
    b.writeln('  $k,');
  }
  b
    ..writeln('  ;')
    ..writeln()
    ..writeln("  String get asset => '$categoryDir/\$name.svg';")
    ..writeln('}')
    ..writeln()
    ..writeln('/// Icônes d\'interface du prototype (`Prototype.dc.html`).')
    ..writeln('enum PdgUiIcon {');
  for (final n in ui) {
    b.writeln("  ${_camel(n)}('$n'),");
  }
  b
    ..writeln('  ;')
    ..writeln()
    ..writeln('  const PdgUiIcon(this.file);')
    ..writeln()
    ..writeln('  final String file;')
    ..writeln()
    ..writeln("  String get asset => '$uiDir/\$file.svg';")
    ..writeln('}');
  return b.toString();
}
