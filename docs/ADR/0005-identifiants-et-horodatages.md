# ADR-0005 — Identifiants UUID et horodatages

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

La structure doit rester compatible avec une future synchronisation, sans l'implémenter **[V]**. La sauvegarde doit être restaurable sur un autre appareil **[V]**.

## Problème

Quels identifiants et quelles métadonnées techniques porter dès la version 1 pour ne pas devoir réécrire les données plus tard ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. UUID en texte, `created_at` et `updated_at` en UTC | Uniques entre appareils ; fusion future possible | Clés plus longues qu'un entier |
| B. Entiers auto-incrémentés | Compacts | Collisions entre appareils ; renumérotation à la synchronisation |
| C. A + numéro de version par ligne, identifiant d'appareil, file de modifications | Prêt pour la synchronisation | Construit une fonction qui n'est pas dans la V1 |

## Décision proposée

Option A. Les catégories prédéfinies ont des identifiants fixes, identiques sur tous les appareils.

## Conséquences

- Les éléments de l'option C s'ajouteront par migration quand la synchronisation sera conçue.
- `updated_at` est écrit par les repositories à chaque modification.
- Les horodatages techniques sont en UTC ; la date d'opération suit une autre règle (ADR-0008).
