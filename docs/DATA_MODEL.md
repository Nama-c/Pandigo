# Pandigo — Modèle de données

| Élément | Valeur |
|---|---|
| Version | 1.0 |
| Date | 15 novembre 2026 |
| Statut | **Accepté** le 15 novembre 2026 (`DECISIONS_LOG.md`, D-07) : ce document détaille les ADR 0001 à 0018 acceptés ; les points marqués **[O]** restent ouverts |
| Portée | Schéma SQLite version 1, règles de calcul, contenu de la sauvegarde |

Étiquettes : **[V]** décision produit validée · **[R]** recommandation technique · **[T]** détail technique à déterminer · **[O]** décision produit ouverte (voir `OPEN_PRODUCT_DECISIONS.md`).

Le choix de SQLite est validé **[V]**. La forme des tables ci-dessous est une recommandation **[R]** : elle traduit les règles validées, elle ne les remplace pas.

## 1. Conventions

| Sujet | Convention | Raison |
|---|---|---|
| Identifiants | UUID en texte | Uniques entre appareils, en vue de la synchronisation |
| Catégories prédéfinies | Identifiants fixes, identiques sur tous les appareils | Une sauvegarde restaurée ailleurs retrouve les mêmes catégories |
| Montants | Entier en **unités mineures** de la devise (`amount_minor`) | Aucun flottant ; pour XOF l'unité mineure est le franc |
| Devise | Code ISO 4217 sur chaque ligne portant un montant | Décision Q-03 **[V]** |
| Date d'opération | Jour civil local `AAAA-MM-JJ` (`occurred_on`) | Un budget hebdomadaire ne doit pas glisser avec le fuseau |
| Heure d'opération | Heure locale `HH:MM` (`occurred_time`) | Affichage et tri |
| Horodatages techniques | Millisecondes UTC (`created_at`, `updated_at`, `deleted_at`…) | Comparaison fiable, synchronisation |
| Booléens d'état | Date nullable plutôt que booléen (`archived_at`, `suspended_at`, `deleted_at`) | Garde la date de l'événement |
| Clés étrangères | Activées (`PRAGMA foreign_keys = ON`) | Intégrité |

## 2. Schéma

### 2.1 `categories`

| Colonne | Type | Contrainte | Description |
|---|---|---|---|
| `id` | TEXT | Clé primaire | UUID |
| `preset_key` | TEXT | Unique, nullable | Clé de référence d'une catégorie prédéfinie ; vide pour une personnalisée |
| `name` | TEXT | 1 à 24 caractères | Nom affiché **[V]** |
| `name_normalized` | TEXT | Non nul | Minuscules, sans accents, espaces réduits |
| `type` | TEXT | `expense` ou `income` | Immuable après création **[V]** |
| `icon_key` | TEXT | Parmi 22 | **[V]** |
| `color_key` | TEXT | Parmi 11 | Clé de palette, pas une couleur libre **[V]** |
| `is_favorite` | INTEGER | 0 ou 1 | Ordonne les sélecteurs **[V]** |
| `sort_order` | INTEGER | Non nul | Ordre de référence |
| `archived_at` | INTEGER | Nullable | Archivage **[V]** |
| `created_at`, `updated_at` | INTEGER | Non nuls | |

- Unicité **(type, name_normalized)**, archivées comprises **[V]**.
- Aucune suppression : pas de `deleted_at` **[V]**.
- « Personnalisée » se déduit de `preset_key` vide.

### 2.2 `transactions`

| Colonne | Type | Contrainte | Description |
|---|---|---|---|
| `id` | TEXT | Clé primaire | UUID |
| `type` | TEXT | `expense` ou `income` | **[V]** |
| `amount_minor` | INTEGER | > 0 | Le signe vient du type **[V]** |
| `currency_code` | TEXT | Non nul | Devise d'origine, jamais convertie **[V]** |
| `category_id` | TEXT | Clé étrangère, non nulle | Catégorie du même type **[V]** |
| `description` | TEXT | Nullable | Vide : l'affichage prend le nom de la catégorie **[V]** |
| `occurred_on` | TEXT | Non nul | Jour civil, passé ou futur **[V]** |
| `occurred_time` | TEXT | Non nul | Heure de création ; modifiable ou non **[O]** (Q-06) |
| `source` | TEXT | `manual`, `voice`, `notification`, `import` (version 2) | **[R]** |
| `created_at`, `updated_at` | INTEGER | Non nuls | |
| `deleted_at` | INTEGER | Nullable | Suppression logique **[V]** |
| `import_batch_id` | TEXT | Clé étrangère vers `import_batches`, nullable (version 2) | Lot d'import d'origine (ADR-0020) |

