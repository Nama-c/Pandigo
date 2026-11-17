# ADR-0019 — Fournisseurs des repositories déclarés dans le domaine

- **Statut** : accepté par le Product Owner le 17 novembre 2026
- **Date** : 17 novembre 2026
- **Complète** : ADR-0002 (Riverpod), sans le remplacer

## Contexte

ADR-0002 retient Riverpod pour l'état et l'injection ; `ARCHITECTURE.md` §5 dit que les interfaces du domaine sont fournies par Riverpod et remplacées dans les tests. Ni l'un ni l'autre ne dit **où** les fournisseurs sont déclarés. Or un écran d'une fonctionnalité lit les repositories d'autres fonctionnalités (le tableau de bord lit le solde, les budgets et les transactions), et une fonctionnalité n'importe que le **domaine** d'une autre (`ARCHITECTURE.md` §2).

## Problème

Où déclarer les fournisseurs des repositories pour qu'un écran puisse les lire sans enfreindre les règles de dépendance ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Dans le domaine de chaque fonctionnalité, sans implémentation ; l'application branche les implémentations Drift au démarrage (`ProviderScope.overrides`) | Règles d'import inchangées ; le domaine reste sans Flutter ni Drift ; les tests remplacent les mêmes fournisseurs | Le domaine dépend du paquet `riverpod` (Dart pur) ; un fournisseur non branché lève une erreur à l'exécution |
| B. Dans `data/`, branchés sur Drift ; exception aux règles pour `features/*/data/*_providers.dart` | Aucun branchement au démarrage | Une présentation dépend des données d'une autre fonctionnalité, par une exception |
| C. Tous dans `lib/app/providers.dart` | Un seul endroit | Les fonctionnalités dépendent de la couche application, au-dessus d'elles |

## Décision

Option A.

- Chaque fonctionnalité déclare dans `domain/<nom>_providers.dart` le fournisseur de son interface, qui lève `UnimplementedError` tant qu'il n'est pas branché.
- `core/time` déclare l'horloge et le jour courant ; `core/error` le journal de diagnostic ; `core/database` la base.
- `lib/app/dependencies.dart` construit les branchements (implémentations Drift) ; `bootstrap` les passe à `ProviderScope`.
- Le paquet `riverpod` (sans Flutter) rejoint `meta`, `collection` et `clock` parmi les paquets permis dans le domaine et les modules purs de `core/` (`test/architecture/import_rules.dart`). `flutter_riverpod` reste interdit au domaine.

## Conséquences

- Un test vérifie que l'application démarre avec tous les fournisseurs branchés.
- Les tests de widgets et de domaine remplacent les fournisseurs par des doublures, sans base.
- Ajouter une fonctionnalité : déclarer son fournisseur dans le domaine et son branchement dans `app/dependencies.dart`.
