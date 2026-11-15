# ADR-0008 — Jour civil local et opérations planifiées déduites de la date

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : une transaction peut être datée dans le passé ou le futur ; une transaction future n'est pas une opération réalisée avant sa date ; elle est consultable à part comme opération planifiée ; elle ne fausse ni les budgets ni les statistiques ; ce n'est pas une transaction récurrente. Les budgets suivent la semaine du lundi au dimanche et le mois civil.

## Problème

Comment représenter la date d'une opération, et comment distinguer réalisé et planifié sans traitement de fond ?

## Options étudiées

**Représentation de la date**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Jour civil local (`AAAA-MM-JJ`) + heure locale | Le jour vu par l'utilisateur est stable, quel que soit le fuseau | Pas un instant absolu |
| B. Instant UTC | Standard | Une dépense de 23 h 30 peut changer de jour, donc de période de budget, après un voyage |

**Réalisé ou planifié**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Déduit : planifié si la date est postérieure au jour courant | Bascule automatique ; rien à synchroniser ; aucune incohérence possible | Les agrégats dépendent du jour courant |
| Y. Colonne de statut mise à jour par un traitement | Lecture directe | Traitement de fond ; statut potentiellement faux si l'application n'a pas été ouverte |

## Décision proposée

Options A et X. Le jour courant vient d'une horloge injectable et alimente un fournisseur qui réémet au changement de jour et au retour au premier plan. La granularité est le jour : une opération datée d'aujourd'hui est réalisée.

## Conséquences

- Solde, tableau de bord, budgets, statistiques et historique actif ne lisent que les opérations réalisées.
- Une liste distincte lit les opérations planifiées.
- Aucun champ de récurrence n'est créé.
- Les tests couvrent le passage de minuit et les changements de fuseau.
- Restent ouverts (N-05) : l'écran des opérations planifiées, l'aperçu budget d'une dépense future, une éventuelle confirmation à l'échéance.
