# Pandigo — Architecture logicielle

| Élément | Valeur |
|---|---|
| Version | 1.0 |
| Date | 15 novembre 2026 |
| Statut | **Accepté** le 15 novembre 2026 (`DECISIONS_LOG.md`, D-07) : ce document détaille les ADR 0001 à 0018 acceptés ; les points marqués **[O]** restent ouverts |
| Sources | Cahier des charges consolidé v1.1, décisions produit v1.2 du 15 novembre 2026, ressources de `design/`, canevas Claude Design (17 planches en source), `HANDOFF.md` (propositions de conception, en partie périmées) |
| Documents liés | `DATA_MODEL.md`, `TECH_STACK.md`, `IMPLEMENTATION_PLAN.md`, `OPEN_PRODUCT_DECISIONS.md`, `DECISIONS_LOG.md`, `ADR/` |

## 0. Conventions de lecture

Chaque affirmation porte l'une de ces étiquettes :

- **[V]** décision produit validée (cahier des charges v1.1 ou décisions v1.2) ;
- **[R]** recommandation architecturale ou technique, acceptée avec les ADR (D-01, D-07) ;
- **[T]** détail technique restant à déterminer (mesure, essai sur appareil) ;
- **[O]** décision produit encore ouverte, recensée dans `OPEN_PRODUCT_DECISIONS.md`.

Une recommandation **[R]** n'est jamais une exigence produit. Lorsqu'une règle produit manque, l'architecture prévoit l'emplacement de la règle sans la choisir.

## 1. Principes directeurs

1. **Application mobile locale d'abord.** Pas de serveur, pas de compte, pas de réseau requis **[V]**. L'architecture reste celle d'une application : un seul package Flutter, trois couches, aucune infrastructure de synchronisation en V1.
2. **Le domaine est du Dart pur.** Les règles métier (budgets, périodes, solde, parseur vocal, devises) ne dépendent ni de Flutter ni de SQLite. Elles sont testables sans appareil.
3. **Une seule écriture, des lectures réactives.** Toute modification passe par un repository ; les écrans s'abonnent à des flux et se mettent à jour seuls.
4. **Les règles transverses sont appliquées à un seul endroit.** « Active », « réalisée », « même devise » sont des prédicats définis une fois (voir `DATA_MODEL.md` §4) et réutilisés par toutes les requêtes.
5. **Tout ce qui dépend de l'appareil est derrière une interface** : horloge, reconnaissance vocale, biométrie, stockage des secrets, fichiers. Cela sert les tests et les évolutions (prestataire vocal cloud, synchronisation).
6. **Préparer sans construire.** La synchronisation et l'assistant IA sont rendus possibles par des identifiants globaux, des horodatages et des interfaces ; rien d'autre n'est ajouté pour eux en V1.

## 2. Vue d'ensemble des couches

```
┌────────────────────────────────────────────────────────────────────┐
│ PRÉSENTATION                                                        │
│  écrans · composants Pdg* · contrôleurs Riverpod (état d'écran,     │
│  formulaires, machine d'états vocale) · routeur · surcouche verrou  │
└───────────────┬────────────────────────────────────────────────────┘
                │ appelle des cas d'usage        ▲ flux (Stream) réactifs
                │ et des repositories            │
┌───────────────▼────────────────────────────────┴───────────────────┐
│ DOMAINE (Dart pur)                                                  │
│  entités : Transaction, Category, Budget, Money, OpeningBalance     │
│  règles  : statut de budget, périodes, solde, anti-doublon,         │
│            réalisé/planifié, politique d'essais du PIN              │
│  parseur vocal · machine d'états vocale · codec de sauvegarde       │
│  interfaces : *Repository, SpeechRecognizer, BiometricAuth,         │
│               SecretStore, FileGateway, Clock, DiagnosticsLog       │
└───────────────▲────────────────────────────────────────────────────┘
                │ implémente
┌───────────────┴────────────────────────────────────────────────────┐
│ DONNÉES ET PLATEFORME                                               │
│  Drift / SQLite (tables, DAO, migrations) · stockage sécurisé       │
│  adaptateurs : speech_to_text, local_auth, fichiers et partage,     │
│  service Android de notifications · journal local                   │
└────────────────────────────────────────────────────────────────────┘
```

