/// Règles de dépendance de `docs/ARCHITECTURE.md` §2, vérifiées sur les imports.
///
/// Les chemins sont relatifs à `lib/` (par exemple `features/budgets/domain/budget.dart`).
library;

/// Paquets autorisés dans le domaine, qui est du Dart pur (ARCHITECTURE.md §2).
/// `riverpod` (Dart pur) pour déclarer les fournisseurs des interfaces (ADR-0019).
const allowedDomainPackages = {'meta', 'collection', 'clock', 'riverpod'};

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
    if (_isPure(source) && target == 'dart:ui') {
      return '${_pureName(source)} n\'importe pas dart:ui';
    }
    return null;
  }
  if (target.startsWith('package:')) {
    final package = target.substring('package:'.length).split('/').first;
    if (_isPure(source) && !allowedDomainPackages.contains(package)) {
      return '${_pureName(source)} n\'importe pas package:$package';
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
  if (from.isCore &&
      pureCoreModules.contains(from.coreModule) &&
      to.isCore &&
      !pureCoreModules.contains(to.coreModule)) {
    return 'un module pur de core/ n\'importe que les modules purs de core/';
  }
  return null;
}

/// Le domaine et les modules purs de `core/` sont du Dart pur.
bool _isPure(String path) {
  final location = _locate(path);
  return location.layer == 'domain' ||
      (location.isCore && pureCoreModules.contains(location.coreModule));
}

String _pureName(String path) =>
    _locate(path).isCore ? 'core/${_locate(path).coreModule}' : 'le domaine';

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
