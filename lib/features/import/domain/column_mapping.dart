import 'package:meta/meta.dart';

import '../../categories/domain/category_name.dart';

/// Champ d'une transaction alimenté par une colonne du fichier.
enum ImportField {
  /// Obligatoire.
  date,

  /// Obligatoire.
  amount,

  /// Facultatif : « Débit », « Crédit »… ; sinon le signe du montant.
  direction,

  /// Facultatif : sinon le nom de la catégorie.
  description,

  /// Facultatif : sinon déduite de la description.
  category;

  bool get required => this == date || this == amount;
}

/// Colonne choisie pour chaque champ (index dans l'en-tête), plus l'heure,
/// lue si une colonne la porte, sans réglage (proposition : le design ne
/// propose pas de champ « Heure »).
@immutable
final class ColumnMapping {
  const ColumnMapping(this.columns, {this.time});

  final Map<ImportField, int> columns;
  final int? time;

  int? operator [](ImportField field) => columns[field];

  bool get isComplete =>
      ImportField.values.where((f) => f.required).every(columns.containsKey);

  /// Passe [field] à la colonne suivante de [columnCount] (« aucune » après
  /// la dernière), comme le prototype au toucher d'une ligne.
  ColumnMapping cycle(ImportField field, int columnCount) {
    final current = columns[field];
    final next = current == null ? 0 : current + 1;
    final updated = {...columns};
    if (next >= columnCount) {
      updated.remove(field);
    } else {
      updated[field] = next;
    }
    return ColumnMapping(updated, time: time);
  }

  /// Choisit la colonne [column] (ou aucune) pour [field].
  ColumnMapping withColumn(ImportField field, int? column) {
    final updated = {...columns};
    if (column == null) {
      updated.remove(field);
    } else {
      updated[field] = column;
    }
    return ColumnMapping(updated, time: time);
  }
}

/// Correspondance automatique d'après les en-têtes (français et anglais,
/// sans accents ni casse) ; chaque colonne sert au plus un champ.
ColumnMapping autoMapColumns(List<String> headers) {
  final normalized = headers.map(normalizeName).toList();
  const keywords = {
    ImportField.date: ['date', 'jour', 'day', 'valeur', 'operation date'],
    ImportField.amount: [
      'montant',
      'amount',
      'somme',
      'valeur',
      'debit',
      'depense',
      'credit',
      'total',
      'prix',
    ],
    ImportField.direction: ['type', 'sens', 'nature', 'direction', 'operation'],
    ImportField.description: [
      'libelle',
      'description',
      'designation',
      'intitule',
      'detail',
      'motif',
      'objet',
      'label',
      'memo',
      'beneficiaire',
    ],
    ImportField.category: ['categorie', 'category', 'rubrique', 'poste'],
  };
  final used = <int>{};
  final columns = <ImportField, int>{};
  // Les champs aux mots-clés les plus précis d'abord ; « date » avant
  // « montant » pour que « Date de valeur » ne devienne pas un montant.
  for (final field in [
    ImportField.date,
    ImportField.category,
    ImportField.description,
    ImportField.direction,
    ImportField.amount,
  ]) {
    for (final word in keywords[field]!) {
      final index = _firstMatch(normalized, word, used);
      if (index != null) {
        columns[field] = index;
        used.add(index);
        break;
      }
    }
  }
  final time =
      _firstMatch(normalized, 'heure', used) ??
      _firstMatch(normalized, 'time', used);
  return ColumnMapping(columns, time: time);
}

int? _firstMatch(List<String> headers, String word, Set<int> used) {
  for (var i = 0; i < headers.length; i++) {
    if (used.contains(i)) continue;
    final h = headers[i];
    if (h == word || h.startsWith('$word ') || h.contains(word)) return i;
  }
  return null;
}
