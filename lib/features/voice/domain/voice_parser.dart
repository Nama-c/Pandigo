import 'package:meta/meta.dart';

import '../../../core/money/money.dart';
import '../../../core/time/civil_date.dart';
import '../../categories/domain/category.dart';

/// Nature d'un passage compris dans la phrase, surligné à l'analyse (E10).
enum VoiceSpanKind { amount, category, date, type }

/// Passage compris : [start] inclus, [end] exclu, dans le texte d'origine.
typedef VoiceSpan = ({int start, int end, VoiceSpanKind kind});

/// Suite de la saisie après l'analyse (spécification §4.4).
enum VoiceOutcome {
  /// Montant trouvé : écran de vérification.
  review,

  /// Catégorie trouvée sans montant : « Combien avez-vous dépensé ? ».
  clarify,

  /// Ni montant ni catégorie : « Je n'ai pas reconnu de transaction ».
  notTransaction,
}

/// Ce que le parseur a compris d'une phrase. Il ne devine jamais de
/// montant (§4.5) et ne connaît rien du micro (ADR-0011).
@immutable
final class VoiceParse {
  const VoiceParse({
    required this.text,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.keyword,
    required this.description,
    required this.date,
    required this.severalAmounts,
    required this.spans,
  });

  /// Phrase analysée.
  final String text;
  final FlowType type;

  /// Montant dans la devise principale, ou `null` s'il n'a pas été dit.
  final Money? amount;

  /// Catégorie reconnue (personnalisée citée ou mot-clé), ou `null`.
  final String? categoryId;

  /// Mot qui a fait choisir la catégorie (« Déduit de « déjeuner » »).
  final String? keyword;

  /// Description proposée, initiale en majuscule ; vide si rien de mieux
  /// que le nom de la catégorie.
  final String description;
  final CivilDate date;

  /// Plusieurs montants dits : seul le premier est repris (D-55).
  final bool severalAmounts;
  final List<VoiceSpan> spans;

  VoiceOutcome get outcome => amount != null
      ? VoiceOutcome.review
      : categoryId != null
      ? VoiceOutcome.clarify
      : VoiceOutcome.notTransaction;
}

/// Montant maximal d'une saisie : 9 chiffres (§7.8).
const _maxMinor = 999999999;

/// Mots qui font d'une phrase un revenu ; sinon c'est une dépense (§4.5).
final _incomeWords = RegExp(
  r'\b(recu|recue|recus|gagne|touche|salaire|versement|encaisse|vendu|vendue|'
  r'vente)\b',
);

/// Mots-clés des catégories prédéfinies, sur le texte sans accents (D-54) :
/// ceux du prototype (§4.5), complétés de mots courants en Afrique de
/// l'Ouest. Dans l'ordre : le premier trouvé l'emporte.
const expenseKeywords = <String, List<String>>{
  'food': [
    'petit-dejeuner',
    'petit dejeuner',
    'dejeuner',
    'diner',
    'restaurant',
    'resto',
    'courses',
    'marche',
    'supermarche',
    'boulangerie',
    'repas',
    'pain',
    'dibiterie',
    'tangana',
    'maquis',
    'garba',
    'attieke',
    'alloco',
    'thieb',
    'sandwich',
    'riz',
    'poisson',
    'viande',
    'legumes',
  ],
  'transport': [
    'taxi',
    'moto-taxi',
    'bus',
    'transport',
    'essence',
    'carburant',
    'gasoil',
    'moto',
    'train',
    'car rapide',
    'clando',
    'zemidjan',
    'zem',
    'woro-woro',
    'gbaka',
    'sotrama',
    'yango',
    'heetch',
    'ter',
    'brt',
    'peage',
    'parking',
  ],
  'housing': ['loyer', 'logement', 'chambre', 'appartement', 'caution'],
  'leisure': ['cinema', 'concert', 'sortie', 'match', 'netflix', 'canal'],
  'utilities': [
    'electricite',
    'facture',
    'eau',
    'internet',
    'senelec',
    'woyofal',
    'sde',
    'sen eau',
    'cie',
    'sodeci',
    'gaz',
  ],
  'shopping': [
    'vetements',
    'vetement',
    'chaussures',
    'chaussure',
    'habits',
    'boutique',
    'pagne',
    'wax',
    'tissu',
    'tailleur',
    'couture',
  ],
  'health': [
    'pharmacie',
    'medecin',
    'hopital',
    'medicaments',
    'medicament',
    'clinique',
    'dispensaire',
    'consultation',
    'analyses',
  ],
  'education': [
    'ecole',
    'scolarite',
    'livres',
    'livre',
    'cours',
    'formation',
    'fournitures',
    'universite',
    'inscription',
  ],
  'communication': [
    'credit',
    'forfait',
    'recharge',
    'telephone',
    'pass internet',
  ],
};

