# ADR-0001 — Architecture en couches, organisée par fonctionnalité

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Pandigo est une application Flutter locale, sans serveur **[V]**. Elle compte 24 écrans, des règles métier précises (budgets, périodes, devises, parseur vocal) et doit pouvoir accueillir plus tard une synchronisation et un assistant IA sans les construire en V1 **[V]**. Le Product Owner demande d'éviter le surdimensionnement.

## Problème

Comment organiser le code pour que les règles métier soient testables sans appareil, que la persistance soit remplaçable, et que la structure reste proportionnée à une application mobile ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Trois couches (présentation, domaine, données), dossiers par fonctionnalité, un seul package | Règles testables en Dart pur ; frontières lisibles ; peu de cérémonie | Discipline d'import à faire respecter |
| B. Clean Architecture stricte : un cas d'usage par opération, mappers à chaque frontière | Très uniforme | Beaucoup de code sans valeur pour des opérations simples |
| C. Plusieurs packages (monorepo) | Frontières imposées par la compilation | Outillage et lenteur disproportionnés pour une seule application |
| D. Dossiers par couche technique, logique dans les widgets | Démarrage rapide | Règles non testables, dette immédiate |

## Décision proposée

Option A. Le domaine est du Dart pur. Les cas d'usage n'existent que là où une règle est portée. Les règles de dépendance sont : présentation → domaine ← données ; une fonctionnalité n'importe que le domaine d'une autre ; `core/` n'importe aucune fonctionnalité.

## Conséquences

- Un test d'architecture vérifie les imports.
- La base Drift, unique, vit dans `core/database` ; les interfaces de repository vivent dans le domaine de chaque fonctionnalité.
- Passer à plusieurs packages reste possible plus tard, les frontières étant déjà tracées.