### Règles de dépendance **[R]**

| Règle | Détail |
|---|---|
| Sens unique | Présentation → Domaine ← Données. Le domaine n'importe ni Flutter, ni Drift, ni aucun plugin. |
| Entre fonctionnalités | Une fonctionnalité peut importer le **domaine** d'une autre, jamais sa présentation ni ses données. |
| `core/` | N'importe aucune fonctionnalité. |
| Écritures | Seuls les repositories écrivent en base. Aucun écran n'appelle un DAO. |
| Contrôle | Un test d'architecture vérifie ces règles sur les imports (voir §14). |

Les cas d'usage ne sont créés que lorsqu'il y a une règle à porter (enregistrer une transaction et calculer l'impact budget, restaurer une sauvegarde, purger la corbeille). Une simple lecture passe directement par le repository.

## 3. Structure du projet

```
lib/
  main.dart
  app/
    bootstrap.dart            initialisation (base, journal, purge, lecture des réglages)
    app.dart                  MaterialApp conteneur, thème, localisation
    router/                   routes, redirections, transitions
    lock/                     surcouche de verrouillage, écoute du cycle de vie
  core/
    theme/                    tokens, PdgColors, PdgTextStyles, palette de catégories
    widgets/                  composants Pdg* (inventaire §8.6 de la spécification)
    database/                 base Drift, tables, DAO, migrations, prédicats communs
    money/                    Money, registre des devises, formatage des montants
    time/                     Clock, jour courant, calcul des périodes
    error/                    Failure, Result, journal de diagnostic
    l10n/                     fichiers ARB (français)
  features/
    onboarding/               splash, présentation, configuration
    transactions/             domain/ data/ presentation/
    categories/               domain/ data/ presentation/
    budgets/                  domain/ data/ presentation/
    balance/                  solde et solde initial (domain/ data/)
    dashboard/                presentation/ + requêtes d'agrégation
    statistics/               presentation/ + requêtes d'agrégation
    voice_entry/              domain/ data/ presentation/
    security/                 domain/ data/ presentation/
    settings/                 domain/ data/ presentation/
    data_portability/         export CSV, sauvegarde, restauration, diagnostics
    payment_detection/        Android uniquement
assets/
  fonts/  brand/  icons/
test/                         miroir de lib/
integration_test/             parcours A à J
drift_schemas/                instantané du schéma par version
tool/                         génération des tokens, script de vérification
docs/                         cahier des charges, architecture, ADR
android/  ios/
```

## 4. Responsabilités et frontières des modules

| Module | Responsabilité | Ne fait pas |
|---|---|---|
| `core/database` | Schéma unique, migrations, DAO, prédicats « active / réalisée » | Aucune règle métier |
| `core/money` | Type `Money` (montant en unités mineures + devise), registre des devises, formatage | Aucune conversion **[V]** |
| `core/time` | Horloge injectable, jour civil courant, périodes hebdomadaires et mensuelles | — |
| `transactions` | Créer, modifier, supprimer (corbeille), restaurer, historique, recherche, filtres, liste des opérations planifiées | Calcul des budgets |
| `categories` | Référentiel prédéfini, catégories personnalisées, archivage, restauration, anti-doublon, favorites | Suppression (interdite **[V]**) |
| `budgets` | Créer, modifier, suspendre, reprendre, supprimer ; consommation, statut, impact d'une saisie | Blocage d'une saisie (interdit **[V]**) |
| `balance` | Solde par devise, révisions du solde initial | Revenus et dépenses ordinaires |
| `dashboard`, `statistics` | Lecture seule : agrégats et comparaisons | Aucune écriture, aucune donnée propre |
| `voice_entry` | Contrat de reconnaissance, parseur déterministe, machine d'états, écran de vérification | Enregistrement direct : il passe par `transactions` |
| `security` | PIN, biométrie, délai de verrouillage, essais et blocage, récupération par l'appareil | Chiffrement des données **[V]** |
| `settings` | Lecture et écriture des préférences, changement de devise principale | — |
| `data_portability` | CSV, sauvegarde chiffrée, restauration par remplacement, export du diagnostic | Sauvegarde cloud (reportée **[V]**) |
| `payment_detection` | Service natif Android, file de suggestions à confirmer | Enregistrement sans confirmation (interdit **[V]**) |

## 5. Gestion de l'état **[R]**

Riverpod est proposé (ADR-0002).

- **Lecture** : chaque repository expose des flux issus de Drift. Un fournisseur de flux par besoin d'écran (historique filtré, budgets d'une période, solde). Une écriture en base réémet automatiquement les flux concernés.
- **État d'écran** : un contrôleur par formulaire ou par parcours (formulaire de transaction, éditeur de catégorie, saisie du PIN). L'état est immuable et décrit par des classes scellées.
- **Jour courant** : un fournisseur `today` réémet au changement de jour et au retour au premier plan. Tous les agrégats en dépendent, ce qui fait basculer une opération planifiée en opération réalisée sans traitement de fond (§9).
- **Injection** : les interfaces du domaine sont fournies par Riverpod et remplacées dans les tests. Leurs fournisseurs sont déclarés dans le domaine et branchés au démarrage (ADR-0019).
- **Pas d'état global mutable** en dehors des fournisseurs.