const incomeKeywords = <String, List<String>>{
  'freelance': ['freelance', 'projet', 'mission', 'client'],
  'salary': ['salaire', 'paie'],
  'business': ['vente', 'boutique', 'commerce', 'vendu', 'vendue'],
  'investments': ['dividende', 'dividendes', 'interets', 'placement'],
};

/// Catégorie par défaut quand seul le montant est trouvé (D-54).
const defaultExpensePreset = 'food';
const defaultIncomePreset = 'other_income';

/// Descriptions liées à un mot-clé (prototype).
const _keywordDescriptions = {
  'taxi': 'Course en taxi',
  'courses': 'Courses',
  'bus': 'Ticket de bus',
};

/// Analyse une phrase dictée (§4.5). [categories] : les catégories actives ;
/// [currency] : la devise principale, la seule de la dictée (§4.5).
VoiceParse parseVoice(
  String input, {
  required List<Category> categories,
  required Currency currency,
  required CivilDate today,
}) {
  final text = input.replaceAll('’', "'").trim();
  final folded = foldForVoice(text);
  final spans = <VoiceSpan>[];

  // La date d'abord : le « 19 » de « le 19 de ce mois » n'est pas un
  // montant.
  final date = _dateOf(folded, today, spans);
  final dateSpans = spans.toList();
  final found = findAmounts(text, currency)
      .where((a) => !dateSpans.any((d) => a.start < d.end && d.start < a.end))
      .toList();
  // « 12 voitures à 5 000 » : un nombre suivi d'un nom est une quantité, pas
  // le montant, dès qu'un autre nombre peut l'être (D-71).
  final prices = found.where((a) => !_isQuantity(folded, a.end)).toList();
  final amounts = prices.isEmpty ? found : prices;
  final amount = amounts.isEmpty ? null : amounts.first;
  if (amount != null) {
    spans.add((
      start: amount.start,
      end: amount.end,
      kind: VoiceSpanKind.amount,
    ));
  }

  final incomeMatch = _incomeWords.firstMatch(folded);
  final type = incomeMatch == null ? FlowType.expense : FlowType.income;
  if (incomeMatch != null) {
    spans.add((
      start: incomeMatch.start,
      end: incomeMatch.end,
      kind: VoiceSpanKind.type,
    ));
  }

  // 1. Catégorie personnalisée active citée par son nom ; 2. mots-clés.
  String? categoryId;
  String? keyword;
  for (final category in categories) {
    if (!category.isCustom || category.isArchived || category.type != type) {
      continue;
    }
    final match = _wordMatch(folded, foldForVoice(category.name));
    if (match != null) {
      categoryId = category.id;
      keyword = text.substring(match.start, match.end);
      spans.add((
        start: match.start,
        end: match.end,
        kind: VoiceSpanKind.category,
      ));
      break;
    }
  }
  if (categoryId == null) {
    final presets = {
      for (final c in categories)
        if (c.presetKey != null && !c.isArchived && c.type == type)
          c.presetKey!: c.id,
    };
    final rules = type == FlowType.income ? incomeKeywords : expenseKeywords;
    outer:
    for (final MapEntry(key: preset, value: words) in rules.entries) {
      final id = presets[preset];
      if (id == null) continue;
      for (final word in words) {
        final match = _wordMatch(folded, word);
        if (match != null) {
          categoryId = id;
          keyword = text.substring(match.start, match.end).toLowerCase();
          spans.add((
            start: match.start,
            end: match.end,
            kind: VoiceSpanKind.category,
          ));
          break outer;
        }
      }
    }
  }

  return VoiceParse(
    text: text,
    type: type,
    amount: amount?.money,
    categoryId: categoryId,
    keyword: keyword,
    description: _description(text, keyword, categoryId, categories),
    date: date,
    severalAmounts: amounts.length > 1,
    spans: spans..sort((a, b) => a.start.compareTo(b.start)),
  );
}