- **Cohérence de type** : un déclencheur SQL refuse une transaction dont le type diffère de celui de sa catégorie **[R]** ; le repository le vérifie aussi.
- **Limite de 9 chiffres** : règle de saisie **[V]**, vérifiée dans le domaine et non en base, car sa traduction en unités mineures dépend de N-02 **[O]**.
- Index : (`occurred_on`, `occurred_time`) sur les lignes actives ; (`category_id`, `occurred_on`) ; `deleted_at` sur les lignes supprimées ; `import_batch_id` sur les lignes importées (version 2).

### 2.2 bis `import_batches` (version 2, ADR-0020)

| Colonne | Type | Contrainte | Description |
|---|---|---|---|
| `id` | TEXT | Clé primaire | UUID |
| `file_name` | TEXT | Non vide | Nom du fichier importé, affiché dans la « Source » du détail |
| `format` | TEXT | `csv`, `xlsx`, `pdf` | |
| `created_at` | INTEGER | Non nul | Date de l'import |

Un lot n'est jamais supprimé : « Annuler cet import » met ses transactions à la corbeille (D-33).

### 2.3 `opening_balance_revisions`

| Colonne | Type | Contrainte | Description |
|---|---|---|---|
| `id` | TEXT | Clé primaire | UUID |
| `currency_code` | TEXT | Non nul | Devise du solde |
| `amount_minor` | INTEGER | Signé | Positif, nul ou négatif **[V]** |
| `created_at` | INTEGER | Non nul | Date de la saisie |
| `superseded_at` | INTEGER | Nullable | Renseigné quand une révision plus récente la remplace |

- Table **en ajout seul** : une modification insère une ligne et marque la précédente. C'est la traçabilité demandée **[V]**.
- Au plus une révision courante par devise (index unique partiel sur `currency_code` quand `superseded_at` est vide).
- Retirer le solde initial : marquer la révision courante sans en insérer de nouvelle.
- La sémantique vis-à-vis des transactions antérieures à la saisie reste ouverte **[O]** (N-08). La proposition retenue ici est la plus simple : le solde initial est un montant de départ sans date d'effet.

### 2.4 `budgets`

| Colonne | Type | Contrainte | Description |
|---|---|---|---|
| `id` | TEXT | Clé primaire | UUID |
| `category_id` | TEXT | Clé étrangère | Catégorie de dépense **[V]** |
| `period` | TEXT | `weekly` ou `monthly` | **[V]** |
| `limit_minor` | INTEGER | > 0 | **[V]** |
| `currency_code` | TEXT | Non nul | Devise du budget |
| `suspended_at` | INTEGER | Nullable | Suspension **[V]** |
| `created_at`, `updated_at` | INTEGER | Non nuls | |
| `deleted_at` | INTEGER | Nullable | Suppression **[V]** ; corbeille de 30 jours puis purge **[V]** (D-16) |

- Unicité **(category_id, period)** parmi les budgets non supprimés **[V]**.
- Un déclencheur refuse un budget sur une catégorie de revenu **[R]**.

### 2.5 `budget_revisions`

| Colonne | Type | Description |
|---|---|---|
| `id` | TEXT | UUID |
| `budget_id` | TEXT | Clé étrangère |
| `event` | TEXT | `created`, `limit_changed`, `suspended`, `resumed`, `deleted`, `restored` (sortie de corbeille, D-16) |
| `limit_minor` | INTEGER | Limite en vigueur après l'événement |
| `occurred_at` | INTEGER | Date de l'événement |

Journal en ajout seul, écrit par le repository, **lu par aucun écran en V1** **[R]**. Il conserve ce qu'aucune migration ne pourrait reconstituer si l'historique des périodes devient une exigence **[O]** (N-06). Elle est conservée dans le schéma version 1 (D-17).

