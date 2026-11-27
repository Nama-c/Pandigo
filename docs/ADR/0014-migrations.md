# ADR-0014 — Migrations du schéma et du format de sauvegarde

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Les données n'existent que sur l'appareil **[V]** : une migration ratée est une perte de données. La sauvegarde est versionnée **[V]** et doit rester restaurable après des mises à jour de l'application. La corbeille contient des lignes supprimées logiquement (ADR-0006).

## Problème

Comment faire évoluer le schéma et le format de sauvegarde sans risque pour les données, y compris pour un utilisateur qui saute plusieurs versions ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Migrations pas à pas, instantané de schéma par version, test de migration depuis chaque version, copie du fichier avant migration | Chaque chemin de mise à jour est vérifié ; retour arrière possible | Discipline à chaque changement de schéma |
| B. Migrations écrites à la main, sans instantané ni test | Rapide | Erreurs découvertes chez l'utilisateur |
| C. Recréation de la base à chaque changement | Trivial | Détruit les données : exclu |

## Décision proposée

Option A.

**Schéma**
- Un numéro de version unique ; une étape par version ; jamais de suppression de données dans une migration.
- Un instantané dans `drift_schemas/` et un test de migration pour chaque version.
- Copie du fichier de base avant migration ; en cas d'échec, la copie est rétablie et l'utilisateur voit un écran d'erreur avec export du diagnostic.
- Ordre au démarrage : migrations, purge de la corbeille, puis interface.

**Sauvegarde**
- Version de format (conteneur et cryptographie) distincte de la version de schéma (données).
- Toute migration qui touche une table sauvegardée est livrée avec la fonction qui met à niveau la charge utile de la version précédente, et son test.
- Une sauvegarde dont le format ou le schéma est plus récent que l'application est refusée, avec un message invitant à mettre à jour Pandigo.

## Conséquences

- Les lignes de la corbeille sont migrées comme les autres.
- La liste de contrôle d'une étape d'implémentation inclut ces livrables.
- Un fichier de sauvegarde de chaque version est conservé dans les données de test, pour vérifier la restauration des anciens formats.
