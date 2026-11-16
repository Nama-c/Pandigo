/// Règles de dépendance de `docs/ARCHITECTURE.md` §2, vérifiées sur les imports.
///
/// Les chemins sont relatifs à `lib/` (par exemple `features/budgets/domain/budget.dart`).
library;

/// Paquets autorisés dans le domaine, qui est du Dart pur (ARCHITECTURE.md §2).
const allowedDomainPackages = {'meta', 'collection', 'clock'};

/// Modules de `core/` sans Flutter ni persistance, importables par le domaine.
const pureCoreModules = {'money', 'time', 'error'};

/// Couches d'une fonctionnalité.
const layers = {'domain', 'data', 'presentation'};

/// Retourne la violation de règle pour l'import [target] depuis [source], ou `null`.
///
/// [target] est soit un import de paquet (`package:x/...`, `dart:...`), soit un
/// chemin déjà résolu relativement à `lib/` pour les fichiers de Pandigo.
String? checkImport(String source, String target) {
  if (target.startsWith('dart:')) {
    if (_isDomain(source) && target == 'dart:ui') {
      return 'le domaine n\'importe pas dart:ui';
    }
    return null;
  }
  if (target.startsWith('package:')) {
    final package = target.substring('package:'.length).split('/').first;
    if (_isDomain(source) && !allowedDomainPackages.contains(package)) {
      return 'le domaine n\'importe pas package:$package';
    }
    return null;
  }

  final from = _locate(source);
  final to = _locate(target);

  // Outils de développement (catalogue, D-12) : jamais importés par l'app.
  if (target.startsWith('dev/') && !source.startsWith('dev/')) {
    return 'lib/dev/ n\'est importé que par lib/dev/';
  }

  if (from.isCore && to.feature != null) {
    return 'core/ n\'importe aucune fonctionnalité';
  }
  if (from.feature != null &&
      to.feature != null &&
      from.feature != to.feature &&
      to.layer != 'domain') {
    return 'une fonctionnalité n\'importe que le domaine d\'une autre';
  }
  if (from.layer == 'domain' &&
      from.feature == to.feature &&
      to.layer != null &&
      to.layer != 'domain') {
    return 'le domaine n\'importe ni les données ni la présentation';
  }
  if (from.layer == 'domain' &&
      to.isCore &&
      !pureCoreModules.contains(to.coreModule)) {
    return 'le domaine n\'importe que les modules purs de core/';
  }
  return null;
}

bool _isDomain(String path) => _locate(path).layer == 'domain';

({String? feature, String? layer, bool isCore, String? coreModule}) _locate(
  String path,
) {
  final parts = path.split('/');
  if (parts.first == 'features' && parts.length > 1) {
    final layer = parts.length > 2 && layers.contains(parts[2])
        ? parts[2]
        : null;
    return (feature: parts[1], layer: layer, isCore: false, coreModule: null);
  }
  if (parts.first == 'core') {
    return (
      feature: null,
      layer: null,
      isCore: true,
      coreModule: parts.length > 1 ? parts[1] : null,
    );
  }
  return (feature: null, layer: null, isCore: false, coreModule: null);
}
