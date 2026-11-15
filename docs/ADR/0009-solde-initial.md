# ADR-0009 — Solde initial dans une table de révisions

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : le solde initial est facultatif ; il peut être positif, nul ou négatif ; il est défini à la configuration ou plus tard dans les paramètres ; c'est une opération distincte ; il entre dans le solde affiché ; il n'est ni un revenu ni une dépense ; sa modification est traçable et ne crée pas artificiellement de revenu ou de dépense.

## Problème

Où stocker le solde initial pour qu'il ne puisse jamais être compté dans les revenus ou les statistiques, et pour que ses modifications laissent une trace ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Table dédiée `opening_balance_revisions`, en ajout seul | Exclue des revenus par construction ; historique des valeurs conservé | Une table de plus |
| B. Ligne de la table des transactions, avec un type « ouverture » | Une seule table | Chaque requête de revenus doit penser à l'exclure ; le montant y est strictement positif ; pas d'historique |
| C. Valeur dans les préférences | Le plus simple | Aucune traçabilité |

## Décision proposée

Option A. Une modification insère une révision et marque la précédente comme remplacée. Au plus une révision courante par devise. Le solde affiché, par devise, vaut : solde initial courant + revenus réalisés − dépenses réalisées.

## Conséquences

- Aucune requête de revenus, de statistiques ou de budget ne lit cette table.
- Le montant est signé, contrairement à celui des transactions.
- La table est incluse dans la sauvegarde, historique compris.
- Restent ouverts (N-08) : un solde par devise ou un seul, son apparition dans l'historique, sa signification face à des transactions saisies avec une date antérieure. La proposition actuelle le traite comme un montant de départ sans date d'effet.
