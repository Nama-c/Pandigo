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
/// ([description]) : nom d'une catégorie, puis mots-clés des prédéfinies.
/// `null` : « À classer ».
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
  // En début de mot ; les mots de 3 lettres ou moins, entiers seulement
  // (« ter » ne doit pas reconnaître « terrain »).
  bool hasWord(String word) {
    final w = normalizeName(word);
    return w.length <= 3 ? text.contains(' $w ') : text.contains(' $w');
  }

  // Nom d'une catégorie (personnalisée comprise) dans la description.
  for (final c in ofType) {
    if (hasWord(c.name)) return c.id;
  }
  for (final c in ofType) {
    final words = presetKeywords[c.presetKey];
    if (words != null && words.any(hasWord)) return c.id;
  }
  return null;
}