### 2.6 `settings`

Table clé / valeur (`key`, `value`, `updated_at`).

| Clé | Valeurs | Sauvegardée |
|---|---|---|
| `onboarding_completed` | oui / non | Oui |
| `main_currency` | Code ISO ; XOF par défaut **[V]** | Oui |
| `theme_mode` | sombre / clair / système ; sombre par défaut **[V]** (D-19) | Oui |
| `budget_alerts_enabled` | oui par défaut **[V]** | Oui |
| `auto_lock_delay` | immédiat, 1, 5, 15 min, jamais ; défaut **[O]** (Q-18) | Non (lié à l'appareil) |
| `biometric_enabled` | oui / non | Non |
| `payment_detection_enabled` | non par défaut **[V]** | Non |
| `last_purge_on` | Jour de la dernière purge | Non |

Le hash du PIN, sa longueur, le compteur d'essais et la fin de blocage ne sont **pas** en base : ils sont dans le stockage sécurisé du système.

### 2.7 `payment_suggestions` (Android)

| Colonne | Type | Description |
|---|---|---|
| `id` | TEXT | UUID |
| `amount_minor`, `currency_code` | INTEGER, TEXT | Montant détecté |
| `source_package` | TEXT | Application d'origine |
| `detected_at` | INTEGER | Date de la notification |
| `status` | TEXT | `pending`, `accepted`, `ignored` |
| `transaction_id` | TEXT | Transaction créée après confirmation, nullable |

Le texte brut de la notification n'est pas conservé **[R]**. Le périmètre exact dépend de Q-24 **[O]**.

### 2.8 Mise en œuvre (schéma version 2)

Le schéma est écrit en SQL dans `lib/core/database/schema.drift` ; ses instantanés sont `drift_schemas/pandigo/drift_schema_v1.json` et `drift_schema_v2.json`. La migration 1 → 2 (`pandigo_database.dart`, étapes générées dans `pandigo_database.steps.dart`) crée `import_batches` et reconstruit `transactions` ; elle est testée avec données dans `test/core/database/migrations/`. Le fichier est copié avant toute migration et rétabli en cas d'échec (`migration_guard.dart`, ADR-0014). Compléments **[R]** à ce qui précède :

- tables `STRICT` : SQLite refuse une valeur du mauvais type (un montant en texte, par exemple) ;
- déclencheur refusant le changement de type d'une catégorie (type immuable **[V]**) ;
- `budget_revisions.budget_id` en `ON DELETE CASCADE` : le journal d'un budget disparaît avec lui à la purge de la corbeille (D-16) ;
- `payment_suggestions.transaction_id` en `ON DELETE SET NULL` : la purge d'une transaction détache sa suggestion ;
- les catégories prédéfinies ont pour identifiant l'UUID v5 de `https://pandigo.app/category/<clé>` (`lib/core/database/preset_categories.dart`) ;
- les déclencheurs lèvent des codes techniques (`transaction_category_type_mismatch`…), jamais affichés : les repositories vérifient les mêmes règles avant d'écrire.

## 3. Relations

```
categories 1 ──── n transactions
import_batches 1 ──── n transactions      (version 2, lignes importées)
categories 1 ──── n budgets 1 ──── n budget_revisions
transactions 0..1 ──── 0..1 payment_suggestions
opening_balance_revisions     (indépendante, une révision courante par devise)
settings                      (indépendante)
```

## 4. Prédicats et règles de calcul

Ces définitions sont implémentées **une seule fois** dans `core/database` et réutilisées partout.

| Prédicat | Définition |
|---|---|
| **Active** | `deleted_at` vide |
| **Réalisée** | Active et `occurred_on` ≤ jour courant |
| **Planifiée** | Active et `occurred_on` > jour courant |
| **En corbeille** | `deleted_at` renseigné depuis moins de 30 jours |
| **À purger** | `deleted_at` renseigné depuis plus de 30 jours |

| Indicateur | Règle | Source |
|---|---|---|
| Solde (par devise) | Solde initial courant + Σ revenus réalisés − Σ dépenses réalisées, toutes dates | **[V]** |
| Revenus, dépenses d'une période | Σ sur les transactions réalisées de la période, par devise | **[V]** |
| Dépensé d'un budget | Σ dépenses réalisées de la catégorie, dans la période courante, **dans la devise du budget** | **[V]** + **[R]** |
| Statut d'un budget | < 80 % dans la limite ; ≥ 80 % proche ; ≥ 100 % dépassé | **[V]** |
| Reste à dépenser | Σ limites − Σ dépensé, sur les budgets actifs **non suspendus** de la période | **[V]** + **[R]** |
| Semaine | Lundi à dimanche | **[V]** ; réglable ou non **[O]** (Q-14) |
| Mois | Mois civil | [INFÉRÉ] dans la spécification |
| Historique actif | Transactions réalisées, par jour décroissant puis heure décroissante | **[V]** |
| Opérations planifiées | Transactions planifiées, par date croissante | **[V]** ; écran **[O]** (N-05) |

Règles invariantes :

1. **Aucune addition entre devises.** Toute requête d'agrégation est groupée par `currency_code` **[V]**.
2. **Aucun agrégat stocké.** Tout est calculé à la lecture ; les volumes attendus (quelques milliers de lignes par an) le permettent.
3. **Le jour courant est un paramètre** des requêtes, fourni par l'horloge injectable.

## 5. Registre des devises

En code, pas en base **[R]** : code, nombre de décimales, libellé.

| Code | Décimales | Libellé |
|---|---|---|
| XOF | 0 | Franc CFA (BCEAO) — défaut **[V]** |
| XAF | 0 | Franc CFA (BEAC) |
| EUR | 2 | Euro |
| USD | 2 | Dollar américain |

Liste de la V1 : XOF, XAF, EUR, USD **[V]** (D-15). Ajouter une devise n'exige aucune migration.

## 6. Données de référence

Quatorze catégories prédéfinies **[V]**, insérées à la création de la base. Les clés sont celles du handoff (§7) ; l'icône et la couleur sont relevées dans le prototype. Entre parenthèses, l'identifiant utilisé par le prototype.

| Type | Clé | Nom | Icône | Couleur |
|---|---|---|---|---|
| Dépense | `food` (`alim`) | Alimentation | food | orange |
| Dépense | `transport` | Transport | car | blue |
| Dépense | `housing` (`logement`) | Logement | home | brown |
| Dépense | `health` (`sante`) | Santé | health | yellow |
| Dépense | `leisure` (`loisirs`) | Loisirs | ticket | pink |
| Dépense | `shopping` | Shopping | bag | violet |
| Dépense | `education` | Éducation | book | cyan |
| Dépense | `utilities` (`factures`) | Factures | bolt | teal |
| Dépense | `communication` (`comm`) | Communication | phone | slate |
| Revenu | `salary` (`salaire`) | Salaire | briefcase | green |
| Revenu | `freelance` | Freelance | laptop | indigo |
| Revenu | `business` | Commerce | store | teal |
| Revenu | `investments` (`invest`) | Investissements | trend | yellow |
| Revenu | `other_income` (`autre`) | Autres revenus | other | slate |

Le nom affiché d'une catégorie prédéfinie vient des fichiers de localisation, à partir de sa clé.

Les données d'exemple du prototype (22 transactions, Tontine, Sport, Voyage) sont des données de démonstration : elles ne sont jamais insérées.

## 7. Cycle de vie des données

| Entité | Création | Modification | Fin de vie |
|---|---|---|---|
| Transaction | Saisie manuelle, vocale confirmée, suggestion acceptée | Tous les champs sauf l'identifiant | Suppression logique, corbeille 30 jours, purge **[V]** |
| Catégorie | Référentiel ou création par l'utilisateur | Nom (personnalisée seulement), icône, couleur ; type immuable | Archivage réversible ; jamais supprimée **[V]** |
| Budget | E13, configuration | Limite ; suspension et reprise | Suppression avec confirmation **[V]** |
| Solde initial | Configuration ou paramètres | Nouvelle révision | Retrait par marquage de la révision |

Purge : exécutée après les migrations, au plus une fois par jour, dans une transaction SQL. Elle ne touche que les lignes « à purger » et consigne le nombre de lignes dans le journal de diagnostic.

## 8. Sauvegarde : correspondance avec le schéma

| Table | Dans la sauvegarde | Remarque |
|---|---|---|
| `categories` | Oui, en totalité | Archivées et favorites comprises |
| `transactions` | Oui, en totalité | Corbeille comprise, avec `deleted_at` |
| `import_batches` | Oui | Version 2 ; source des transactions importées |
| `opening_balance_revisions` | Oui | Historique complet |
| `budgets`, `budget_revisions` | Oui | |
| `settings` | Partiellement | Voir la colonne « Sauvegardée » du §2.6 |
| `payment_suggestions` | Non | État transitoire lié à l'appareil |
| Stockage sécurisé | Non | Le PIN reste propre à l'appareil **[V]** |

La charge utile porte la version de schéma et le nombre de lignes par table, vérifié après import. Le format du fichier et sa cryptographie sont décrits dans `ARCHITECTURE.md` §13 et ADR-0013.

## 9. Préparation à la synchronisation

Présent en V1 : UUID, `created_at`, `updated_at`, suppression logique sur les transactions et les budgets, journaux en ajout seul.

Absent en V1, volontairement : identifiant d'appareil, numéro de version par ligne, file de modifications, table de conflits. Ces éléments s'ajouteront par migration le jour où la synchronisation sera conçue.

## 10. Points du modèle qui dépendent d'une décision ouverte

| Point | Décision attendue | Effet sur le schéma |
|---|---|---|
| Décimales à la saisie (EUR, USD) | N-02 | Aucun : le stockage en unités mineures les accepte déjà |
| Budgets après changement de devise | N-03 | Aucun ou une règle de requête |
| Historique des périodes de budget | N-06 | Aucun : `budget_revisions` est conservée (D-17) |
| Corbeille des budgets | N-07 | Tranchée (D-16) : `deleted_at` existe, purge à 30 jours |
| Date d'effet du solde initial | N-08 | Une colonne à ajouter si une date d'effet est retenue |
| Heure modifiable | Q-06 | Aucun |
| Détection des doublons | Q-07 | Éventuellement un index ou une empreinte |
| Début de semaine réglable | Q-14 | Une clé de réglage |
| Favorites modifiables | Q-15 | Aucun |

## 11. Écarts avec le schéma proposé par le handoff

Le handoff (`docs/HANDOFF.md` §7) propose un schéma SQL, classé comme proposition non validée par la spécification. Le présent modèle en reprend la structure générale (UUID, `updated_at`, `archived_at`, clé de couleur, unicité par type et nom normalisé, table de réglages, texte brut des notifications non conservé). Il s'en écarte sur les points suivants.

| Sujet | Handoff | Ce modèle | Raison |
|---|---|---|---|
| Signe du montant | `amount` signé : négatif = dépense | `amount_minor` positif et colonne `type` | Règle validée « montant > 0, le signe vient du type » ; permet le déclencheur de cohérence avec la catégorie |
| Unité du montant | Unité de la devise | Unités mineures | EUR et USD ont des centimes ; identique pour XOF |
| Date de l'opération | `occurred_at` en millisecondes | `occurred_on` (jour civil) et `occurred_time` | Périodes de budget stables ; opérations planifiées déduites du jour (ADR-0008) |
| Suppression | `deleted_at` réservé, sans usage | Suppression logique active, corbeille de 30 jours, purge | Décision validée |
| Solde initial | Absent | `opening_balance_revisions` | Décision validée |
| Budgets | Ni suspension ni suppression | `suspended_at`, `deleted_at`, `budget_revisions` | Décision validée ; l'unicité (catégorie, période) devient partielle |
| Catégorie personnalisée | Colonne `is_custom` | Déduit de `preset_key` vide | Une information, un seul endroit |
| Favorite | `is_preferred` | `is_favorite` | Même sens |
| Clé prédéfinie | `builtin_key` | `preset_key` | Même sens ; les valeurs du handoff sont reprises |
| Réglages du code | `pin_enabled`, `pin_length` dans `settings` | Stockage sécurisé | Rien de ce qui touche au code n'entre dans la sauvegarde |
| Suggestions Android | `detected_payments`, statut `dismissed` | `payment_suggestions`, statut `ignored`, avec devise | Vocabulaire de l'interface (« Ignorer ») ; devise par ligne |