## 6. Navigation **[R]**

`go_router` est proposé (ADR-0003).

| Élément | Traitement |
|---|---|
| Quatre onglets (E05, E06, E12, E14) | Coquille à branches, chaque onglet garde sa pile |
| Pages poussées (E07, E15, E16, E19) | Routes au-dessus de la coquille, transition unique 280 ms |
| Feuilles plein écran (E09, E10, E13, E17, E20, E21, E24) | Routes modales, transition 340 ms |
| Feuilles du bas (E08, E11, E18, E22, E23) | Route modale maison (fond assombri, poignée) |
| Démarrage | Redirection : première utilisation → présentation ; sinon accueil |
| Verrouillage (E04) | **Surcouche au-dessus du routeur**, pas une route : la pile est conservée et le contenu masqué |
| Retour après saisie | La feuille renvoie un résultat ; l'écran d'origine affiche le toast |

Les transitions sont identiques sur iOS et Android **[V]**.

## 7. Persistance et fonctionnement hors ligne

- SQLite est la base locale **[V]**, pilotée par Drift **[R]** (ADR-0004). Le schéma complet est dans `DATA_MODEL.md`.
- Les préférences sont dans une table `settings` **[R]** : une seule source, incluse dans la sauvegarde.
- Les secrets (hash du PIN, compteur d'essais) sont dans le stockage sécurisé du système **[R]**, jamais en SQLite.
- L'historique est chargé par pages (50 lignes, comme le propose le handoff) **[R]** : la liste reste fluide quel que soit le volume.
- Aucune fonction ne dépend du réseau **[V]**. La seule exception possible est la reconnaissance vocale de certains appareils, traitée au §11.
- **Préparation à la synchronisation [V comme contrainte]** : identifiants UUID, `created_at`, `updated_at`, suppression logique. Aucune file d'envoi, aucun identifiant d'appareil en V1.
- **Sauvegardes du système [V]** : la sauvegarde automatique d'Android et la sauvegarde iCloud copient par défaut les fichiers de l'application hors de l'appareil. Décision du 15 novembre 2026 (D-04, N-11 tranchée) : les données de Pandigo en sont exclues (Android : `allowBackup` et règles d'extraction des données ; iOS : exclusion des données sensibles des sauvegardes iCloud). La sauvegarde chiffrée de Pandigo est la méthode de sauvegarde de référence.

## 8. Transactions multidevises

Décision **[V]** : chaque transaction conserve son montant et sa devise d'origine ; aucune conversion ; changer la devise principale ne modifie rien dans l'historique.

Conséquences d'architecture **[R]** (ADR-0007) :

1. **Type `Money`** : montant entier en unités mineures + code devise. Additionner deux `Money` de devises différentes est une erreur de programmation détectée par le type, pas un résultat silencieux.
2. **Registre des devises en code** : code ISO, nombre de décimales, libellé. XOF et XAF ont 0 décimale, EUR et USD en ont 2.
3. **Toute agrégation est groupée par devise.** Les requêtes renvoient un total par devise ; l'écran choisit quoi montrer.
4. **La devise principale** est un réglage : elle sert de devise par défaut des nouvelles saisies et de devise affichée par les indicateurs.
5. **Budgets et solde initial portent leur devise.** La consommation d'un budget ne compte que les dépenses de la même devise.