/// Mots qui, après un nombre, n'en font pas une quantité : devises,
/// multiplicateurs, prépositions, articles, dates.
const _afterAmountWords = {
  'f', 'fr', 'frs', 'franc', 'francs', 'fcfa', 'cfa', 'xof', 'xaf', //
  'euro', 'euros', 'eur', 'dollar', 'dollars', 'usd', //
  'mille', 'million', 'millions', //
  'a', 'au', 'aux', 'pour', 'de', 'du', 'des', 'd', 'le', 'la', 'les', 'l', //
  'et', 'ou', 'en', 'chez', 'avec', 'sur', 'dans', 'par', 'ce', 'cette', //
  'hier', 'avant', 'aujourd', 'aujourdhui', 'demain', 'mon', 'ma', //
  'mes', 'son', 'sa', 'ses', 'un', 'une', 'qui', 'que', 'quand', 'puis', //
};

/// Le nombre qui finit en [end] est-il une quantité (« 12 voitures ») ?
/// Oui s'il est suivi d'un mot qui n'est ni une devise, ni un mot de liaison.
bool _isQuantity(String folded, int end) {
  final next = RegExp(r'^\s+([a-z]+)').firstMatch(folded.substring(end));
  if (next == null) return false;
  final word = next.group(1)!;
  return !_afterAmountWords.contains(word) && !_isNumberWord(word);
}

/// Montant d'une réponse à « Combien avez-vous dépensé ? » (précision).
Money? parseSpokenAmount(String text, Currency currency) {
  final found = findAmounts(text.replaceAll('’', "'"), currency);
  return found.isEmpty ? null : found.first.money;
}

/// Montants d'une phrase, dans l'ordre : nombres en chiffres (« 3 500 »,
/// « 150.000 », « 12,50 » pour une devise à décimales), sinon nombres en
/// lettres, seulement si « mille », « cent(s) », « million(s) »,
/// « franc(s) » ou « FCFA » apparaît, pour que « un taxi » ne donne pas 1
/// (§4.5). Jamais inventé.
List<({Money money, int start, int end})> findAmounts(
  String text,
  Currency currency,
) {
  final result = <({Money money, int start, int end})>[];
  final digits = currency.minorDigits;
  final pattern = digits > 0
      ? RegExp(
          r'\d(?:[\d \u00A0\u202F]*\d)?(?:[.]\d{3})*(?:[,.]\d{1,2}(?!\d))?',
        )
      : RegExp(r'\d(?:[\d \u00A0\u202F.]*\d)?');
  for (final m in pattern.allMatches(text)) {
    var raw = m.group(0)!.trimRight();
    int minor;
    if (digits > 0) {
      final decimal = RegExp(r'[,.](\d{1,2})$').firstMatch(raw);
      final whole = (decimal == null ? raw : raw.substring(0, decimal.start))
          .replaceAll(RegExp(r'[ \u00A0\u202F.]'), '');
      final frac = decimal?.group(1)?.padRight(digits, '0') ?? '';
      minor = int.tryParse(whole) ?? 0;
      minor = minor * currency.minorPerMajor + (int.tryParse(frac) ?? 0);
    } else {
      raw = raw.replaceAll(RegExp(r'[.]$'), '');
      minor =
          int.tryParse(raw.replaceAll(RegExp(r'[ \u00A0\u202F.]'), '')) ?? 0;
    }
    // « 5 mille », « 2 millions » : chiffres suivis d'un multiplicateur.
    var end = m.start + raw.length;
    final scale = RegExp(
      r'^\s+(mille|millions?)\b',
    ).firstMatch(text.substring(end).toLowerCase());
    if (scale != null) {
      minor *= scale.group(1) == 'mille' ? 1000 : 1000000;
      end += scale.end;
    }
    if (minor > 0 && minor <= _maxMinor) {
      result.add((money: Money(minor, currency), start: m.start, end: end));
    }
  }
  if (result.isNotEmpty) return result;
  final words = _wordsAmount(text);
  if (words == null) return result;
  final minor = words.value * currency.minorPerMajor;
  if (minor <= 0 || minor > _maxMinor) return result;
  return [(money: Money(minor, currency), start: words.start, end: words.end)];
}

