# Pandigo — Décisions d'architecture (ADR)

Chaque ADR décrit le contexte, le problème, les options étudiées, la décision proposée, ses conséquences et son statut.

**Statuts** : *proposé* (en attente du Product Owner), *accepté*, *rejeté*. Au 15 novembre 2026, tous les ADR sont **proposés**. Un ADR accepté n'est plus modifié : une décision qui change fait l'objet d'un nouvel ADR qui remplace l'ancien.

Un ADR traduit des exigences produit en choix techniques. Il ne crée jamais d'exigence produit : les décisions validées y sont citées comme contexte, marquées **[V]**.

| # | Titre | Statut |
|---|---|---|
| [0001](0001-architecture-en-couches.md) | Architecture en couches, organisée par fonctionnalité | Proposé |
| [0002](0002-gestion-etat-riverpod.md) | Gestion de l'état et injection avec Riverpod | Proposé |
| [0003](0003-navigation-et-verrouillage.md) | Navigation avec go_router, verrouillage en surcouche | Proposé |
| [0004](0004-persistance-drift-sqlite.md) | Persistance avec Drift sur SQLite, préférences en base | Proposé |
| [0005](0005-identifiants-et-horodatages.md) | Identifiants UUID et horodatages | Proposé |
| [0006](0006-suppression-logique-et-purge.md) | Suppression logique, corbeille de 30 jours et purge | Proposé |
| [0007](0007-montants-et-devises.md) | Montants en unités mineures, devise par ligne | Proposé |
| [0008](0008-dates-et-operations-planifiees.md) | Jour civil local et opérations planifiées déduites de la date | Proposé |
| [0009](0009-solde-initial.md) | Solde initial dans une table de révisions | Proposé |
| [0010](0010-budgets.md) | Budgets : consommation calculée et journal des révisions | Proposé |
| [0011](0011-saisie-vocale.md) | Saisie vocale : reconnaissance locale et parseur séparés | Proposé |
| [0012](0012-securite-pin-biometrie.md) | PIN, biométrie et stockage des secrets | Proposé |
| [0013](0013-sauvegarde-chiffree.md) | Sauvegarde chiffrée et restauration par remplacement | Proposé |
| [0014](0014-migrations.md) | Migrations du schéma et du format de sauvegarde | Proposé |
| [0015](0015-erreurs-et-diagnostics.md) | Gestion des erreurs et diagnostics locaux | Proposé |
| [0016](0016-design-system-maison.md) | Design system maison et graphiques dessinés | Proposé |
| [0017](0017-versions-minimales.md) | Versions minimales d'iOS, d'Android et de Flutter | Proposé |
| [0018](0018-git-flow-et-ressources.md) | Git Flow, fichiers de dépôt et ressources volumineuses | Proposé |