Restent ouverts **[O]** : l'affichage des indicateurs quand plusieurs devises coexistent (N-01), la saisie des décimales pour EUR et USD alors que le pavé n'a pas de séparateur (N-02), le devenir des budgets après un changement de devise (N-03).

## 9. Transactions futures

Décision **[V]** : une transaction datée dans le futur n'est pas une opération réalisée ; elle est consultable à part comme opération planifiée et ne fausse ni les budgets ni les statistiques. Ce ne sont pas des transactions récurrentes.

Conséquences **[R]** (ADR-0008) :

- **Aucune colonne de statut.** « Planifiée » se déduit de la date : `occurred_on` postérieure au jour courant. « Réalisée » : `occurred_on` antérieure ou égale au jour courant.
- **Bascule automatique** : le jour venu, l'opération devient réalisée sans traitement de fond, puisque toutes les requêtes prennent le jour courant en paramètre.
- **Granularité au jour** : une opération datée d'aujourd'hui est réalisée, quelle que soit son heure.
- **Périmètre** : solde, tableau de bord, budgets, statistiques et historique actif ne lisent que les opérations réalisées. Une liste distincte lit les opérations planifiées.
- **Aucun champ de récurrence** n'est ajouté.

Restent ouverts **[O]** (N-05) : l'écran des opérations planifiées, l'aperçu budget d'une dépense future, une éventuelle confirmation à l'échéance.

## 10. Solde initial, suppression logique, budgets

### 10.1 Solde initial et ajustements

Décision **[V]** : facultatif, positif, nul ou négatif, représenté par une opération distincte, compté dans le solde, jamais dans les revenus ou dépenses ; toute modification est traçable.

Conséquences **[R]** (ADR-0009) :

- Table dédiée `opening_balance_revisions`, **en ajout seul**. Modifier le solde initial ajoute une révision et marque la précédente comme remplacée : l'historique des valeurs est conservé.
- Le solde initial n'est pas dans la table des transactions : aucune requête de revenus ou de statistiques ne peut le compter par erreur.
- Solde affiché = solde initial courant + revenus réalisés − dépenses réalisées, **par devise**.

### 10.2 Suppression logique et purge à 30 jours

Décision **[V]** : confirmation obligatoire, suppression logique, disparition immédiate des calculs et de l'historique actif, restauration possible pendant 30 jours, purge définitive ensuite.

Conséquences **[R]** (ADR-0006) :

| Sujet | Règle proposée |
|---|---|
| Marquage | `deleted_at` renseigné ; la ligne reste en base |
| Calculs | Toutes les requêtes passent par le prédicat « active » (`deleted_at` vide) |
| Corbeille | Liste des transactions supprimées depuis moins de 30 jours, avec restauration |
| Purge | Au démarrage et au retour au premier plan, au plus une fois par jour : suppression physique des lignes dont `deleted_at` a plus de 30 jours, dans une transaction SQL, tracée dans le journal |
| Horloge | La purge se fie à l'horloge de l'appareil. Une horloge avancée purge plus tôt ; c'est accepté et documenté |
| Sauvegarde | La sauvegarde **inclut** la corbeille, avec les dates de suppression : une restauration rétablit l'état exact |
| Restauration | Elle remplace aussi la corbeille locale. La purge s'exécute ensuite : une sauvegarde ancienne perd ses éléments de plus de 30 jours |
| Migrations | Les lignes supprimées sont migrées comme les autres. La purge ne s'exécute jamais avant la fin des migrations |
| Export CSV | Exclut la corbeille |
| Synchronisation future | Une suppression physique efface l'information de suppression. La durée de conservation devra être revue le jour où la synchronisation sera conçue |

La même politique s'applique aux budgets supprimés **[V]** (D-16). Reste ouvert **[O]** (N-07) : l'écran de corbeille.

### 10.3 Cycle de vie des budgets

Décision **[V]** : créer, modifier, suspendre, supprimer. Les effets rétroactifs, l'historique des périodes et la reprise restent à préciser.