const _units = {
  'zero': 0,
  'un': 1,
  'une': 1,
  'deux': 2,
  'trois': 3,
  'quatre': 4,
  'cinq': 5,
  'six': 6,
  'sept': 7,
  'huit': 8,
  'neuf': 9,
  'dix': 10,
  'onze': 11,
  'douze': 12,
  'treize': 13,
  'quatorze': 14,
  'quinze': 15,
  'seize': 16,
  'vingt': 20,
  'vingts': 20,
  'trente': 30,
  'quarante': 40,
  'cinquante': 50,
  'soixante': 60,
};

/// Nombre en lettres (« huit mille », « deux cent cinquante mille »,
/// « quatre-vingt-dix ») et sa position : la première suite de mots-nombres
/// qui contient « cent », « mille » ou « million », ou que suit « franc(s) »
/// ou « FCFA ». « un taxi » n'est donc jamais un montant.
({int value, int start, int end})? _wordsAmount(String text) {
  final folded = foldForVoice(text);
  final words = RegExp(r'[a-z]+').allMatches(folded).toList();
  var i = 0;
  while (i < words.length) {
    if (!_isNumberWord(words[i].group(0)!)) {
      i++;
      continue;
    }
    var total = 0;
    var current = 0;
    var multiplier = false;
    String? previous;
    final start = words[i].start;
    var end = words[i].end;
    var j = i;
    for (; j < words.length; j++) {
      final w = words[j].group(0)!;
      if (w == 'et' &&
          j + 1 < words.length &&
          _isNumberWord(words[j + 1].group(0)!)) {
        previous = w;
        continue;
      }
      if (!_isNumberWord(w)) break;
      if (_units.containsKey(w)) {
        // « quatre-vingt » : 4 × 20.
        if ((w == 'vingt' || w == 'vingts') && previous == 'quatre') {
          current = current - 4 + 80;
        } else {
          current += _units[w]!;
        }
      } else if (w == 'cent' || w == 'cents') {
        current = (current == 0 ? 1 : current) * 100;
        multiplier = true;
      } else if (w == 'mille') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        multiplier = true;
      } else {
        total = (total + (current == 0 ? 1 : current)) * 1000000;
        current = 0;
        multiplier = true;
      }
      end = words[j].end;
      previous = w;
    }
    final next = j < words.length ? words[j].group(0)! : '';
    final value = total + current;
    if (value > 0 &&
        (multiplier || RegExp(r'^(francs?|fcfa)$').hasMatch(next))) {
      return (value: value, start: start, end: end);
    }
    i = j + 1;
  }
  return null;
}

bool _isNumberWord(String w) =>
    _units.containsKey(w) ||
    const {'cent', 'cents', 'mille', 'million', 'millions'}.contains(w);

CivilDate _dateOf(String folded, CivilDate today, List<VoiceSpan> spans) {
  final before = RegExp(r'\bavant-hier\b|\bavant hier\b').firstMatch(folded);
  if (before != null) {
    spans.add((start: before.start, end: before.end, kind: VoiceSpanKind.date));
    return today.addDays(-2);
  }
  final yesterday = RegExp(r'\bhier\b').firstMatch(folded);
  if (yesterday != null) {
    spans.add((
      start: yesterday.start,
      end: yesterday.end,
      kind: VoiceSpanKind.date,
    ));
    return today.addDays(-1);
  }
  final day = _dayOfMonth(folded, today);
  if (day != null) {
    spans.add((start: day.start, end: day.end, kind: VoiceSpanKind.date));
    return day.date;
  }
  return today;
}

const _months = [
  'janvier',
  'fevrier',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'aout',
  'septembre',
  'octobre',
  'novembre',
  'decembre',
];

