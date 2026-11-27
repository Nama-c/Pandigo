# ADR-0006 — Suppression logique, corbeille de 30 jours et purge

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : suppression manuelle avec confirmation ; suppression logique ; une transaction supprimée disparaît aussitôt des calculs, budgets, statistiques et historiques actifs ; elle est restaurable pendant 30 jours ; ensuite, purge définitive selon une stratégie documentée ; aucune suppression automatique de transaction active. Le Product Owner demande de préciser les conséquences sur les sauvegardes, les restaurations et les migrations.

## Problème

Comment garantir qu'aucun calcul ne lit une ligne supprimée, quand et comment purger, et que deviennent les lignes supprimées dans une sauvegarde ?

## Options étudiées

**Exclusion des calculs**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Colonne `deleted_at` et prédicat « active » unique, imposé par la couche d'accès | Une seule table ; restauration triviale | Tout accès doit passer par le prédicat |
| B. Déplacement dans une table « corbeille » | Les requêtes actives ne voient jamais la corbeille | Double schéma, double migration |

**Déclenchement de la purge**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Au démarrage et au retour au premier plan, une fois par jour au plus | Aucune tâche de fond, aucune permission | Purge retardée si l'application n'est pas ouverte, sans conséquence |
| Y. Tâche planifiée en arrière-plan | Ponctuelle | Dépendance et contraintes système pour un bénéfice nul |

**Corbeille dans la sauvegarde**

| Option | Avantages | Inconvénients |
|---|---|---|
| 1. Incluse, avec les dates de suppression | Restauration fidèle ; la règle des 30 jours continue de s'appliquer | Une transaction supprimée figure encore dans le fichier pendant 30 jours |
| 2. Exclue | Fichier limité aux données actives | Une restauration fait perdre le droit de restaurer une suppression récente |

## Décision proposée

Options A, X et 1.

| Sujet | Règle |
|---|---|
| Purge | Suppression physique des lignes dont `deleted_at` a plus de 30 jours, dans une transaction SQL, consignée dans le journal |
| Ordre | Jamais avant la fin des migrations |
| Sauvegarde | Contient la corbeille |
| Restauration | Remplace aussi la corbeille locale ; la purge s'exécute ensuite |
| Migrations | Les lignes supprimées sont migrées comme les autres |
| Export CSV | Exclut la corbeille |
| Horloge | La purge se fie à l'horloge de l'appareil ; une horloge avancée purge plus tôt |

## Conséquences

- Un test vérifie qu'aucune requête d'agrégation ne lit une ligne supprimée.
- La purge ne peut jamais atteindre une transaction active : elle ne lit que les lignes marquées.
- La durée de conservation devra être revue à la conception de la synchronisation : une purge physique efface l'information de suppression.
- Restent ouverts (N-07) : l'écran de corbeille, l'application aux budgets, et la confirmation par le Product Owner de l'option 1.