Conséquences **[R]** (ADR-0010) :

- La consommation est **calculée** à partir des transactions réalisées de la période ; aucune période n'est stockée.
- `suspended_at` porte l'état suspendu. Un budget suspendu sort du reste à dépenser, des alertes et des aperçus.
- Un journal `budget_revisions` en ajout seul enregistre création, changement de limite, suspension, reprise et suppression. Il n'est lu par aucun écran en V1 ; il évite de perdre une information qu'aucune migration ne pourrait reconstituer si l'historique des périodes devient une exigence.
- Tant que la règle de rétroactivité n'est pas tranchée **[O]** (N-06), l'affichage applique la limite courante à la période courante et **aucun écran ne présente de période passée**.

## 11. Saisie vocale

Décisions **[V]** : reconnaissance locale prioritaire ; aucun prestataire cloud en V1 ; point d'extension pour plus tard ; audio non conservé ; confirmation obligatoire ; clarification plutôt qu'invention ; saisie manuelle toujours disponible ; reconnaissance et analyse séparées.

```
micro ──► SpeechRecognizer (interface) ──► texte partiel / final, niveau sonore
              │
              ├─ OnDeviceSpeechRecognizer   (V1, moteur du système en mode local)
              └─ (extension) CloudSpeechRecognizer + consentement   (non livré en V1)

texte ──► TransactionParser (Dart pur) ──► brouillon | demande de précision | échec
brouillon ──► écran de vérification ──► confirmation ──► transactions (source « voix »)
```

Conséquences **[R]** (ADR-0011) :

- **`SpeechRecognizer`** expose : disponibilité, démarrage, arrêt, flux de résultats partiels et de niveau sonore. Il ne sait rien des transactions.
- **`TransactionParser`** reçoit le texte, les catégories actives, la devise principale et l'horloge. Il ne sait rien du micro. Ses règles sont celles du §4.5 de la spécification ; ses listes de mots-clés sont des données, pas du code **[O]** (Q-23).
- **Disponibilité** : « Dicter » n'est proposé que si la reconnaissance locale du français est disponible sur l'appareil. Sinon l'entrée est absente et la saisie manuelle reste.
- **Audio** : l'application ne reçoit que du texte ; aucun fichier audio n'est créé. La transcription n'est pas enregistrée ; seule la transaction confirmée l'est.
- **Machine d'états** (prêt, écoute, terminé, analyse, précision, erreur, vérification) : classe Dart pure, testée sans interface.
- **Point d'extension** : une seconde implémentation de `SpeechRecognizer` et un réglage de consentement. Rien n'est livré en V1.

Constat vérifié dans le code du plugin `speech_to_text` 7.5.0 : sur Android, la reconnaissance strictement locale n'existe qu'à partir d'Android 12 (API 31). En dessous, le système accepte seulement une préférence pour le hors ligne, sans garantie. Conséquence et options en N-09 **[O]**.

## 12. Sécurité : PIN, biométrie, verrouillage

Décisions **[V]** : PIN et biométrie facultatifs ; la biométrie exige un PIN ; le PIN verrouille l'interface et n'est pas un chiffrement ; PIN oublié → authentification par l'appareil puis nouveau PIN.

Conséquences **[R]** (ADR-0012) :

