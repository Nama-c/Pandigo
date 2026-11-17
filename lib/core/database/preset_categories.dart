/// Les 14 catégories prédéfinies (DATA_MODEL.md §6), insérées à la création de
/// la base.
///
/// Les identifiants sont fixes et identiques sur tous les appareils (ADR-0005),
/// pour qu'une sauvegarde restaurée ailleurs retrouve les mêmes catégories.
/// Ce sont des UUID v5 dérivés de `https://pandigo.app/category/<clé>` ; ils
/// sont écrits en clair pour ne jamais dépendre d'une bibliothèque.
///
/// Le nom stocké sert à l'unicité par type ; le nom affiché vient des fichiers
/// de localisation, à partir de la clé. Un test vérifie que les deux sont
/// identiques et que `nameNormalized` suit la normalisation des catégories.
library;

/// Catégorie de référence.
typedef PresetCategory = ({
  String id,
  String key,
  String type,
  String name,
  String nameNormalized,
  String iconKey,
  String colorKey,
});

/// Dans l'ordre de référence (`sort_order`) : 9 dépenses, puis 5 revenus.
const List<PresetCategory> presetCategories = [
  (
    id: '7b126f1b-5403-584a-baf4-3beeb89af5fb',
    key: 'food',
    type: 'expense',
    name: 'Alimentation',
    nameNormalized: 'alimentation',
    iconKey: 'food',
    colorKey: 'orange',
  ),
  (
    id: 'a4d15af5-db13-55b1-b276-da1a37ead271',
    key: 'transport',
    type: 'expense',
    name: 'Transport',
    nameNormalized: 'transport',
    iconKey: 'car',
    colorKey: 'blue',
  ),
  (
    id: 'f7db1b91-e713-5904-bf0e-d89108612cb2',
    key: 'housing',
    type: 'expense',
    name: 'Logement',
    nameNormalized: 'logement',
    iconKey: 'home',
    colorKey: 'brown',
  ),
  (
    id: '8d262ace-8b62-581a-a944-1bfce660f351',
    key: 'health',
    type: 'expense',
    name: 'Santé',
    nameNormalized: 'sante',
    iconKey: 'health',
    colorKey: 'yellow',
  ),
  (
    id: '72f50e08-375d-5eae-b986-bb098f9e41fc',
    key: 'leisure',
    type: 'expense',
    name: 'Loisirs',
    nameNormalized: 'loisirs',
    iconKey: 'ticket',
    colorKey: 'pink',
  ),
  (
    id: 'bf521c6a-51d3-52eb-9707-32c2b9be895e',
    key: 'shopping',
    type: 'expense',
    name: 'Shopping',
    nameNormalized: 'shopping',
    iconKey: 'bag',
    colorKey: 'violet',
  ),
  (
    id: 'bbae0ecc-47e1-500a-be10-3f559de4a2e5',
    key: 'education',
    type: 'expense',
    name: 'Éducation',
    nameNormalized: 'education',
    iconKey: 'book',
    colorKey: 'cyan',
  ),
  (
    id: '42e3258e-6a39-5687-ae16-88a158daacda',
    key: 'utilities',
    type: 'expense',
    name: 'Factures',
    nameNormalized: 'factures',
    iconKey: 'bolt',
    colorKey: 'teal',
  ),
  (
    id: '22f4042e-42a9-5ad5-bb4c-135208c803cc',
    key: 'communication',
    type: 'expense',
    name: 'Communication',
    nameNormalized: 'communication',
    iconKey: 'phone',
    colorKey: 'slate',
  ),
  (
    id: '7ba6a2a9-e0d0-51a3-8e15-7d4dd7938f89',
    key: 'salary',
    type: 'income',
    name: 'Salaire',
    nameNormalized: 'salaire',
    iconKey: 'briefcase',
    colorKey: 'green',
  ),
  (
    id: 'f483b479-9088-556f-bc1b-34d9cdd73ffc',
    key: 'freelance',
    type: 'income',
    name: 'Freelance',
    nameNormalized: 'freelance',
    iconKey: 'laptop',
    colorKey: 'indigo',
  ),
  (
    id: 'cb9971b4-037d-5582-8645-d90543727cfe',
    key: 'business',
    type: 'income',
    name: 'Commerce',
    nameNormalized: 'commerce',
    iconKey: 'store',
    colorKey: 'teal',
  ),
  (
    id: '3e1656a7-0f25-50a1-a93d-90aecbfd071f',
    key: 'investments',
    type: 'income',
    name: 'Investissements',
    nameNormalized: 'investissements',
    iconKey: 'trend',
    colorKey: 'yellow',
  ),
  (
    id: '65d5140a-e00e-5aa7-a285-4ec4c8c532a0',
    key: 'other_income',
    type: 'income',
    name: 'Autres revenus',
    nameNormalized: 'autres revenus',
    iconKey: 'other',
    colorKey: 'slate',
  ),
];
