import '../../categories/domain/category.dart';
import '../../categories/domain/category_name.dart';

/// Catégorie candidate d'une ligne importée : identifiant, type, nom affiché
/// et clé prédéfinie.
typedef GuessableCategory = ({
  String id,
  FlowType type,
  String name,
  String? presetKey,
});

/// Mots-clés des catégories prédéfinies, pour déduire une catégorie de la
/// description d'une ligne importée (proposition, ADR-0020 ; comparés sans
/// accents ni casse, en début de mot ; entiers pour 3 lettres ou moins).
const presetKeywords = <String, List<String>>{
  'food': [
    'alimentation',
    'courses',
    'marche',
    'supermarche',
    'auchan',
    'carrefour',
    'casino',
    'boulangerie',
    'restaurant',
    'dejeuner',
    'diner',
    'repas',
    'epicerie',
    'boutique alimentaire',
  ],
  'transport': [
    'transport',
    'taxi',
    'yango',
    'heetch',
    'uber',
    'bolt',
    'essence',
    'carburant',
    'gasoil',
    'station',
    'bus',
    'ddd',
    'ter',
    'moto',
    'peage',
    'parking',
  ],
  'housing': ['loyer', 'logement', 'location appartement', 'bail'],
  'health': [
    'sante',
    'pharmacie',
    'medecin',
    'clinique',
    'hopital',
    'analyse',
    'dentiste',
  ],
  'leisure': [
    'loisirs',
    'cinema',
    'canal',
    'netflix',
    'spotify',
    'concert',
    'sortie',
    'jeu',
  ],
  'shopping': ['shopping', 'vetement', 'chaussure', 'mode', 'jumia'],
  'education': [
    'education',
    'ecole',
    'scolaire',
    'scolarite',
    'fournitures',
    'cours',
    'universite',
    'formation',
    'livre',
  ],
  'utilities': [
    'factures',
    'facture',
    'electricite',
    'senelec',
    'cie',
    'eau',
    'sde',
    'sodeci',
    'internet',
    'fibre',
    'woyofal',
  ],
  'communication': [
    'communication',
    'credit telephone',
    'credit tel',
    'achat credit',
    'recharge',
    'forfait',
    'pass internet',
    'telephone',
  ],
  'salary': ['salaire', 'paie', 'vir salaire', 'remuneration'],
  'freelance': ['freelance', 'mission', 'prestation', 'honoraires'],
  'business': ['commerce', 'vente', 'ventes', 'client'],
  'investments': ['dividende', 'interets', 'placement', 'investissement'],
  'other_income': ['transfert recu', 'virement recu', 'remboursement', 'don'],
};

/// Catégorie d'une ligne : d'abord le nom fourni par le fichier ([named]),
/// comparé aux noms des catégories actives du type ; sinon la description
/// ([description]) : la **meilleure** correspondance parmi toutes les
/// catégories du type, quel que soit leur ordre (favorites comprises).
///
/// Score d'un mot trouvé : un mot entier l'emporte sur un début de mot
/// (« courses » d'Alimentation sur « cours » d'Éducation), un mot plus long
/// sur un plus court, et le nom d'une catégorie sur ses mots-clés ; un mot de
/// 3 lettres ou moins ne compte qu'entier (« ter » ne reconnaît pas
/// « terrain »). À égalité, la première catégorie de la liste. `null` :
/// « À classer ».
String? guessCategory({
  required FlowType type,
  required List<GuessableCategory> categories,
  String? named,
  String? description,
}) {
  final ofType = categories.where((c) => c.type == type).toList();
  if (named != null && named.trim().isNotEmpty) {
    final wanted = normalizeName(named);
    for (final c in ofType) {
      if (normalizeName(c.name) == wanted) return c.id;
    }
  }
  if (description == null || description.trim().isEmpty) return null;
  final text = ' ${normalizeName(description)} ';

  int score(String word, {required bool isName}) {
    final w = normalizeName(word);
    if (w.isEmpty) return 0;
    final bonus = isName ? 500 : 0;
    if (text.contains(' $w ')) return 1000 + bonus + w.length;
    if (w.length > 3 && text.contains(' $w')) return bonus + w.length;
    return 0;
  }

  String? best;
  var bestScore = 0;
  for (final c in ofType) {
    final scores = [
      score(c.name, isName: true),
      for (final word in presetKeywords[c.presetKey] ?? const <String>[])
        score(word, isName: false),
    ];
    final top = scores.fold(0, (a, b) => a > b ? a : b);
    if (top > bestScore) {
      best = c.id;
      bestScore = top;
    }
  }
  return best;
}