/// « le 19 », « le 19 de ce mois », « le 1er du mois dernier »,
/// « le 3 novembre », « le 3 novembre 2026 ». Sans mois dit : le mois en
/// cours ; sans année : l'année en cours (proposition). Un jour suivi de
/// chiffres ou d'un mot de montant (« le 15 000 », « le 5 mille ») n'est pas
/// une date ; un jour qui n'existe pas dans le mois non plus.
({CivilDate date, int start, int end})? _dayOfMonth(
  String folded,
  CivilDate today,
) {
  final pattern = RegExp(
    r'\b(?:le|du) (1er|premier|\d{1,2})(?![\d \u00A0\u202F]*\d)(?![.,]\d)'
    r'(?! (?:cent|cents|mille|millions?|francs?|fcfa|f)\b)'
    r'(?: (?:(du mois dernier|du mois passe)'
    r'|(de ce mois(?:-ci)?|du mois(?: en cours)?|ce mois(?:-ci)?)'
    '|(${_months.join("|")})(?: (\\d{4}))?))?',
  );
  for (final m in pattern.allMatches(folded)) {
    final rawDay = m.group(1)!;
    final day = rawDay == '1er' || rawDay == 'premier' ? 1 : int.parse(rawDay);
    var year = today.year;
    var month = today.month;
    if (m.group(2) != null) {
      month -= 1;
      if (month == 0) {
        month = 12;
        year -= 1;
      }
    } else if (m.group(4) != null) {
      month = _months.indexOf(m.group(4)!) + 1;
      if (m.group(5) != null) year = int.parse(m.group(5)!);
    }
    if (day < 1 || day > CivilDate(year, month, 1).daysInMonth) continue;
    // Le surlignage commence au jour, pas à l'article.
    return (
      date: CivilDate(year, month, day),
      start: m.start + m.group(0)!.indexOf(rawDay),
      end: m.end,
    );
  }
  return null;
}

String _description(
  String text,
  String? keyword,
  String? categoryId,
  List<Category> categories,
) {
  var description = '';
  final after = RegExp(
    r"\bpour (?:le |la |les |l'|un |une |des |du |mon |ma |mes )?(.+?)[.!?]*$",
    caseSensitive: false,
  ).firstMatch(text);
  if (after != null && !RegExp(r'^\d').hasMatch(after.group(1)!)) {
    description = after
        .group(1)!
        // Un montant en fin de phrase n'est pas la description.
        .replaceFirst(
          RegExp(
            r'\s*\d[\d \u00A0\u202F.,]*\s*(francs?|fcfa|f|euros?|dollars?)?\s*$',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
  }
  if (description.isEmpty && keyword != null) {
    description = _keywordDescriptions[foldForVoice(keyword)] ?? keyword;
  }
  // « j'ai acheté 12 voitures à 5 000 » : ce qui a été acheté (D-71).
  if (description.isEmpty) {
    final bought = RegExp(
      r"\b(?:achet[ée]e?s?|pay[ée]e?s?|pris|offert)\s+(?:le |la |les |l'|un |une |des |du |mon |ma |mes )?"
      r'(.+?)(?:\s+(?:à|a|pour|de)\s+\d.*|\s+\d[\d \u00A0\u202F.,]*\s*(?:francs?|fcfa|f)?\s*)?[.!?]*$',
      caseSensitive: false,
    ).firstMatch(text);
    final object = bought?.group(1)?.trim() ?? '';
    if (object.isNotEmpty && !RegExp(r'^\d+$').hasMatch(object)) {
      description = object;
    }
  }
  if (description.isEmpty) return '';
  return description[0].toUpperCase() + description.substring(1);
}

/// Occurrence de [word] (déjà sans accents) comme mot entier dans [folded],
/// au pluriel aussi (« pains », « gâteaux », D-71).
Match? _wordMatch(String folded, String word) {
  if (word.isEmpty) return null;
  return RegExp(
    '(?<![a-z0-9])${RegExp.escape(word)}(?:s|x)?(?![a-z0-9])',
  ).firstMatch(folded);
}

/// Minuscules sans accents, caractère pour caractère : les positions
/// restent celles du texte d'origine (pour les surlignages).
String foldForVoice(String text) {
  final buffer = StringBuffer();
  for (final unit in text.toLowerCase().split('')) {
    buffer.write(_fold[unit] ?? unit);
  }
  return buffer.toString();
}

const _fold = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'á': 'a',
  'æ': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'í': 'i',
  'ô': 'o',
  'ö': 'o',
  'ó': 'o',
  'œ': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  '’': "'",
};