| Sujet | Proposition |
|---|---|
| Stockage du PIN | Hash salé (PBKDF2-HMAC-SHA256) dans le stockage sécurisé du système, lié à l'appareil, non synchronisé |
| Portée du hash | Un PIN de 4 à 6 chiffres a peu d'entropie : la protection réelle vient du stockage sécurisé et de la limite d'essais |
| Essais et blocage | Compteur et fin de blocage persistés dans le stockage sécurisé ; durée du blocage **[O]** (Q-19) |
| Biométrie | `BiometricAuth` (interface) sur `local_auth` |
| PIN oublié | Authentification de l'appareil (biométrie ou code de l'appareil), puis définition d'un nouveau PIN |
| Sans sécurité d'appareil | Parcours de secours **[O]** (N-04) |
| Verrouillage automatique | Heure de mise en arrière-plan comparée au délai choisi ; verrouillage au démarrage à froid |
| Réinstallation iOS | Le trousseau survit à la désinstallation : au premier lancement sur base neuve, les secrets résiduels sont effacés |
| Chiffrement de la base | **Aucun en V1.** La protection au repos est celle du système (bac à sable, chiffrement de l'appareil). L'application ne prétend jamais le contraire **[V]** |
| Sauvegarde et PIN | Les secrets ne sont jamais dans la sauvegarde ; le chiffrement de la sauvegarde est indépendant du PIN **[V]** |

## 13. Sauvegarde chiffrée et restauration

Décisions **[V]** : sauvegarde complète chiffrée dans un fichier, restaurable sur un nouvel appareil, protégée par une phrase secrète choisie par l'utilisateur, indépendante du PIN ; restauration par **remplacement** après confirmation ; sauvegarde de sécurité proposée avant ; aucune fusion ; format versionné.

### 13.1 Format **[R]** (ADR-0013)

```
┌ signature « PANDIGO-BACKUP » + longueur de l'en-tête
├ en-tête JSON en clair : version de format, version de schéma, date,
│   version de l'application, fonction de dérivation + paramètres + sel,
│   algorithme de chiffrement + nonce
└ charge utile chiffrée : JSON compressé (gzip) de toutes les données
    + étiquette d'authentification
```

| Besoin à déterminer (v1.2) | Proposition |
|---|---|
| Dérivation de clé | Argon2id (RFC 9106) si la mesure sur téléphone d'entrée de gamme est acceptable ; sinon PBKDF2-HMAC-SHA256 à 600 000 itérations. L'identifiant et les paramètres sont dans l'en-tête, donc le choix peut évoluer sans casser les anciens fichiers **[T]** |
| Chiffrement authentifié | AES-256-GCM |
| Sel et nonce | Sel de 16 octets et nonce de 12 octets, aléatoires et nouveaux à chaque sauvegarde ; une clé n'est donc jamais réutilisée avec le même nonce |
| Intégrité | Étiquette GCM sur la charge utile, l'en-tête étant authentifié comme donnée associée : toute altération fait échouer le déchiffrement |
| Phrase secrète oubliée | **Aucune récupération possible**, par conception. Aucun séquestre, la phrase n'est jamais stockée. L'interface doit le dire avant la création |
| Versions | Version de format (conteneur) distincte de la version de schéma (données). Voir §15 |

La charge utile est un **export logique** et non une copie du fichier SQLite : elle reste lisible d'une version de schéma à l'autre et peut être validée ligne par ligne.

### 13.2 Contenu

| Inclus **[V]** | Exclus **[R]** |
|---|---|
| Transactions (corbeille comprise) | Hash du PIN, compteurs d'essais |
| Catégories prédéfinies et personnalisées, archivées comprises, avec favorites | Réglages liés à l'appareil : biométrie, délai de verrouillage, détection Android |
| Budgets et journal des révisions | Suggestions de paiement en attente |
| Révisions du solde initial | Journal de diagnostic |
| Préférences : devise principale, thème, alertes de budget | |
| Métadonnées : versions, date, nombre de lignes par table | |

### 13.3 Restauration par remplacement

1. Choix du fichier, lecture de l'en-tête, contrôle des versions.
2. Saisie de la phrase secrète, dérivation de la clé, déchiffrement et vérification. En cas d'échec : « phrase incorrecte ou fichier altéré », sans distinction possible.
3. Mise à niveau de la charge utile vers le schéma courant, puis validation complète en mémoire (références, types, unicité).
4. Écran de confirmation annonçant le remplacement, avec la proposition d'une sauvegarde de sécurité des données actuelles **[V]**.
5. Remplacement dans **une seule transaction SQL**. Tout échec annule l'opération : les données locales restent intactes.
6. Rechargement de l'état de l'application, puis purge de la corbeille.

Le PIN de l'appareil courant est conservé. Restent ouverts **[O]** (N-10) : les exigences minimales sur la phrase secrète et l'accès à la restauration depuis la première utilisation.

## 14. Stratégie de tests

| Niveau | Outils | Cibles |
|---|---|---|
| Unitaire (Dart pur) | `flutter_test`, `mocktail` | Parseur vocal (corpus §4.5 en tests tabulaires), `Money` et refus du mélange de devises, formats (U+202F, U+2212), périodes (lundi-dimanche, fin de mois, fin d'année), seuils 80 % et 100 %, réalisé / planifié au changement de jour, normalisation et anti-doublon, politique d'essais du PIN, codec de sauvegarde (aller-retour, fichier altéré, mauvaise phrase, version trop récente), machine d'états vocale, règle de purge |
| Données | Drift en mémoire | Repositories, contraintes (unicité, type catégorie / transaction), prédicats « active » et « réalisée », purge, restauration atomique (échec simulé au milieu), **migration depuis chaque version de schéma** |
| Widgets | `flutter_test` | Composants Pdg* en clair et en sombre, images de référence pour les composants complexes (barre de budget hachurée, anneaux), écrans avec dépendances remplacées, taille de texte 1,3, sémantique, cibles ≥ 44 dp |
| Intégration | `integration_test` | Parcours A à J de la spécification (§6.2), avec moteurs de voix et de biométrie simulés |
| Architecture | Test sur les imports | Règles de dépendance du §2 |
| Appareils réels **[T]** | Manuel | Reconnaissance vocale locale en français, biométrie, récupération du PIN sur Android 8 à 10, durée de dérivation de clé |

Horloge, reconnaissance vocale, biométrie, stockage sécurisé et fichiers sont injectables. Condition de fusion vers `develop` : formatage, `flutter analyze` et `flutter test` au vert (règle Git Flow « jamais de code non testé »).

## 15. Migrations

Détail dans ADR-0014. En résumé **[R]** :

- **Schéma** : numéro de version unique, migrations pas à pas, jamais destructives. Chaque version dépose un instantané dans `drift_schemas/` et reçoit un test de migration depuis toutes les versions antérieures.
- **Sécurité** : copie du fichier de base avant toute migration ; en cas d'échec, la copie est rétablie et l'écran d'erreur propose un diagnostic.
- **Sauvegardes** : toute migration qui touche une table sauvegardée est livrée avec la fonction de mise à niveau de la charge utile correspondante et son test. Une sauvegarde plus récente que l'application est refusée avec un message clair.
- **Ordre au démarrage** : migrations, puis purge de la corbeille, puis ouverture de l'interface.

## 16. Erreurs et diagnostics locaux

Décisions **[V]** : aucun service distant de rapport de plantage ; journaux locaux ; export volontaire ; aucune transmission automatique de données financières ou personnelles.

Conséquences **[R]** (ADR-0015) :

- **Erreurs attendues** (validation, doublon, fichier invalide, permission refusée) : types `Failure` scellés renvoyés dans un `Result`, traduits par la présentation en messages de la spécification.
- **Erreurs inattendues** : capturées globalement, écrites dans le journal, écran d'erreur avec relance (carte E05).
- **Journal local** : fichier tournant de taille bornée. Il contient des événements techniques et des identifiants, **jamais** de montant, de description, de nom de catégorie, de transcription ni de phrase secrète.
- **Export volontaire** : « Exporter un rapport de diagnostic » dans les paramètres produit un fichier (version de l'application, système, journal) remis à la feuille de partage. Rien ne part sans action de l'utilisateur.

## 17. Versions minimales

Minimums figés le 15 novembre 2026 (D-05) : iOS 15 et Android 8.0 (API 26). Vérification faite le 15 novembre 2026 sur Flutter 3.44.6 et les archives des plugins :

| Composant | Minimum requis | iOS 15 / API 26 |
|---|---|---|
| Flutter 3.44.6 | iOS 13, API 24 | Compatible |
| `flutter_secure_storage` 11.2.0 | API 24 | Compatible |
| `local_auth` (Android 2.3.0, Darwin 2.0.5) | API 24, iOS 13 | Compatible |
| `speech_to_text` 7.5.0 | API 21, iOS 13 | Compatible à la compilation |
| `share_plus` 13.3.1 | API 21, iOS 13 | Compatible |
| `cryptography_flutter` 2.3.4 | API 24, iOS 13 | Compatible |
| SQLite (paquet `sqlite3` 3.x, embarqué) | Non vérifié | À confirmer à la création du projet **[T]** |

Limites qui ne tiennent pas à la compilation :

1. **Reconnaissance locale sur Android** : garantie seulement à partir d'Android 12 (API 31). Avec un minimum à API 26, les appareils sous Android 8 à 11 n'ont pas de dictée garantie hors ligne (N-09).
2. **Français hors ligne** : sur iOS comme sur Android, la présence du modèle français dépend de l'appareil et des langues téléchargées. Seul un essai sur appareils réels peut l'établir **[T]**.
3. **Récupération du PIN par le code de l'appareil** : le comportement d'Android 8 à 10 est à vérifier sur appareil **[T]**.

Aucune incompatibilité n'impose de relever les minimums. La décision restante est fonctionnelle (N-09), pas technique.

## 18. Git Flow

Les règles font foi dans `CLAUDE.md` et dans les décisions v1.2 ; ADR-0018 les complète.

| Branche | Origine | Fusion vers | Usage |
|---|---|---|---|
| `main` | — | — | Versions stables, étiquetées `vX.Y.Z` |
| `develop` | `main` | — | Intégration |
| `feature/<nom>` | `develop` | `develop` | Fonctionnalité, documentation, changement d'architecture |
| `bugfix/<nom>` | `develop` | `develop` | Correction ordinaire **[V]** |
| `release/<version>` | `develop` | `main` et `develop` | Stabilisation, numéro de version |
| `hotfix/<nom>` | `main` | `main` et `develop` | Correction urgente |

- **Amorçage (fait le 15 novembre 2026)** : commit initial sur `main`, seule exception à « aucun commit direct sur `main` », puis création de `develop`. `.gitignore`, `.gitattributes` et sources du canevas ajoutés par `feature/repository-setup`. Aucun remote.
- **Fusions** : sans avance rapide, pour garder la trace des branches. Commits au format Conventional Commits.
- **Changement d'architecture** : un ADR sur une branche `feature/`, commit `docs(architecture): …`, puis le code.
- **Ressources volumineuses** et propositions de `.gitignore` et `.gitattributes` : ADR-0018.

## 19. Évolutions préparées, non construites

| Évolution | Ce que la V1 prépare | Ce qui n'est pas fait |
|---|---|---|
| Synchronisation cloud | UUID, horodatages, suppression logique, repositories derrière des interfaces | File d'envoi, résolution de conflits, authentification |
| Prestataire vocal cloud | Interface `SpeechRecognizer`, réglage de consentement prévu | Implémentation, écran de consentement |
| Assistant financier IA | Requêtes de lecture du domaine réutilisables ; contrat du parseur remplaçable | Tout le reste |
| Autres langues | Aucun texte en dur, fichiers ARB | Traductions |

## 20. Risques techniques

| # | Risque | Parade |
|---|---|---|
| R1 | Français hors ligne indisponible sur une partie des téléphones | Essai sur appareils avant le développement de E10 ; saisie manuelle en repli |
| R2 | Accès aux notifications Android : politique du Play Store, formats variables | Module isolé, livré en dernier, après Q-24 |
| R3 | Design system entièrement maison (35 composants, 5 graphiques) | Catalogue interne dès la deuxième itération ; c'est le poste de coût principal |
| R4 | Dérivation de clé lente en Dart pur sur téléphone d'entrée de gamme | Mesure avant de figer ADR-0013 ; repli PBKDF2 natif |
| R5 | Phrase secrète oubliée : sauvegarde perdue | Avertissement explicite, confirmation de la phrase à la création |
| R6 | Écrans non dessinés pour les décisions v1.1 et v1.2 (confirmé par la lecture du canevas : aucune planche ne les couvre) | Liste en N-13 ; ces interfaces sont bloquées tant que le design manque, leur logique ne l'est pas |
| R10 | Tokens en retard sur le prototype (tailles, styles typographiques) | Le prototype fait foi ; le JSON est corrigé avant tout écran (ADR-0016) |
| R7 | Paquet `cryptography` peu actif (dernière version il y a un an) | Usage limité à des primitives standard derrière une interface ; remplacement possible |
| R8 | Horloge de l'appareil modifiée (purge, réalisé / planifié) | Comportement documenté ; aucune donnée active n'est jamais purgée |
| R9 | Mélange de devises dans un agrégat | Type `Money`, requêtes groupées par devise, tests dédiés |
