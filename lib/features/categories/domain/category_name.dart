/// Longueur maximale d'un nom de catégorie **[V]**.
const categoryNameMaxLength = 24;

/// Nom tel qu'il est enregistré : espaces de début et de fin retirés, suites
/// d'espaces réduites à une seule (proposition : la spécification ne normalise
/// que pour comparer).
String cleanCategoryName(String input) =>
    input.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Forme normalisée pour l'anti-doublon et la recherche : minuscules, sans
/// accents, espaces réduits (§5 et §3 de la spécification).
String normalizeName(String input) {
  final buffer = StringBuffer();
  for (final rune in cleanCategoryName(input).toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_unaccented[char] ?? char);
  }
  return buffer.toString();
}

/// Nombre de caractères perçus, tel que le compteur « n/24 » l'affiche.
int nameLength(String name) => name.runes.length;

const _unaccented = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'œ': 'oe',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
};
