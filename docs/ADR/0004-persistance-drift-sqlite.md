# ADR-0004 — Persistance avec Drift sur SQLite, préférences en base

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

SQLite est la base locale de la V1 **[V]**. Toutes les données restent sur l'appareil **[V]**. Le schéma évoluera et aucune donnée ne doit être perdue lors d'une mise à jour. La sauvegarde doit couvrir les préférences **[V]**.

## Problème

Quelle couche d'accès à SQLite, et où ranger les préférences ?

## Options étudiées

**Accès à SQLite**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Drift | Requêtes typées ; flux réactifs ; instantanés de schéma et tests de migration ; base en mémoire pour les tests | Génération de code |
| B. `sqflite` | Simple, répandu | SQL en chaînes ; pas de flux ; migrations non testables simplement |
| C. Isar, Hive, ObjectBox | Rapides | Ne sont pas SQLite : contraire à l'exigence |

**Préférences**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Table `settings` en base | Source unique ; incluse dans la sauvegarde ; écrite dans les mêmes transactions | Lecture asynchrone au démarrage |
| Y. `shared_preferences` | Lecture simple | Seconde source de vérité à sauvegarder et à restaurer à part |

## Décision proposée

Options A et X. Le moteur SQLite est celui du paquet `sqlite3`, embarqué par `drift_flutter` : il est identique sur tous les appareils. Les secrets ne sont pas en base (ADR-0012).

## Conséquences

- `sqlite3_flutter_libs` est en fin de vie : on ne dépend que de `drift_flutter`.
- Les fichiers générés par Drift sont versionnés.
- Clés étrangères activées ; déclencheurs pour la cohérence de type entre transaction, catégorie et budget.
- Le chiffrement de la base (SQLCipher) n'est pas retenu en V1 ; il reste possible par migration.
