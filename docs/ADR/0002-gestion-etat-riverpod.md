# ADR-0002 — Gestion de l'état et injection avec Riverpod

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Une saisie doit mettre à jour d'un coup le tableau de bord, les budgets, l'historique et les statistiques. Les dépendances de plateforme (horloge, voix, biométrie, secrets) doivent être remplaçables dans les tests.

## Problème

Quel mécanisme pour l'état d'écran, la propagation des changements de données et l'injection des dépendances ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Riverpod (`flutter_riverpod` 3.x), sans génération de code | Consomme directement les flux de la base ; injection et remplacement en test intégrés ; indépendant de l'arbre de widgets | Concepts à apprendre |
| B. Bloc | Très structuré, traçable | Événements et états à écrire pour chaque écran ; injection à part |
| C. Provider + ChangeNotifier | Simple | Erreurs détectées à l'exécution ; état mutable |
| D. `setState` et héritage de widgets | Aucune dépendance | Ne tient pas à 24 écrans |

## Décision proposée

Option A. Les repositories exposent des flux ; un fournisseur par besoin de lecture ; un contrôleur à état immuable par formulaire ou parcours. `riverpod_generator` n'est pas adopté, pour limiter la génération de code à Drift.

## Conséquences

- Un fournisseur « jour courant » pilote le passage planifié → réalisé (ADR-0008).
- Les tests de widgets remplacent les dépendances par des doublures.
- Aucune logique métier dans les contrôleurs : ils orchestrent le domaine.
