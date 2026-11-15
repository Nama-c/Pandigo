# ADR-0010 — Budgets : consommation calculée et journal des révisions

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : un budget porte sur une catégorie de dépense et une période hebdomadaire ou mensuelle ; au plus un budget par catégorie et par période ; seuils à 80 % et 100 % ; la saisie n'est jamais bloquée ; l'utilisateur peut créer, modifier, suspendre et supprimer un budget. Restent explicitement à préciser : les effets rétroactifs d'une modification, la conservation des périodes historiques, le comportement à la reprise.

## Problème

Comment modéliser les budgets sans trancher ces points ouverts, et sans perdre une information qui serait nécessaire une fois qu'ils seront tranchés ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Consommation calculée depuis les transactions ; aucune période stockée ; état suspendu par `suspended_at` | Simple ; toujours cohérent avec les transactions | Les anciennes limites sont perdues à chaque modification |
| B. A + journal `budget_revisions` en ajout seul (création, changement de limite, suspension, reprise, suppression) | Conserve l'historique sans rien imposer à l'affichage | Une table écrite mais non lue en V1 |
| C. Une ligne stockée par période de budget | Historique immédiat | Suppose des règles de report et de rétroactivité qui ne sont pas décidées |

## Décision proposée

Option B. La limite courante s'applique à la période courante. Aucun écran de la V1 ne présente de période passée tant que la règle n'est pas décidée. Un budget suspendu sort du reste à dépenser, des alertes et des aperçus. La consommation ne compte que les dépenses réalisées, dans la devise du budget.

## Conséquences

- L'option C reste atteignable sans perte de données, grâce au journal.
- Si le Product Owner juge le journal superflu, il se retire sans autre effet : c'est alors l'option A.
- La suppression utilise `deleted_at` ; sa durée de conservation est ouverte (N-07).
- Restent ouverts : N-06 (rétroactivité, historique, reprise), Q-27 (catégorie archivée), Q-29 (budgets hebdomadaire et mensuel sur la même catégorie).
