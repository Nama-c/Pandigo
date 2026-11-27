# Pandigo — Décisions d'architecture (ADR)

Chaque ADR décrit le contexte, le problème, les options étudiées, la décision proposée, ses conséquences et son statut.

**Statuts** : *proposé* (en attente du Product Owner), *accepté*, *rejeté*. Les 18 ADR ont été **acceptés** par le Product Owner le 15 novembre 2026. Un ADR accepté n'est plus modifié : une décision qui change fait l'objet d'un nouvel ADR qui remplace l'ancien.

Un ADR traduit des exigences produit en choix techniques. Il ne crée jamais d'exigence produit : les décisions validées y sont citées comme contexte, marquées **[V]**.

| # | Titre | Statut |
|---|---|---|
| [0001](0001-architecture-en-couches.md) | Architecture en couches, organisée par fonctionnalité | Accepté |
| [0002](0002-gestion-etat-riverpod.md) | Gestion de l'état et injection avec Riverpod | Accepté |
| [0003](0003-navigation-et-verrouillage.md) | Navigation avec go_router, verrouillage en surcouche | Accepté |
| [0004](0004-persistance-drift-sqlite.md) | Persistance avec Drift sur SQLite, préférences en base | Accepté |
| [0005](0005-identifiants-et-horodatages.md) | Identifiants UUID et horodatages | Accepté |
| [0006](0006-suppression-logique-et-purge.md) | Suppression logique, corbeille de 30 jours et purge | Accepté |
| [0007](0007-montants-et-devises.md) | Montants en unités mineures, devise par ligne | Accepté |
| [0008](0008-dates-et-operations-planifiees.md) | Jour civil local et opérations planifiées déduites de la date | Accepté |
| [0009](0009-solde-initial.md) | Solde initial dans une table de révisions | Accepté |
| [0010](0010-budgets.md) | Budgets : consommation calculée et journal des révisions | Accepté |
| [0011](0011-saisie-vocale.md) | Saisie vocale : reconnaissance locale et parseur séparés | Accepté |
| [0012](0012-securite-pin-biometrie.md) | PIN, biométrie et stockage des secrets | Accepté |
| [0013](0013-sauvegarde-chiffree.md) | Sauvegarde chiffrée et restauration par remplacement | Accepté |
| [0014](0014-migrations.md) | Migrations du schéma et du format de sauvegarde | Accepté |
| [0015](0015-erreurs-et-diagnostics.md) | Gestion des erreurs et diagnostics locaux | Accepté |
| [0016](0016-design-system-maison.md) | Design system maison et graphiques dessinés | Accepté |
| [0017](0017-versions-minimales.md) | Versions minimales d'iOS, d'Android et de Flutter | Accepté |
| [0018](0018-git-flow-et-ressources.md) | Git Flow, fichiers de dépôt et ressources volumineuses | Accepté |
| [0019](0019-fournisseurs-riverpod-dans-le-domaine.md) | Fournisseurs des repositories déclarés dans le domaine | Accepté (17/11/2026) |
| [0020](0020-import-de-fichiers.md) | Import de transactions depuis un fichier (CSV, Excel, PDF) | Accepté (17/11/2026) |
