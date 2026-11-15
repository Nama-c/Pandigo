
# Pandigo — Cahier des charges consolidé
## Addendum décisionnel faisant autorité — version 1.1, 15 novembre 2026

> **Statut de ce document :** cette version consolide la spécification initiale v1.0 et les décisions explicitement validées par le product owner dans la conversation du 15 novembre 2026. En cas de contradiction avec une ancienne mention [À DÉCIDER] de la spécification v1.0, les décisions ci-dessous prévalent.
>
> Les décisions marquées **[VALIDÉ]** sont approuvées. Les recommandations signalées **[RECOMMANDATION À CONFIRMER]** ne deviennent pas automatiquement des exigences. Les autres questions ouvertes de la spécification initiale restent ouvertes.
>
> **Révision du 15 novembre 2026 :** la politique de suppression des transactions (Q-01, §2.1 et §3) est précisée par le product owner : suppression logique, restauration possible pendant 30 jours, puis purge définitive. Les décisions prises après la v1.1 sont consignées dans `docs/DECISIONS_LOG.md`.

### 1. Registre des décisions validées

| ID | Sujet | Décision consolidée | Statut |
|---|---|---|---|
| Q-01 | Suppression d'une transaction | La suppression manuelle d'une transaction est autorisée. Elle doit être déclenchée explicitement par l'utilisateur et protégée par une confirmation. Aucune transaction active n'est supprimée automatiquement. Une transaction supprimée est conservée en suppression logique et restaurable pendant 30 jours, puis purgée définitivement (précision du 15/11/2026). | **[VALIDÉ]** |
| Q-02 | Solde initial | Un solde initial est facultatif. Il peut être défini pendant la configuration initiale ou ultérieurement dans les paramètres. Il est représenté par une opération d'ouverture distincte, et non par un revenu ordinaire. Il est exclu des statistiques de revenus et dépenses ordinaires. | **[VALIDÉ]** |
| Q-03 | Changement de devise | L'utilisateur peut changer la devise de référence de l'application après la configuration initiale. | **[VALIDÉ]** |
| Q-04 | PIN oublié | L'utilisateur peut s'authentifier au moyen du mécanisme de sécurité de l'appareil (identifiants de l'appareil et/ou biométrie système, selon les capacités disponibles), puis définir un nouveau PIN Pandigo. | **[VALIDÉ]** |
| Q-05 | Dates des transactions | L'utilisateur peut choisir une date passée ou future, et pas uniquement aujourd'hui ou hier. | **[VALIDÉ]** |
| Q-08 | Cycle de vie des budgets | L'utilisateur peut modifier, suspendre et supprimer un budget. | **[VALIDÉ]** |
| Q-09 | Confidentialité vocale | La reconnaissance vocale privilégie le traitement local sur l'appareil. Un traitement cloud peut être proposé en option, uniquement après information claire et consentement explicite. La saisie manuelle reste disponible si la reconnaissance locale n'est pas disponible et si l'utilisateur refuse le cloud. | **[VALIDÉ]** |
| Q-10 | Sauvegarde et restauration | La V1 comprend une sauvegarde complète chiffrée dans un fichier et un mécanisme de restauration. La sauvegarde cloud est reportée à une version ultérieure. Aucun compte distant n'est obligatoire pour utiliser Pandigo en V1. | **[VALIDÉ]** |

### 2. Précisions fonctionnelles associées

#### 2.1 Suppression des transactions — Q-01

- Une transaction peut être supprimée à la demande explicite de l'utilisateur.
- Une confirmation doit prévenir l'utilisateur avant suppression.
- Aucune transaction active n'est jamais supprimée automatiquement : le système ne purge pas l'historique de lui-même.
- La suppression est **logique** : la transaction disparaît immédiatement des calculs, budgets, statistiques et historiques actifs, et reste restaurable pendant **30 jours**. Passé ce délai, elle est **purgée définitivement**. Seules les transactions supprimées par l'utilisateur peuvent être purgées. **[VALIDÉ — 15/11/2026]** (mise en œuvre : ADR-0006)
- La suppression d'une transaction ne doit pas supprimer sa catégorie ni les autres transactions associées.

#### 2.2 Solde initial — Q-02

- Le solde initial est facultatif.
- Il peut être renseigné à la première configuration ou depuis les paramètres après le premier lancement.
- Il doit être représenté par une opération de type « ouverture de solde » distincte des revenus et dépenses usuels.
- Il contribue au solde global affiché.
- Il ne doit pas être comptabilisé comme revenu dans les indicateurs « revenus », les graphiques revenus/dépenses ou les statistiques de revenus.
- L'interface et le modèle de données doivent permettre de distinguer cette opération des transactions ordinaires.
- La possibilité de modifier ou remplacer une opération d'ouverture existante, ainsi que la gestion de plusieurs comptes/soldes, restent à spécifier si elles deviennent nécessaires. Aucun système multi-comptes n'est validé par cette décision.

#### 2.3 Changement de devise — Q-03

- Le choix initial XOF reste la valeur par défaut.
- La devise de référence peut être changée ultérieurement.
- **Règle recommandée à confirmer avant implémentation :** le changement de devise ne convertit pas automatiquement les montants historiques. Chaque transaction conserve la devise dans laquelle elle a été enregistrée. Les agrégations entre devises différentes ne doivent pas additionner directement des montants non convertis.
- La liste exacte des devises prises en charge, le comportement du solde initial, des budgets et des statistiques en cas de changement de devise restent à définir.
- Le fait d'autoriser le changement de devise ne signifie pas que Pandigo possède déjà un moteur de taux de change ou une conversion automatique.

#### 2.4 Récupération du PIN — Q-04

- Le PIN Pandigo reste facultatif.
- Si l'utilisateur oublie son PIN, Pandigo doit proposer une authentification via le mécanisme de sécurité de l'appareil, lorsque celui-ci est disponible et configuré.
- Après authentification réussie, l'utilisateur peut définir un nouveau PIN et confirmer ce nouveau PIN.
- La biométrie est une possibilité, pas une condition obligatoire : l'authentification système peut dépendre des mécanismes disponibles sur iOS ou Android.
- Si l'appareil ne permet pas une authentification de récupération, le parcours de secours doit être défini avant livraison. La décision validée ne précise pas encore la politique de réinitialisation destructive.
- Le PIN de verrouillage de l'interface ne doit pas être présenté comme un chiffrement de la base de données.

#### 2.5 Dates passées et futures — Q-05

- Le formulaire manuel doit proposer un véritable sélecteur de date.
- La saisie vocale peut extraire une date passée ou future lorsque la phrase est suffisamment explicite.
- Une date ambiguë ou absente ne doit pas être inventée : demander une précision ou appliquer uniquement une règle par défaut qui aura été explicitement définie.
- Les statistiques, les budgets et le tableau de bord doivent distinguer les transactions selon leur date effective.
- **Règle à définir :** la distinction entre transactions réalisées et transactions futures/prévues, notamment leur inclusion dans les budgets et les statistiques.

#### 2.6 Gestion des budgets — Q-08

- Un budget peut être créé, consulté, modifié, suspendu et supprimé.
- La suspension désactive temporairement le suivi/les alertes de ce budget sans supprimer son historique, selon une règle de période à préciser.
- La suppression doit demander confirmation.
- Les budgets dépassés ne bloquent jamais la saisie d'une dépense.
- Les règles de conservation de l'historique des périodes et l'effet rétroactif d'une modification de limite restent à préciser.
- Le comportement d'un budget associé à une catégorie archivée reste une question ouverte (Q-27).

#### 2.7 Reconnaissance vocale — Q-09

- L'architecture doit séparer le service de reconnaissance vocale (audio vers texte) du parseur de transaction (texte vers données structurées).
- Le traitement local est prioritaire lorsqu'il est effectivement pris en charge par l'appareil et disponible pour la langue française.
- Pandigo ne doit pas supposer que tous les appareils offrent une reconnaissance française hors ligne.
- Si le traitement local n'est pas disponible, Pandigo peut présenter une option cloud après une explication compréhensible précisant que l'audio ou les données vocales nécessaires seront transmis à un prestataire.
- Aucun traitement cloud ne doit être déclenché sans consentement explicite.
- En cas de refus ou d'indisponibilité, l'utilisateur peut toujours saisir la transaction manuellement.
- L'enregistrement audio ne doit pas être conservé plus longtemps que nécessaire au traitement, sauf décision ultérieure explicitement documentée.
- Le parseur doit demander une précision si le montant, le type ou une autre information indispensable est absent ou ambigu.
- La confirmation de l'utilisateur avant l'enregistrement d'une transaction issue de la voix reste obligatoire.

#### 2.8 Sauvegarde et restauration — Q-10

- La V1 doit fournir une fonction de création d'une sauvegarde complète dans un fichier chiffré.
- La V1 doit fournir la fonction de restauration à partir d'une sauvegarde Pandigo valide.
- La sauvegarde complète doit couvrir au minimum les données nécessaires à la reconstruction de l'expérience utilisateur : transactions, catégories personnalisées, budgets, paramètres et préférences pertinentes, ainsi que les métadonnées nécessaires à l'intégrité des relations.
- Le CSV reste un export de transactions et ne remplace pas la sauvegarde complète.
- Le format de sauvegarde doit être versionné afin de permettre l'évolution du schéma et les migrations.
- Le chiffrement doit utiliser un mécanisme cryptographique éprouvé ; la conception technique doit préciser la dérivation de clé, la gestion du secret, les paramètres cryptographiques et le traitement des fichiers invalides/corrompus. Ne pas inventer un algorithme propriétaire.
- La restauration doit afficher clairement qu'elle peut remplacer ou fusionner des données existantes. Le comportement exact (remplacement, fusion, doublons) doit être spécifié avant implémentation.
- La sauvegarde cloud et l'authentification distante sont reportées à une version ultérieure. La V1 doit fonctionner sans compte utilisateur ni connexion réseau.

### 3. Conséquences sur le périmètre V1

Les fonctionnalités suivantes sont ajoutées ou précisées dans le périmètre V1 :

1. Suppression manuelle confirmée des transactions : suppression logique, restauration possible pendant 30 jours, puis purge définitive.
2. Solde initial facultatif, représenté séparément et exclu des revenus ordinaires.
3. Changement de devise de référence (règles de conversion et d'historique à préciser).
4. Sélecteur de date permettant les dates passées et futures.
5. Modification, suspension et suppression des budgets.
6. Récupération du PIN par authentification de l'appareil puis définition d'un nouveau PIN.
7. Reconnaissance vocale prioritairement locale ; option cloud soumise à consentement explicite.
8. Sauvegarde complète chiffrée dans un fichier et restauration en local.

### 4. Exigences techniques à transmettre à la phase architecture

Ces éléments expriment les besoins du produit, pas une architecture déjà choisie :

- **Persistance locale :** SQLite demeure la base de données initiale de la V1.
- **Fonctionnement autonome :** l'application doit fonctionner hors ligne sans compte distant.
- **Sauvegarde :** concevoir un format de sauvegarde complet, chiffré et versionné, distinct du CSV.
- **Restauration :** prévoir validation du fichier, compatibilité de version, migration et stratégie explicite de remplacement/fusion.
- **PIN :** distinguer verrouillage de l'interface, authentification système et chiffrement des données.
- **Voix :** définir des contrats séparés pour la reconnaissance vocale locale/cloud et le parsing de transaction.
- **Devise :** ne pas supposer qu'un changement de devise implique une conversion des historiques ; définir les règles d'agrégation.
- **Dates :** traiter correctement les dates passées et futures, fuseaux horaires et périodes de budget.
- **Budgets :** modéliser leur état actif/suspendu et leurs opérations de modification/suppression.
- **Évolutivité cloud :** conserver une séparation entre logique métier et persistance, mais ne pas ajouter d'authentification distante ou de synchronisation à la V1.

### 5. Questions qui restent ouvertes après cette consolidation

Les décisions validées ci-dessus ne résolvent pas automatiquement les autres questions de la spécification initiale. Les points suivants restent notamment à arbitrer avant ou pendant la conception détaillée :

| ID | Question encore ouverte | Pourquoi elle compte |
|---|---|---|
| Q-06 | L'heure d'une transaction peut-elle être modifiée ? | Modèle temporel et interface d'édition. |
| Q-07 | Quelle stratégie de détection des doublons, notamment pour les notifications Android ? | Éviter les doubles enregistrements. |
| Q-11 | Quel format exact pour le CSV ? | Compatibilité tableurs, encodage, séparateur et colonnes. |
| Q-12 | Navigation vers les périodes antérieures dans l'historique, les statistiques et les budgets ? | Accès à l'historique complet. |
| Q-13 | Historique des périodes de budget et report éventuel du non-dépensé ? | Calculs et affichage temporels. |
| Q-14 | Le lundi est-il toujours le premier jour de semaine ? | Calcul des budgets hebdomadaires. |
| Q-15 | Peut-on modifier les catégories favorites après la configuration ? | Personnalisation continue. |
| Q-16 | Faut-il des notifications locales de dépassement de budget ? | Permissions et comportement en arrière-plan. |
| Q-17 | Quel thème par défaut : sombre, clair ou système ? | Cohérence entre prototype et handoff. |
| Q-18 | Quel délai de verrouillage automatique par défaut ? | Sécurité et expérience utilisateur. |
| Q-19 | Quelle politique de temporisation après plusieurs PIN incorrects ? | Sécurité du verrouillage. |
| Q-20 | La biométrie est-elle proposée automatiquement à l'ouverture ou uniquement dans les paramètres ? | Parcours d'activation. |
| Q-21 | Quels libellés biométriques exacts par plateforme ? | Interface multiplateforme. |
| Q-22 | Quels écrans et comportements en cas de permission micro refusée ? | Robustesse de la saisie vocale. |
| Q-23 | Quelles règles de parsing et catégories par défaut ? | Fiabilité de la saisie vocale. |
| Q-24 | Quelles applications et quels formats de notifications Android prendre en charge ? | Périmètre de détection. |
| Q-25 | Comment gérer les phrases vocales ambiguës ou plusieurs transactions dans une phrase ? | Validation et prévention d'erreurs. |
| Q-26 | Autoriser le même nom de catégorie en dépense et en revenu ? | Règle d'unicité. |
| Q-27 | Que devient un budget associé à une catégorie archivée ? | Cohérence catégories/budgets. |
| Q-29 | Comment présenter un budget hebdomadaire et mensuel pour la même catégorie ? | Priorité et calculs d'affichage. |
| Q-30 | Où exposer la gestion des catégories dans la navigation ? | Découvrabilité. |
| Q-35 | Mémoriser ou non la période sélectionnée entre les écrans ? | Cohérence de navigation. |
| Q-03 complément | Liste des devises prises en charge et règles d'affichage/conversion. | Changement de devise sans incohérence comptable. |
| Q-05 complément | Traitement des transactions futures dans les budgets et statistiques. | Distinguer prévision et réalisé. |
| Q-10 complément | Mot de passe/phrase secrète de sauvegarde, remplacement ou fusion à la restauration. | Sécurité et expérience de récupération. |
| Q-04 complément | Parcours de secours si l'authentification système est indisponible. | Éviter une impasse de récupération. |
| Q-08 complément | Effet rétroactif d'une modification de budget et règles de reprise après suspension. | Intégrité des périodes passées. |

### 6. Instruction de priorité documentaire

Pour les équipes et agents qui travailleront sur Pandigo :

1. La spécification initiale v1.0 décrit l'audit du prototype et ses détails d'écran.
2. Le présent registre v1.1 remplace les statuts ouverts Q-01, Q-02, Q-03, Q-04, Q-05, Q-08, Q-09 et Q-10 dans la mesure des décisions validées ci-dessus.
3. Toute règle encore marquée « à préciser » ou listée dans la section 5 ne doit pas être inventée silencieusement par l'agent d'architecture ou de développement.
4. Fable 5.2 doit proposer une architecture en distinguant clairement les exigences confirmées des choix techniques proposés.
5. Opus 5.5 doit implémenter les décisions validées et le design de référence, sans modifier arbitrairement les règles produit.

---

# Spécification initiale v1.0 — conservée comme référence de conception

Le contenu qui suit est conservé depuis le document de Claude Design. Les sections historiques peuvent contenir les questions Q-01 à Q-10 dans leur état antérieur au présent addendum. En cas de divergence, le registre décisionnel v1.1 ci-dessus prévaut.

---

# Pandigo — Spécification produit et fonctionnelle complète

**Document de passation design → développement (PRD + spécification fonctionnelle + handoff)**

| Élément | Valeur |
|---|---|
| Produit | Pandigo, application mobile de gestion de finances personnelles |
| Version du document | 1.0, 15 novembre 2026 |
| Destinataire | Ingénieur logiciel qui implémentera Pandigo en Flutter avec Claude Code |
| Nature | Audit de l’existant. Ce document **ne redessine rien** et **n’ajoute aucune fonctionnalité**. |
| Langue de l’application | Français |

---

## 0. Comment lire ce document

### 0.1 Sources auditées

| # | Source | Statut | Remarque |
|---|---|---|---|
| S1 | **Prototype interactif** (`Prototype.dc.html` sur le canevas Design « Pandigo ») | **Source de vérité du comportement** | C’est le seul artefact à jour après les itérations 01 à 03 et la dernière modification du tableau de bord. Les galeries du canevas (`FlowGallery`, `LightGallery`, `StatesGallery`, `VoiceGallery`, `CategoryGallery`, `SecurityGallery`) affichent ce même prototype dans des états figés. |
| S2 | Composant `CatIcon.dc.html` | À jour | Jeu d’icônes de catégorie (23 dessins). |
| S3 | Planches statiques de la V1 (`Main`, `DesignSystem`, `Splash`, `Dashboard`, `Transactions`, `TransactionDetail`, `AddTransaction`, `Budgets`, `Statistiques`) | **Partiellement obsolètes** | Elles posent l’identité visuelle (logo, couleurs, typographie, composants). Leur **contenu fonctionnel a été dépassé** par le prototype : voir l’annexe A. |
| S4 | `HANDOFF.md`, `design-tokens.json`, `lib/core/theme/*.dart` (documents du projet et `pandigo-handoff.zip`) | À jour pour les tokens ; **le reste est en partie une proposition** | Le handoff contient des **propositions d’implémentation** (paquets, schéma SQL, temporisations) **qui n’ont pas été validées** par le product owner. Ce document les signale comme telles. |
| S5 | Échanges de conception (brief initial, itérations 02 « Saisie vocale » et 03 « Accueil, catégories, sécurité », demandes ponctuelles) | Référence d’intention | Ils sont cités quand ils fixent une règle. |

### 0.2 Étiquettes utilisées

| Étiquette | Signification |
|---|---|
| **[CONFIRMÉ]** | Exigence explicite du product owner, ou comportement implémenté et visible dans le prototype (S1). |
| **[DÉMO]** | Comportement propre au prototype (données fictives, simulation, date figée) qui **ne doit pas** être reproduit tel quel. |
| **[PROPOSÉ]** | Proposition faite pendant la conception (souvent dans S4), **non validée**. Peut être retenue ou changée. |
| **[INFÉRÉ]** | Besoin déduit du design mais jamais formulé (par exemple un attribut de données nécessaire à un écran). |
| **[À DÉCIDER]** | Question ouverte ; renvoie à une entrée de la section 11 (Q-xx). |

### 0.3 Conventions du prototype à ne pas confondre avec des règles produit **[DÉMO]**

- La **date du jour est figée** au samedi 14 novembre 2026. « Aujourd’hui » = jour 14, « Hier » = jour 13, la semaine courante va du lundi 9 au dimanche 15 novembre, et le mois courant est novembre 2026 (« 16 jours restants »).
- Les **données d’exemple** (22 transactions, 5 budgets, 3 catégories personnalisées) servent uniquement à la démonstration.
- L’historique des revenus et dépenses de **juin à octobre 2026** et la courbe d’octobre dans les statistiques sont **des valeurs codées en dur**.
- La **saisie vocale est simulée** : le prototype « joue » des phrases scriptées au lieu d’écouter le micro.
- La **biométrie est simulée** (succès après 1,1 s) ; l’**export CSV** ne produit qu’un toast ; la **détection Android** est simulée.
- La section **Paramètres › Démo du prototype** n’appartient pas au produit.

---

## 1. Vue d’ensemble du produit

### 1.1 Vision et objet **[CONFIRMÉ]**
Pandigo aide une personne à **comprendre, suivre et maîtriser ses finances personnelles**. Concrètement, l’application permet de :
1. enregistrer ses **dépenses** et ses **revenus** au quotidien, au clavier ou à la voix ;
2. les classer par **catégories** (prédéfinies ou créées par l’utilisateur) ;
3. fixer des **budgets hebdomadaires ou mensuels** par catégorie de dépense, et être **averti** à l’approche ou au dépassement d’une limite **sans jamais être bloqué** ;
4. consulter un **tableau de bord** (solde, revenus et dépenses de la période, consommation des budgets, répartition, dernières opérations) et des **statistiques** (graphiques) ;
5. conserver un **historique complet**, consultable, filtrable, modifiable et **exportable en CSV**.

Le tout fonctionne **hors ligne** : les données sont **stockées uniquement sur le téléphone**.

### 1.2 Problèmes adressés **[CONFIRMÉ]**
- Ne pas savoir où part son argent, faute de vue d’ensemble par catégorie.
- La saisie des dépenses est fastidieuse : il faut une saisie de quelques secondes, et la voix comme alternative facultative.
- Les dépassements de budget sont découverts trop tard : il faut des alertes à 80 % et au dépassement.
- Les usages locaux (Afrique de l’Ouest) : le franc CFA (XOF) est la devise par défaut, avec des exemples comme la tontine ou les paiements mobiles Wave et Orange Money (détection Android facultative).

### 1.3 Utilisateurs cibles
- **[INFÉRÉ]** Particuliers francophones utilisant le franc CFA (XOF), souvent avec des paiements mobiles (Wave, Orange Money cités dans le brief).
- **[À DÉCIDER]** Aucun persona, segment d’âge ou niveau de revenu n’a été formellement établi (Q-31).

### 1.4 Proposition de valeur **[CONFIRMÉ]**
- Saisie très rapide : bouton + → pavé → catégorie → enregistrer, ou bouton + → Dicter → vérifier → confirmer.
- Budgets « souples » : des alertes lisibles (couleur **et** texte), aucun blocage.
- Confidentialité : tout reste local ; un verrouillage facultatif par code et biométrie.
- Rendu premium identique sur iOS et Android, inspiré du langage visuel de **Wallet (BudgetBakers) version iOS**, sans en copier les éléments propriétaires.

### 1.5 Plateformes, langues, devises

| Sujet | Décision | Statut |
|---|---|---|
| Plateformes | iOS et Android, une seule base **Flutter/Dart** | [CONFIRMÉ] |
| Identité visuelle | **Identique** sur iOS et Android : ni Material par défaut, ni Cupertino par défaut | [CONFIRMÉ] |
| Seule différence fonctionnelle de plateforme | La détection des paiements via les notifications, **Android uniquement**. Les libellés biométriques s’adaptent aussi (Face ID sur iOS, empreinte sur Android). | [CONFIRMÉ] |
| Langue | Français uniquement en V1 ; design « prêt pour la localisation » | [CONFIRMÉ] / modalités [À DÉCIDER] Q-28 |
| Devise | **XOF (franc CFA) par défaut**. Un choix de devise figure dans la configuration (XOF, XAF, EUR, USD), mais l’app affiche partout « FCFA ». | [CONFIRMÉ] pour XOF ; comportement des autres devises [À DÉCIDER] Q-03 |
| Thèmes | Sombre (direction principale), Clair, Système | [CONFIRMÉ] |
| Orientation et tablette | Non abordées | [À DÉCIDER] Q-38 |

### 1.6 Périmètre actuel (résumé) **[CONFIRMÉ]**
Le périmètre V1 comprend : la saisie manuelle et vocale (avec confirmation) des dépenses et revenus, les catégories prédéfinies et personnalisées, les budgets hebdomadaires et mensuels avec alertes, l’historique, les statistiques, l’export CSV, le stockage local hors ligne, le code et la biométrie facultatifs, et la détection Android facultative. Le détail figure en section 9.

---

## 2. Inventaire des écrans

### 2.1 Vue d’ensemble

Identifiant = nom interne de l’écran dans le prototype (S1).

| # | Écran | Identifiant | Type | Accès |
|---|---|---|---|---|
| E01 | Splash | `splash` | Plein écran | Lancement de l’app |
| E02 | Présentation (3 pages) | `onb` | Plein écran | Première utilisation |
| E03 | Configuration facultative (3 étapes) | `setup` | Plein écran (feuille) | Après la présentation |
| E04 | Déverrouillage | `lock` | Plein écran | Ouverture si code activé, verrouillage manuel ou automatique |
| E05 | Tableau de bord | `home` | Onglet | Onglet « Accueil » |
| E06 | Historique des transactions | `tx` | Onglet | Onglet « Historique » |
| E07 | Détail d’une transaction | `detail` | Page poussée | Tap sur une transaction |
| E08 | Feuille « Nouvelle transaction » | `entrySheet` | Feuille du bas | Bouton + (FAB), boutons « Ajouter » des états vides |
| E09 | Formulaire de transaction (manuel, modification, correction vocale) | `add` | Feuille plein écran | E08 « Saisir », E07 « Modifier », E10 « Modifier » ou « Saisir » |
| E10 | Saisie vocale (9 états) | `voice` | Feuille plein écran | E08 « Dicter », bouton micro de E09 |
| E11 | Sélecteur de catégorie | `catPicker` | Feuille du bas | Tuile « Toutes » de E09, puce « Toutes » de E10 |
| E12 | Budgets | `budgets` | Onglet | Onglet « Budgets », alertes et ligne budget de E05 |
| E13 | Nouveau budget | `newBudget` | Feuille plein écran | Bouton + de E12, « Créer un budget » de E05 ou E12 |
| E14 | Statistiques | `stats` | Onglet | Onglet « Statistiques », « Analyser » de E05 |
| E15 | Paramètres | `settings` | Page poussée | Icône engrenage de E05 |
| E16 | Catégories (gestion) | `categories` | Page poussée | E15 › Catégories |
| E17 | Créer ou modifier une catégorie | `catEdit` | Feuille plein écran | E16 (+ ou tap sur une ligne), E11 (« + Nouvelle ») |
| E18 | Confirmation d’archivage | `archiveSheet` | Feuille du bas (alerte) | E17 › « Archiver la catégorie » |
| E19 | Confidentialité et sécurité | `security` | Page poussée | E15 › Confidentialité et sécurité |
| E20 | Code d’accès (créer, modifier, désactiver) | `pin` | Feuille plein écran | E19 |
| E21 | Activation de la biométrie | `bio` | Feuille plein écran | Après la création du code ; interrupteur biométrie de E19 |
| E22 | Verrouillage automatique (choix du délai) | `autoLockSheet` | Feuille du bas | E19 › Verrouillage automatique |
| E23 | Confirmation de désactivation du code | `disableSheet` | Feuille du bas (alerte) | Interrupteur « Code d’accès » de E19 (à l’état actif) |
| E24 | Détection des paiements (Android) | `notif` | Feuille plein écran | E15 › Détection des paiements (Android uniquement) |
| C01 | Barre d’onglets | `tabBar` | Composant persistant | E05, E06, E12, E14 |
| C02 | Toast | `toast` | Composant transitoire | Après les actions (voir 3.x) |

Il n’existe **aucun écran** pour : supprimer une transaction (Q-01), modifier ou supprimer un budget (Q-08), choisir une date arbitraire (Q-05), modifier ses catégories favorites après la configuration (Q-15), changer la devise après la configuration (Q-03), sauvegarder ou restaurer les données (Q-10), ni gérer plusieurs comptes (Q-02).

### 2.2 Fiches détaillées

> Notation : → = navigation ; « … » = libellé exact affiché dans le prototype.

#### E01 — Splash
| Rubrique | Contenu |
|---|---|
| Objectif | Afficher la marque pendant le démarrage. |
| Composants | Logo de 112 dp : l’arc du « P » se dessine en 1,1 s, puis le point lime apparaît. Mot-symbole « pandigo » (Space Grotesk 44/600), slogan « Vos finances, en clair. », barre de progression de 40×4 en bas, anneaux décoratifs très discrets en arrière-plan. |
| Actions | Toucher l’écran pour passer. |
| Sorties | Première utilisation → E02 page 1. Code activé → E04. Sinon → E05 (avec un squelette de chargement de 750 ms). |
| Durée | Passage automatique après **2,2 s** [DÉMO pour la valeur exacte ; le handoff propose « au moins 1,8 s », [PROPOSÉ]]. |
| États vide, erreur | Aucun. |

#### E02 — Présentation (3 pages)
| Rubrique | Contenu |
|---|---|
| Objectif | Présenter Pandigo sans rien demander. **Exactement 3 écrans** [CONFIRMÉ]. |
| Composants | Barre de progression en 3 segments (rôle `progressbar`), lien « Passer » (pages 1 et 2), illustration de 372 dp construite avec les vrais composants, titre (28/700), texte (15), bouton principal (54 dp). |
| Page 1 | Titre « Bienvenue sur Pandigo ». Texte : « L’application pour comprendre, suivre et maîtriser vos finances personnelles : revenus, dépenses et budgets réunis au même endroit. » Bouton « Commencer ». Illustration : logo au centre, cartes flottantes « Revenus · nov. +250 000 FCFA », « Dépenses · nov. −137 900 FCFA », « Alimentation · 82 % » et « Reste 74 500 FCFA ». |
| Page 2 | Titre « Comprenez vos finances ». Texte : « Classez revenus et dépenses par catégorie, fixez des budgets à la semaine ou au mois et soyez prévenu à l’approche d’une limite. » Bouton « Suivant ». Illustration : mini tableau de bord (sélecteur Semaine/Mois, reste à dépenser, anneau à 63 %, barre de répartition, 3 budgets : Transport 48 %, Alimentation 82 % « bientôt atteint », Loisirs 113 % « dépassé » hachuré). |
| Page 3 | Titre « Enregistrez sans effort ». Texte : « Saisissez une opération au clavier ou dictez-la : vous vérifiez et corrigez toujours avant d’enregistrer. La voix reste facultative. » Bouton « Entrer dans Pandigo ». Illustration : carte d’écoute (« Écoute · 0:04 », transcription avec « 3 500 francs » et « déjeuner » surlignés, onde animée, micro), ligne « Déjeuner · Alimentation · à vérifier · −3 500 », mention « Vous confirmez avant d’enregistrer », pastille « ou au clavier ». |
| Actions | Bouton principal → page suivante, puis E03 étape 1 depuis la page 3. « Passer » → E03 étape 1. |
| Transitions | L’illustration monte en fondu (8 dp, 0,6 s) à chaque page. Le handoff propose un balayage horizontal (`PageView`) [PROPOSÉ] : le prototype ne le gère pas. |
| Permissions | **Aucune** ; aucune question personnelle ou financière [CONFIRMÉ]. |

#### E03 — Configuration facultative (3 étapes)
| Rubrique | Contenu |
|---|---|
| Objectif | Personnaliser l’app sans l’imposer : **chaque étape est passable** [CONFIRMÉ]. |
| En-tête commun | Retour · « Configuration · n sur 3 » · « Passer », plus une barre de progression en 3 segments. |
| Étape 1 « Votre devise » | Texte « Les montants seront affichés dans cette devise. Le franc CFA (XOF) est sélectionné par défaut. » Liste radio : « Franc CFA (BCEAO) — XOF · Afrique de l’Ouest » (présélectionné), « Franc CFA (BEAC) — XAF · Afrique centrale », « Euro — EUR », « Dollar américain — USD ». Sélecteur **Apparence** Sombre / Clair / Système, appliqué immédiatement, avec la mention « Modifiable à tout moment dans les paramètres. ». Bouton « Continuer » ; lien « Passer la configuration ». |
| Étape 2 « Vos catégories favorites » | Texte « Elles apparaîtront en premier lors de la saisie. Toutes les autres restent disponibles. » Grille de 3 colonnes avec les 9 catégories de dépense prédéfinies, sélection multiple (coche ronde dans la couleur de la catégorie), compteur « n sélectionnée(s) » ou « Aucune sélection — c’est facultatif ». Bouton « Continuer ». |
| Étape 3 « Un premier budget ? » | Texte « Fixez une limite sur une catégorie pour être prévenu à 80 %. Vous en ajouterez d’autres plus tard. » Sélecteur Hebdomadaire / Mensuel (par défaut Mensuel), puces de catégories de dépense (favorites d’abord), champ Limite numérique avec « FCFA », raccourcis 25 000 / 50 000 / 75 000 / 100 000. Bouton « Créer ce budget et commencer » ; lien « Commencer sans budget ». |
| Validation (étape 3, bouton principal) | Pas de catégorie : « Choisissez une catégorie, ou passez cette étape. » Limite à 0 ou vide : « Indiquez une limite supérieure à 0. » |
| Sorties | Fin ou « Passer » à l’étape 3 → E05 (squelette, puis toast « Bienvenue sur Pandigo » ou « Budget {catégorie} créé · bienvenue sur Pandigo »). Retour à l’étape 1 → E02 page 3. |
| Effets | Marque la première utilisation comme terminée. **Aucun code n’est créé** [CONFIRMÉ]. |

#### E04 — Déverrouillage
| Rubrique | Contenu |
|---|---|
| Objectif | Protéger l’ouverture de l’app quand un code est activé. |
| Composants | Logo de 64 dp, titre « Pandigo est verrouillé », sous-titre (« Déverrouillez pour continuer » ou la raison, par exemple « Verrouillé automatiquement · après 1 minute »). |
| Mode biométrique (si activée) | Cercle de 120 dp avec l’icône visage (iOS) ou empreinte (Android) ; pendant la vérification, pulsation et « Vérification… » ; en cas de succès, coche verte et « Déverrouillé ». Boutons « Déverrouiller avec Face ID / l’empreinte » et « Utiliser le code ». |
| Mode code | Points (4 ou 6), message d’erreur, pavé rond de 72 dp (1-9, 0, effacer ; la touche en bas à gauche lance la biométrie si elle est activée). Aide en bas : avec la biométrie, « Code oublié ? Déverrouillez avec la biométrie, puis changez-le dans Confidentialité et sécurité. » ; sans biométrie, le prototype affiche le code de démonstration [DÉMO] (Q-04). |
| Erreurs | Mauvais code : « Code incorrect · N essais restants » (5 essais). Au 5ᵉ échec : « Trop d’essais. Réessayez dans 30 secondes. », pavé inactif pendant 30 s. |
| Sorties | Succès → E05 (squelette de 750 ms). |
| Remarque | La biométrie **n’est pas lancée automatiquement** à l’affichage dans le prototype ; le handoff le proposait [PROPOSÉ] (Q-20). |

#### E05 — Tableau de bord
| Rubrique | Contenu |
|---|---|
| Objectif | Comprendre sa situation d’un coup d’œil. |
| En-tête | « Bonjour » (pas de prénom : aucun profil depuis l’itération 03), titre « Tableau de bord », bouton engrenage → E15. |
| Période | Sélecteur **Semaine / Mois** (Mois par défaut) et libellé « Nov. 2026 » ou « 9–15 nov. ». |
| Carte de suggestion (Android) | Visible si la détection est activée et la suggestion non traitée : « Paiement détecté · à confirmer », « Paiement mobile · 13:52 », « −3 500 », « Repéré dans une notification. Rien n’est enregistré sans votre accord. », boutons « Ignorer » et « Vérifier et ajouter » (→ E09 prérempli). |
| Carte principale | Surtitre **« Solde du compte »**, **grand montant (40) = somme de tous les revenus moins toutes les dépenses enregistrées, toutes dates confondues** [CONFIRMÉ, dernière demande], en corail avec « − » s’il est négatif. Sous-titre « Au 14 nov. 2026 · revenus moins dépenses enregistrés » (ou « Ajoutez un revenu ou une dépense pour le calculer » sans données). Deux tuiles : « Revenus · ce mois/cette semaine » (+, vert) et « Dépenses · … » (−). Ligne budget cliquable → E12 : anneau de 46 dp (% consommé, couleur du statut), « Reste à dépenser » ou « Budgets dépassés de », montant, « sur X budgétés · N jours restants », chevron. Sans budget sur la période : « Aucun budget mensuel/hebdomadaire » et « Créer un budget » → E13 avec la période. |
| Alertes budget | Au plus 2 lignes, budgets de la période à 80 % ou plus, triés par % décroissant. Dépassé : point corail, « {Cat} dépasse son budget », « +X FCFA au-delà de Y ». Proche : point ambre, « {Cat} à N % », « X FCFA restants ». Tap → E12 sur la même période. Masquées si « Alertes de budget » est désactivé (E15). |
| Où va votre argent | Barre empilée (4 premières catégories + « Autres (n) ») et légende avec %. Lien « Analyser » → E14. Vide : barre neutre et « La répartition apparaîtra dès votre première dépense. » |
| Dernières transactions | Les 4 plus récentes, **toutes périodes confondues** (icône, titre, « Catégorie · Aujourd’hui/Hier/n nov. », montant signé). Tap → E07. Lien « Tout voir » → E06. Vide : « Aucune transaction pour l’instant. Commencez par votre dépense du jour. » et « Ajouter une dépense » → E08. |
| Chargement | Squelette de 3 cartes avec reflet animé, affiché 750 ms après l’ouverture ou le déverrouillage. |
| Erreur | Carte « Impossible de charger vos données » / « Vos transactions sont intactes sur l’appareil. Réessayez dans un instant. » et « Réessayer » (relance le chargement). |
| Navigation | Barre d’onglets C01 avec le FAB +. |

#### E06 — Historique des transactions
| Rubrique | Contenu |
|---|---|
| Objectif | Consulter, chercher, filtrer et ouvrir toutes les transactions. Aucune suppression automatique [CONFIRMÉ]. |
| En-tête | Titre « Transactions » (l’onglet s’appelle « Historique », voir l’annexe A), bouton export CSV. |
| Recherche | Champ « Rechercher (ex. taxi, loisirs) » sur la description **et** le nom de la catégorie, insensible à la casse et aux accents. |
| Filtres | Puces « Tout », « Dépenses », « Revenus ». |
| Résumé | « Novembre 2026 · N opération(s) » [DÉMO pour le mois codé en dur] et totaux : **« Tout » affiche les deux totaux, « Dépenses » seulement le total sortant, « Revenus » seulement le total entrant** [CONFIRMÉ]. |
| Liste | Groupes par jour (« Aujourd’hui · sam. 14 nov. », « Hier · ven. 13 nov. », puis « Jeu. 12 nov. ») avec le solde net du jour à droite (vert s’il est positif). Lignes : icône, titre, « Catégorie (archivée si c’est le cas) · HH:MM », montant signé. Tap → E07. |
| Vide (aucune donnée) | « Votre historique est vide » / « Chaque dépense et chaque revenu que vous ajoutez est conservé ici, sans limite de durée. » et « Ajouter une transaction » → E08. |
| Vide (recherche) | « Aucune transaction trouvée » / « Essayez un autre mot-clé ou retirez le filtre. » et « Réinitialiser » (vide la recherche, filtre « Tout »). |
| Export | Toast « Export CSV prêt · N transactions » ou « Aucune transaction à exporter pour l’instant » [DÉMO : aucun fichier]. |
| Non conçu | Filtres par catégorie et par période (présents sur la planche statique S3, absents du prototype), pagination, navigation entre les mois (Q-12). |

#### E07 — Détail d’une transaction
| Rubrique | Contenu |
|---|---|
| Composants | Retour → E06, titre « Détail », pastille de catégorie de 60 dp, description, montant (44, vert si c’est un revenu). Tableau : Type (Dépense/Revenu), Catégorie (point de couleur + nom + « (archivée) »), Date (« Sam. 14 nov. 2026 · 12:40 »), Devise « FCFA (XOF) ». |
| Carte budget | Si c’est une dépense et qu’il existe un budget **mensuel** pour la catégorie : « Budget {Cat} N % », barre (le reste du budget en clair, la part de cette dépense en plein), « Cette dépense compte pour X % du budget mensuel (L FCFA). ». |
| Actions | « Modifier » → E09 en mode modification. **Pas de suppression** (Q-01). |

#### E08 — Feuille « Nouvelle transaction »
Fond assombri cliquable (ferme la feuille), poignée, titre « Nouvelle transaction », deux tuiles de 148 dp : **« Dicter » — « Parlez naturellement »** (→ E10) et **« Saisir » — « Montant et catégorie »** (→ E09), puis « Annuler ». Les deux modes coexistent ; la voix n’est jamais imposée [CONFIRMÉ].

#### E09 — Formulaire de transaction
| Rubrique | Contenu |
|---|---|
| Modes | `new` (saisie manuelle), `edit` (depuis E07), `voice` (correction d’une proposition vocale, depuis E10). |
| En-tête | Fermer (X) ; sélecteur Dépense / Revenu ; bouton micro → E10 (mode `new` uniquement). |
| Montant | Grand affichage (56), « 0 » grisé tant que c’est vide, curseur lime clignotant, « FCFA » ; ligne d’indice (message d’erreur, ou « Modification de « … » » en modification). |
| Catégorie | Rangée défilante de 6 tuiles (74×72) : favorites d’abord, la catégorie sélectionnée toujours visible. Tuile en pointillés « Toutes » → E11. Changer le type sélectionne la première catégorie active de ce type. |
| Description et date | Champ « Description (facultatif) » ; puces « Auj. » / « Hier ». |
| Effet sur le budget | Si c’est une dépense et qu’un budget **mensuel** existe : barre (avant / ajout), « {Cat} : X % → Y % » dans la couleur du statut final ; au-delà de 100 % : « Dépassement de N FCFA. Vous pouvez quand même enregistrer. ». |
| Pavé | 1-9, « 000 », 0, effacer. Au plus 9 chiffres ; pas de 0 ni de 000 en premier. |
| Bouton | « Enregistrer la dépense », « Enregistrer le revenu », « Enregistrer les modifications » ou « Confirmer la dépense / le revenu » (mode `voice`). |
| Validation | Montant à 0 : « Saisissez un montant supérieur à 0 » et secousse. |
| Sorties | Enregistrer → retour à l’onglet d’origine (mode `edit` : E07) et toast (voir 3.3). Fermer → E07 (`edit`), E10 vérification (`voice`) ou l’onglet d’origine (`new`). |
| Non conçu | Sélecteur de date au-delà d’hier (Q-05), modification de l’heure, pièce jointe, note longue. |

#### E10 — Saisie vocale
Détaillée en section 4. États : prêt, écoute, terminé, analyse, précision (prêt, écoute, analyse), erreur, vérification.

#### E11 — Sélecteur de catégorie
Feuille de 80 % de hauteur au plus : titre « Choisir une catégorie », badge du type (« Dépenses » / « Revenus »), recherche « Rechercher une catégorie » (insensible aux accents), grille de 4 colonnes avec les **catégories actives du type de la transaction** (favorites d’abord, sélection en surbrillance), dernière tuile en pointillés « + Nouvelle » ou « Créer « texte cherché » » → E17 (type imposé). Liste vide : « Aucune catégorie ne correspond. Vous pouvez la créer. ». Choisir une tuile applique la catégorie et ferme la feuille ; le fond assombri ferme aussi.

#### E12 — Budgets
| Rubrique | Contenu |
|---|---|
| En-tête | Titre « Budgets », bouton + (primaire) → E13. Sélecteur « Hebdomadaires » / « Mensuels » (Mensuels par défaut). |
| Résumé | « Novembre 2026 » ou « Semaine du 9 au 15 nov. », « 16 jours restants » ou « 1 jour restant » [DÉMO], « Restant » ou « Dépassement total » avec montant, « X dépensés sur Y », barre globale avec **repère « Aujourd’hui »**, légende (Dans la limite / ≥ 80 % / Dépassé / Aujourd’hui). |
| Cartes | Triées par % décroissant : icône, nom, « dépensé / limite FCFA », % dans la couleur du statut, barre (en dépassement : partie pleine = limite/dépensé, séparateur, surplus hachuré à 135°), repère du jour (sauf dépassement), ligne d’état : « N FCFA restants », « Bientôt atteint · N FCFA restants » (ambre) ou « Dépassé de N FCFA · la saisie reste possible » (corail, bordure corail). |
| Vide | « Aucun budget hebdomadaire / mensuel » / « Fixez une limite par catégorie. Pandigo vous prévient à 80 % sans jamais bloquer une saisie. » et « Créer un budget ». |
| Actions sur une carte | **Aucune** dans le prototype (Q-08). |

#### E13 — Nouveau budget
Fermer (X) → E12, titre « Nouveau budget ». Période Hebdomadaire / Mensuel (en changer réinitialise la catégorie). Grille de 4 colonnes avec les **catégories de dépense actives** ; celles qui ont déjà un budget sur cette période sont désactivées (opacité 0,4, « déjà suivi »). Champ Limite (chiffres uniquement, 9 au plus) avec raccourcis 10 000 / 25 000 / 50 000 / 75 000. Aperçu : « Déjà dépensé ce mois-ci / cette semaine : X FCFA, soit Y % de cette limite. ». Erreurs : « Choisissez une catégorie » et « Indiquez une limite supérieure à 0 ». « Créer le budget » → E12 sur la bonne période, avec le toast « Budget {Cat} créé · {limite} FCFA / mois|semaine ».

#### E14 — Statistiques
| Rubrique | Contenu |
|---|---|
| Période | Sélecteur Semaine / Mois et libellé « Novembre 2026 » ou « Semaine du 9 au 15 nov. ». Pas de navigation entre périodes (Q-12). |
| Revenus vs dépenses | Solde de la période (« Solde du mois / de la semaine », signé, vert ou corail) et barres appariées revenus (vert) / dépenses (indigo). Mois : 6 mois, de juin à novembre (juin à octobre en [DÉMO]). Semaine : 7 jours, du lundi au dimanche. Période en cours en gras. |
| Répartition des dépenses | Anneau (total au centre « Total … FCFA ») et liste triée : couleur, nom, %, montant, mini-barre relative à la plus grosse catégorie. Vide : « Pas encore de dépenses sur cette période. » |
| Comparaison | Mois : « Évolution des dépenses — Cumul au 14 nov. vs octobre », courbe cumulée du mois en cours (aire à 14 %) contre le mois précédent en pointillés [DÉMO], badge ±N % (ambre si on dépense plus, vert si on dépense moins), tuiles « Novembre (au 14) » / « Octobre (au 14) ». Semaine : « Comparaison hebdomadaire — Dépenses vs semaine précédente », badge, tuiles « Cette semaine » / « Semaine précédente ». |

#### E15 — Paramètres
| Section | Éléments |
|---|---|
| Général | Devise (lecture seule, par exemple « FCFA (XOF) ») ; **Catégories** › « N actives · M personnalisées » → E16 ; Début de semaine « Lundi » (lecture seule, Q-14). |
| Apparence | Sélecteur Sombre / Clair / Système (application immédiate). |
| Confidentialité | « Confidentialité et sécurité » › « Code activé · Face ID » ou « Aucun code d’accès » → E19. |
| Préférences | Interrupteur « Alertes de budget — À 80 % et en cas de dépassement » ; **Android uniquement** : « Détection des paiements — Android · notifications de paiement mobile » › « Activée/Désactivée » → E24. |
| Données | « Exporter l’historique — Fichier CSV · N transactions » (toast [DÉMO]) ; « Stockage — Sur cet appareil · historique conservé » « Local » (information). |
| Démo du prototype [DÉMO] | Simuler une sortie de l’app, Rouvrir l’app, Charger des données d’exemple, Rejouer la première utilisation. **Hors produit.** |

#### E16 — Catégories (gestion)
Retour → E15 ; bouton + (primaire) → E17 avec le type de l’onglet. Titre « Catégories », sélecteur « Dépenses · N » / « Revenus · N » (catégories actives), aide « Proposées uniquement lors de la saisie d’une dépense / d’un revenu. ».
- **Mes catégories** : lignes (icône, nom, « Personnalisée · N opération(s) » ou « Aucune opération », chevron → E17). Vide : carte en pointillés avec « Aucune catégorie personnalisée », un texte contextualisé (dépenses : « …comme une tontine ou un abonnement. » ; revenus : « …comme une location. ») et « Créer une catégorie ».
- **Catégories Pandigo** : mêmes lignes → E17.
- **Archivées · n** : repliées ; « Afficher » / « Masquer ». Lignes grisées : « N opération(s) conservée(s) » et bouton « Restaurer » (toast « « X » restaurée »).

#### E17 — Créer ou modifier une catégorie
Voir 5.4. Titre « Nouvelle catégorie » ou « Modifier la catégorie », aperçu en direct, type, nom, icône, couleur, bouton « Créer la catégorie » ou « Enregistrer », et en modification « Archiver la catégorie ».

#### E18 — Confirmation d’archivage
Icône d’archive sur fond ambre, « Archiver « {Nom} » ? », texte construit ainsi : « Elle ne sera plus proposée lors de la saisie. » + (s’il y a des opérations) « Son opération passée reste visible / Ses N opérations passées restent visibles dans l’historique, avec cette catégorie. » + (si un budget existe) « Son budget est conservé. » + « Vous pourrez la restaurer à tout moment. ». Boutons « Archiver » → E16 (section Archivées dépliée, toast « « X » archivée · ses opérations restent visibles ») et « Annuler ».

#### E19 — Confidentialité et sécurité
| Bloc | Contenu |
|---|---|
| Code désactivé | Carte « Protégez l’accès à Pandigo » / « Ajoutez un code pour qu’une autre personne ne puisse pas ouvrir l’application sur ce téléphone. C’est facultatif et réversible. » et « Activer un code d’accès » → E20. |
| Verrouillage | Interrupteur « Code d’accès » (« Activé · 4|6 chiffres » / « Désactivé ») : l’activer → E20 (création) ; le désactiver → E23. « Modifier le code » (si actif) → E20. Interrupteur biométrie (« Face ID » / « Empreinte digitale ») : grisé avec « Nécessite un code d’accès » sans code, « Non disponible sur cet appareil » sans capteur, sinon « Déverrouiller sans saisir le code » ; l’activer → E21, le désactiver → toast. « Verrouillage automatique — Quand vous quittez Pandigo » › valeur (grisé sans code) → E22. |
| Action | « Verrouiller maintenant » (si actif) → E04. |
| Vos données | « Stockées sur ce téléphone — Vos transactions, catégories et budgets sont enregistrés uniquement sur cet appareil. » et « Ce que protège le code — Le code empêche d’ouvrir Pandigo sans vous. Il ne chiffre pas les données enregistrées : gardez aussi le verrouillage de votre téléphone activé. » [CONFIRMÉ : ne jamais laisser entendre que le code chiffre la base]. |

#### E20 — Code d’accès
| Mode | Étapes | Titres et messages |
|---|---|---|
| Création (`setup`) | choisir → confirmer → E21 (si la biométrie est disponible), sinon E19 et toast « Code d’accès activé » | « Choisissez un code » / « 4 chiffres, demandés à l’ouverture de Pandigo. » ; lien « Utiliser un code à 6 chiffres » ↔ « Utiliser un code à 4 chiffres » ; « Confirmez votre code » / « Saisissez-le une seconde fois. » |
| Modification (`change`) | code actuel → nouveau (longueur modifiable) → confirmer → E19 et toast « Code d’accès modifié » | « Saisissez votre code actuel » / « Avant de le remplacer. » ; « Choisissez un nouveau code » |
| Désactivation (`disable`) | code actuel → E19 et toast « Code d’accès désactivé » (la biométrie est aussi désactivée) | « Saisissez votre code actuel » / « Pour confirmer la désactivation. » |
| Erreurs | Confirmation différente : « Les codes ne correspondent pas. Recommencez. », secousse, retour à « choisir ». Code actuel faux : « Code incorrect · N essais restants », puis le blocage de 30 s comme sur E04. | |
| Commun | En-tête : retour (→ E19, abandon) et étape (« Nouveau code », « Modifier le code », « Désactiver le code »). 4 ou 6 points (espacés de 18 ou 14 dp). Validation automatique au dernier chiffre (160 ms). Pavé rond de 72 dp. | |

#### E21 — Activation de la biométrie
En-tête « ✓ Code d’accès activé » (après création). Cercle de 132 dp (visage ou empreinte, pulsation pendant la vérification, coche en cas de succès), titre « Activer Face ID ? » / « Activer le déverrouillage par empreinte ? », texte « Déverrouillez Pandigo sans saisir votre code. Votre code reste disponible en secours. », bouton « Activer Face ID » / « Activer l’empreinte » (succès → E19 et toast « Face ID activé »), « Plus tard » (→ E19 et toast « Code d’accès activé »).

#### E22 — Verrouillage automatique
Feuille : « Verrouillage automatique » / « Le code est demandé quand vous revenez dans Pandigo après ce délai. » Radios : **Immédiatement** (« Dès que vous quittez l’application »), **Après 1 minute** (valeur initiale), **Après 5 minutes**, **Après 15 minutes**, **Jamais** (« Code demandé seulement au démarrage »). Choisir ferme la feuille, avec le toast « Verrouillage automatique : {choix} ».

#### E23 — Confirmation de désactivation du code
« Désactiver le code d’accès ? » / « Pandigo s’ouvrira sans code sur ce téléphone et {Face ID|Empreinte digitale} sera désactivé. Vos données ne sont pas modifiées. Vous confirmerez avec votre code actuel. » Boutons « Continuer » (→ E20 désactivation) et « Garder le code ».

#### E24 — Détection des paiements (Android uniquement)
Badge « Android uniquement », illustration (notification générique « App de paiement mobile · 13:52 — Paiement de 3 500 F effectué » avec le montant surligné, pastille lime « Dépense proposée · à confirmer »). Titre « Saisissez vos dépenses mobiles en un geste », texte « Avec votre accord, Pandigo lit les notifications de paiement d’applis comme Wave ou Orange Money pour vous proposer la dépense correspondante. » Trois engagements : rien n’est enregistré sans confirmation ; aucune connexion à vos comptes, seul le texte des notifications est lu sur le téléphone ; désactivable à tout moment. Boutons : « Autoriser l’accès aux notifications » (dans le prototype → E05 avec la carte de suggestion et le toast « Détection activée · une suggestion vous attend ») et « Plus tard ». Une fois activée : « Désactiver la détection ». Le texte ne doit **pas** présenter cela comme une intégration bancaire [CONFIRMÉ]. Ni logo ni marque tierce.

#### C01 — Barre d’onglets
Flottante (marges de 16, bas à 26 dp, hauteur 66, rayon 22). Cinq emplacements : **Accueil**, **Historique**, **FAB + lime** (50×50, rayon 16 → E08), **Budgets**, **Statistiques**. L’onglet actif est en couleur `accent`, graisse 600. Visible uniquement sur E05, E06, E12 et E14.

#### C02 — Toast
En bas (106 dp au-dessus du bas avec la barre d’onglets, 100 dp sinon), fond `toastBg`, point de couleur (lime = succès, ambre = budget ≥ 80 %, corail = dépassement, gris = neutre), visible 2,8 s, rôle `status`.

---

## 3. Spécification fonctionnelle

### 3.1 Gestion des dépenses et des revenus **[CONFIRMÉ]**
| Rubrique | Spécification |
|---|---|
| Quoi | Une transaction est soit une **dépense**, soit un **revenu**, avec un montant, une catégorie du même type, une description, une date et une heure. |
| Pourquoi | Base de toutes les autres fonctions (solde, budgets, statistiques, export). |
| Distinction visuelle | Revenu : « + » et vert (`income`). Dépense : « − » (U+2212) dans la couleur de texte normale, **pas en rouge**, pour réduire le stress [CONFIRMÉ, choix de design]. |
| Règles | Le montant est un entier strictement positif dans la saisie ; le signe vient du type. 9 chiffres au plus. La catégorie doit être du même type que la transaction. |
| Dépendances | Catégories (5), budgets (3.8), tableau de bord (3.10), statistiques (3.11), export (3.12). |

### 3.2 Saisie manuelle
1. **Accès** : FAB + → E08 « Saisir » → E09 ; « Ajouter … » des états vides → E08 ; la suggestion Android « Vérifier et ajouter » → E09 prérempli.
2. **Interaction** : choisir le type (Dépense par défaut) → taper le montant au pavé → choisir une catégorie (tuile, ou « Toutes » → E11) → description facultative → date « Auj. » ou « Hier » → bouton d’enregistrement.
3. **Entrées** : type, montant, catégorie, description (facultative), date (aujourd’hui ou hier).
4. **Sorties** :
   - la transaction est créée avec **l’heure courante** ;
   - si la description est vide, le titre prend le nom de la catégorie ;
   - retour à l’écran d’origine et toast « Dépense enregistrée » ou « Revenu enregistré », complété du statut du budget mensuel de la catégorie : « · Alimentation à 86 % » (ambre, à partir de 80 %) ou « · Loisirs dépassé (113 %) » (corail, à partir de 100 %).
5. **Validation** : montant > 0, sinon message et secousse.
6. **Cas limites** :
   - montant de plus de 9 chiffres : la frappe est ignorée ;
   - premier chiffre 0 ou 000 : ignoré ;
   - changer de type : la catégorie bascule sur la première catégorie active du nouveau type ;
   - budget dépassé : l’enregistrement **reste possible** [CONFIRMÉ].
7. **Non spécifié** : dates antérieures à hier (Q-05), heure modifiable (Q-06), doublons de transactions (Q-07).

### 3.3 Modification et suppression d’une transaction
- **Modification [CONFIRMÉ]** : E07 « Modifier » → E09 prérempli (type, montant, catégorie, description, jour). Type, montant, catégorie, description et date (Auj./Hier) sont modifiables ; l’heure d’origine est conservée. « Enregistrer les modifications » → E07 et toast « Transaction modifiée » (avec le statut de budget). Une catégorie **archivée** déjà associée reste sélectionnée et visible dans le formulaire [CONFIRMÉ par le prototype].
- **Suppression : non conçue.** Le brief initial demande de « corriger ou modifier » et interdit la « suppression automatique » ; la demande d’audit mentionne « editing and deletion », mais **aucune suppression manuelle n’existe** dans le design → **Q-01 (critique)**.

### 3.4 Historique des transactions
- Tri par jour décroissant, puis heure décroissante ; regroupement par jour avec le solde net du jour.
- Recherche dans la description et le nom de la catégorie (normalisation : minuscules, sans accents, espaces réduits).
- Filtres Tout / Dépenses / Revenus ; totaux conditionnels (voir E06).
- Conservation **sans limite de durée** et sans purge automatique [CONFIRMÉ].
- Non conçu : pagination ou chargement progressif, filtres par catégorie et par période, choix du mois (Q-12).

### 3.5 Catégories prédéfinies
Voir 5.1.

### 3.6 Catégories personnalisées
Voir 5.2 à 5.6.

### 3.7 Budgets hebdomadaires et mensuels
Voir 5.7 à 5.9.

### 3.8 Consommation des budgets et alertes **[CONFIRMÉ]**
| Statut | Condition (dépensé / limite) | Couleur | Texte |
|---|---|---|---|
| Dans la limite | < 80 % | `statusOk` (indigo) | « N FCFA restants » |
| Proche de la limite | ≥ 80 % et < 100 % | `statusWarn` (ambre) | « Bientôt atteint · N FCFA restants » |
| Dépassé | ≥ 100 % | `statusOver` (corail) + hachures | « Dépassé de N FCFA · la saisie reste possible » |

- **Limite souple** : aucune saisie n’est jamais bloquée [CONFIRMÉ].
- Les avertissements apparaissent : dans l’aperçu du formulaire (E09) et de la vérification vocale (E10), dans le toast après enregistrement, dans les alertes du tableau de bord (≤ 2) et sur les cartes de E12.
- Les notifications système (push) **ne sont pas conçues** (Q-16).

### 3.9 Solde du compte **[CONFIRMÉ, dernière demande]**
- Solde = somme de **tous** les revenus − somme de **toutes** les dépenses enregistrées, indépendamment de la période choisie.
- Il n’existe **aucun solde de départ** : le solde part de 0 → **Q-02 (critique)**.

### 3.10 Tableau de bord
Voir E05. Règles de calcul :
- revenus et dépenses sur la **période choisie** (semaine du lundi au dimanche, ou mois civil) ;
- reste à dépenser = Σ limites des budgets de la période − Σ dépenses dans les catégories budgétées ;
- consommation globale = Σ dépensé / Σ limites.

### 3.11 Statistiques
Voir E14.
- Revenus et dépenses par mois (6 derniers) ou par jour (7 jours de la semaine).
- Répartition par catégorie de dépense.
- Cumul mensuel comparé au mois précédent à la même date.
- Comparaison avec la semaine précédente.

Les historiques antérieurs du prototype sont fictifs [DÉMO]. Il n’y a pas de sélection de période passée (Q-12).

### 3.12 Export CSV
- **[CONFIRMÉ]** On peut exporter l’historique des transactions en CSV, depuis E06 (icône) et E15 (« Exporter l’historique »).
- **[DÉMO]** Le prototype affiche seulement un toast ; sans transaction : « Aucune transaction à exporter pour l’instant ».
- **[PROPOSÉ]** (handoff) colonnes `date, type, categorie, description, montant, devise`, séparateur `;`, UTF-8 avec BOM, nom `pandigo_transactions_AAAA-MM-JJ.csv`, feuille de partage native, toast d’échec « L’export a échoué. Réessayez. ». Le format exact et le périmètre (toutes les transactions ou une période) sont à valider (Q-11).

### 3.13 Gestion de la devise
- XOF par défaut ; liste de choix dans la configuration (XOF, XAF, EUR, USD) ; la devise est affichée en lecture seule dans Paramètres.
- **Tous les montants, partout, sont suffixés « FCFA »** dans le prototype, quelle que soit la devise choisie.
- Le format des montants (§7.6) n’a pas de décimales.
- Le multidevise « actif » (plusieurs devises simultanées, conversion) est **hors V1** [CONFIRMÉ].

Le comportement exact d’une devise autre que XOF est **non spécifié** (Q-03).

### 3.14 Fonctionnement hors ligne **[CONFIRMÉ]**
- Toutes les données (transactions, catégories, budgets, préférences) sont stockées localement ; l’app fonctionne sans réseau.
- SQLite est la base locale initiale [CONFIRMÉ par le brief].
- La structure doit rester compatible avec une **future synchronisation** (Supabase et Firebase évoqués, non choisis) [CONFIRMÉ comme contrainte, sans implémentation].
- Exception à clarifier : la reconnaissance vocale du système peut nécessiter le réseau (Q-09).

### 3.15 Code d’accès facultatif **[CONFIRMÉ]**
- **Jamais imposé** (ni à l’onboarding, ni au premier lancement).
- Activable dans E19 ; longueur **4 ou 6 chiffres** au choix ; confirmation obligatoire.
- Modification : code actuel → nouveau code → confirmation.
- Désactivation : confirmation (E23), puis code actuel ; désactive aussi la biométrie.
- 5 essais, puis blocage de 30 s **[DÉMO pour la durée ; [PROPOSÉ] dans le handoff : 30 s, 1, 5, 15 min, compteur persistant]** (Q-19).
- Code oublié : avec la biométrie, se déverrouiller puis changer le code ; **sans biométrie : non résolu** (Q-04, critique).
- **[PROPOSÉ]** Stocker un hash (PBKDF2 + sel) dans un stockage sécurisé du système, jamais en SQLite.

### 3.16 Biométrie facultative **[CONFIRMÉ]**
- Disponible seulement si un code existe **et** si l’appareil la supporte. Sinon l’option est grisée avec la raison.
- Proposée juste après la création du code (E21), ou plus tard via l’interrupteur de E19.
- Au déverrouillage : bouton biométrique, et touche biométrie sur le pavé du code.
- Libellés : iOS « Face ID » ; Android « Empreinte digitale ».

Gestion de Touch ID et de la reconnaissance faciale Android : libellés [PROPOSÉ] (Q-21).

### 3.17 Verrouillage automatique **[CONFIRMÉ]**
- Options : Immédiatement, Après 1 minute, Après 5 minutes, Après 15 minutes, Jamais.
- **Valeur initiale dans le prototype : Après 1 minute** (Q-18).
- S’applique seulement si un code est activé. Verrouillage aussi au démarrage à froid et via « Verrouiller maintenant ».
- Écran de verrouillage avec raison « Verrouillé automatiquement · {délai} ».
- **[PROPOSÉ]** Masquer le contenu dans le sélecteur d’apps quand un code est actif.

### 3.18 Présentation et configuration initiale **[CONFIRMÉ]**
Voir E02 et E03. Aucune permission demandée ; toutes les étapes sont passables ; l’arrivée se fait sur un tableau de bord vide avec ses états vides.
- Les favorites (étape 2) ordonnent les sélecteurs.
- Le budget de l’étape 3 est créé comme n’importe quel budget.

### 3.19 Apparence **[CONFIRMÉ]**
- Choix Sombre, Clair ou Système dans la configuration (étape 1) et dans Paramètres, appliqué immédiatement.
- « Système » suit le réglage du téléphone.
- La valeur par défaut avant tout choix est **à décider** : le prototype démarre en sombre, le handoff écrivait « Système » (Q-17).

### 3.20 Détection des paiements (Android) **[CONFIRMÉ comme fonction facultative]**
Voir E24 et la carte de suggestion de E05.
- L’accord passe par l’accès aux notifications d’Android.
- Chaque paiement détecté produit une **suggestion à confirmer** ; rien n’est enregistré automatiquement.
- « Ignorer » donne le toast « Suggestion ignorée ». « Vérifier et ajouter » ouvre E09 prérempli (montant, description « Paiement mobile », catégorie Alimentation [DÉMO]).

Applications ciblées, analyse du texte, catégorie proposée et notifications multiples : non spécifiés (Q-24).

---

## 4. Saisie vocale des transactions

### 4.1 Principes **[CONFIRMÉ]**
- C’est une **méthode de saisie**, pas un assistant : elle **ne sert qu’à créer une transaction**. Aucune question, aucun conseil, aucune commande de l’app.
- **Aucune transaction n’est enregistrée sans confirmation explicite.** La sortie est toujours l’écran de vérification ou le formulaire prérempli.
- Elle coexiste avec la saisie manuelle et produit **le même type de transaction**, avec les mêmes validations.
- Interface minimaliste : la **transcription en direct est l’élément central** ; pas de bulles de chat, pas d’avatar, pas de dégradés décoratifs.
- Utilisable à une main : les commandes sont dans le tiers bas de l’écran, avec un bouton central de 76 dp.

### 4.2 Accès
- E08 « Dicter ».
- Bouton micro en haut à droite de E09 (mode `new`).
- Retour à la saisie manuelle : bouton clavier en haut à droite de E10, ou « Saisir à la main » depuis l’erreur.

### 4.3 Permission micro
- **Non conçue dans le prototype** (la voix y est simulée).
- **[PROPOSÉ]** (handoff) :
  - demander les permissions micro et reconnaissance vocale au **premier tap** sur le micro, avec les textes d’usage iOS et la permission `RECORD_AUDIO` sur Android ;
  - en cas de refus, un écran « Micro non autorisé » avec « Ouvrir les réglages » et « Saisir à la main » ;
  - si la reconnaissance n’est pas disponible, masquer « Dicter ».
- Ces écrans ne sont pas dessinés (Q-22).

### 4.4 États et interactions (designés)

```mermaid
stateDiagram-v2
    [*] --> Pret
    Pret --> Ecoute : tap micro / tap exemple
    Ecoute --> Termine : tap stop / 0,9 s de silence
    Termine --> Analyse : ≈0,45 s
    Analyse --> Verification : montant trouvé
    Analyse --> Precision : catégorie trouvée, pas de montant
    Analyse --> Erreur : rien entendu
    Analyse --> Erreur : ni montant ni catégorie
    Precision --> EcoutePrecision : tap micro
    EcoutePrecision --> AnalysePrecision : tap stop / silence
    AnalysePrecision --> Verification : montant trouvé
    AnalysePrecision --> Precision : pas de montant (message)
    Precision --> FormulairePrerempli : « Saisir »
    Erreur --> Ecoute : « Réessayer »
    Erreur --> FormulaireManuel : « Saisir à la main »
    Verification --> Enregistre : « Confirmer la dépense/le revenu »
    Verification --> FormulairePrerempli : « Modifier » / tap montant
    Verification --> Pret : micro « Recommencer la dictée »
    Pret --> [*] : X / Annuler
    Verification --> [*] : X (rien n’est enregistré)
```

| État | Ce qui est affiché | Actions |
|---|---|---|
| **Prêt** | Barre haute : X · « Saisie vocale » · clavier. Grand texte gris « Dites simplement ce que vous avez dépensé ou reçu. », « Par exemple » et 4 phrases-exemples cliquables. Onde au repos (aplatie), bouton micro de 76 dp (primaire), « Touchez pour parler », « Annuler » à gauche. | Micro → Écoute ; exemple → Écoute [DÉMO : joue la phrase] ; Annuler / X → retour. |
| **Écoute** | Indicateur « ● Écoute · 0:03 » (point corail clignotant, minuteur). Transcription en **26 px**, mots qui apparaissent un à un en fondu ; **le dernier mot (provisoire) est grisé**. « Je vous écoute… » tant qu’aucun mot n’est reconnu. Onde animée (28 barres). Bouton stop (carré) avec halo pulsé, « Touchez pour terminer ». | Stop → Terminé ; arrêt automatique après 0,9 s de silence ; Annuler. |
| **Terminé** | Transcription figée, « Enregistrement terminé », bouton remplacé par un indicateur d’activité. | Automatique. |
| **Analyse** | Transcription dont les **éléments compris sont surlignés** (montant, devise, mot-clé de catégorie, date, verbe de type) ; indicateur « Analyse de votre phrase… » et 3 puces squelettes. | Automatique (≈1,4 s dans le prototype ; le handoff propose au moins 600 ms d’affichage, [PROPOSÉ]). |
| **Précision** | Phrase d’origine en petit avec ses surlignages, puces de contexte (catégorie, description), question en grand : « Combien avez-vous dépensé ? » ou « Combien avez-vous reçu ? ». Réponse vocale affichée en 26 px. | Micro (répondre) ; « Saisir » → formulaire prérempli ; Annuler. Erreur : « Je n’ai pas saisi de montant. Réessayez, par exemple « 8 000 francs ». » |
| **Erreur** | Ancienne transcription grisée et carte ambre. Rien entendu : « Je n’ai rien entendu » / « Vérifiez que le micro n’est pas couvert, puis parlez juste après avoir touché le bouton. ». Hors transaction : « Je n’ai pas reconnu de transaction » / « La saisie vocale sert uniquement à enregistrer une dépense ou un revenu. Indiquez un montant, par exemple « 2 000 francs de taxi ». ». | « Réessayer » (relance l’écoute) ; « Saisir à la main ». |
| **Vérification** | En-tête X · « Vérification » · micro (recommencer). Carte citation (transcription avec surlignages). Surtitre du type et **montant en 48** cliquable (« Touchez le montant pour le corriger »). Carte de champs : Type (sélecteur), Catégorie (5 puces + « Toutes », raison « Déduit de « déjeuner » »), Description (champ), Date (Auj. / Hier / Avant-hier), Devise « FCFA (XOF) ». Effet sur le budget. Mention « Rien n’est enregistré avant votre confirmation. ». Boutons « Modifier » (secondaire) et « Confirmer la dépense / le revenu » (primaire). | Confirmer → enregistrement, retour à l’onglet d’origine et toast « Dépense enregistrée [· statut budget] par la voix » ; Modifier ou tap sur le montant → E09 (mode `voice`) ; X → retour et toast « Saisie vocale annulée · rien n’a été enregistré ». |

### 4.5 Extraction des informations
**Designé** (logique du prototype, détaillée dans le handoff §15.5 comme parseur à règles) :

| Champ | Règle du prototype | Statut |
|---|---|---|
| Montant | Premier nombre en chiffres (« 3 500 », « 150.000 ») ; sinon nombres en lettres (un… soixante, cent(s), mille), **seulement** si « mille », « cent(s) », « franc(s) » ou « FCFA » apparaît, pour que « un taxi » ne donne pas 1 ; **jamais inventé**. | Comportement [CONFIRMÉ] ; algorithme [PROPOSÉ] |
| Type | Revenu si l’un de ces mots apparaît : reçu, gagné, touché, salaire, versement, encaissé, vendu ; sinon dépense. | [PROPOSÉ] |
| Catégorie | 1) catégorie **personnalisée active** dont le nom apparaît dans la phrase (« tontine ») ; 2) mots-clés des catégories Pandigo du type détecté (déjeuner, courses… → Alimentation ; taxi, bus… → Transport ; loyer → Logement ; cinéma → Loisirs ; électricité, facture → Factures ; vêtements → Shopping ; pharmacie → Santé ; école, cours → Éducation ; crédit, forfait → Communication ; freelance, projet → Freelance ; salaire → Salaire ; vente → Commerce ; dividende → Investissements). Une catégorie archivée est ignorée. Par défaut (si seul le montant est trouvé) : Alimentation pour une dépense, Autres revenus pour un revenu. | Comportement [CONFIRMÉ] ; listes de mots et valeurs par défaut [PROPOSÉ] (Q-23) |
| Description | Texte après « pour (le, la, les, l’, un, une, des, du, mon, ma, mes) » s’il ne commence pas par un chiffre ; sinon un libellé lié au mot-clé (« Course en taxi », « Courses ») ; sinon le nom de la catégorie. Initiale en majuscule. | [PROPOSÉ] |
| Date | « avant-hier » → J−2 ; « hier » → J−1 ; sinon aujourd’hui (« ce matin » reste aujourd’hui). | [PROPOSÉ] |
| Devise | Toujours la devise de l’app (FCFA/XOF). « francs » est reconnu comme marqueur de montant. | [À DÉCIDER] Q-03 |

**Résultats attendus pour les exemples du brief** (testés dans le prototype) :

| Phrase | Type | Montant | Catégorie | Description | Résultat |
|---|---|---|---|---|---|
| J’ai dépensé 3 500 francs pour le déjeuner avec mes collègues. | Dépense | 3 500 | Alimentation | Déjeuner avec mes collègues | Vérification |
| J’ai pris un taxi ce matin pour 2 000 francs. | Dépense | 2 000 | Transport | Course en taxi | Vérification |
| J’ai reçu 150 000 francs pour mon projet freelance. | Revenu | 150 000 | Freelance | Projet freelance | Vérification |
| J’ai acheté des courses. | Dépense | — | Alimentation | Courses | Précision → « Huit mille francs » = 8 000 |
| Combien j’ai dépensé ce mois-ci ? | — | — | — | — | Erreur « pas de transaction » |
| J’ai payé la tontine 10 000 francs (catégorie personnalisée) | Dépense | 10 000 | Tontine | Tontine | Vérification |

### 4.6 Ambiguïtés et décisions ouvertes
- Moteur de reconnaissance (sur l’appareil ou dans le cloud) et respect du hors ligne : Q-09 (critique).
- Plusieurs montants dans une phrase, ou une phrase décrivant plusieurs transactions : non traité (Q-25).
- Faible confiance de la reconnaissance ou de l’analyse : pas d’état dédié (Q-25).
- Durée maximale d’écoute ([PROPOSÉ] 30 s) et interruptions (appel, arrière-plan) : [PROPOSÉ] dans le handoff, non designé.
- Langues et accents : français uniquement ; le wolof et les autres langues locales ne sont pas abordés (Q-28).

---

## 5. Catégories et budgets

### 5.1 Catégories prédéfinies **[CONFIRMÉ]**
| Type | Catégories (icône, couleur) |
|---|---|
| Dépense (9) | Alimentation (courses, orange), Transport (véhicule, bleu), Logement (maison, brun), Santé (cœur, jaune), Loisirs (billet, rose), Shopping (sac, violet), Éducation (livre, cyan), Factures (éclair, turquoise), Communication (téléphone, ardoise) |
| Revenu (5) | Salaire (mallette, vert), Freelance (ordinateur, indigo), Commerce (boutique, turquoise), Investissements (croissance, jaune), Autres revenus (points, ardoise) |

- Le **nom** d’une catégorie prédéfinie n’est pas modifiable ; son icône et sa couleur le sont ; elle peut être archivée.
- Les correspondances avec le brief anglais sont des choix de traduction faits pendant la conception : Housing → Logement, Entertainment → Loisirs, Utilities → Factures, Business → Commerce.

### 5.2 Catégories personnalisées **[CONFIRMÉ]**
- Création depuis E16 (+, ou l’état vide) et depuis le sélecteur pendant une saisie (E11 « + Nouvelle »).
- Champs : **type** (dépense ou revenu), **nom** (1 à 24 caractères), **icône** (22 au choix), **couleur** (11 au choix).
- Valeurs par défaut à la création : dépense = icône Courses et couleur Indigo ; revenu = icône Travail et couleur Vert.
- Données d’exemple [DÉMO] : Tontine (groupe, violet), Sport (haltère, cyan), Voyage (avion, brun, archivée).

### 5.3 Séparation dépenses / revenus **[CONFIRMÉ]**
- Chaque catégorie a un type ; les sélecteurs (E09, E10, E11) ne proposent que les catégories **actives du type de la transaction**. Les budgets ne portent que sur des catégories de dépense.
- Le type est **immuable** après la création. À l’édition, la mention dit « Le type d’une catégorie existante ne change pas : vos opérations restent cohérentes. ». Pendant une création depuis une saisie, le type est imposé (« Défini par la transaction en cours de saisie. »).

### 5.4 Création et modification (E17) **[CONFIRMÉ]**
| Élément | Spécification |
|---|---|
| Aperçu | Pastille de 68 dp (teinte à 16 %), nom (ou « Nom de la catégorie » grisé), badge du type. |
| Type | Sélecteur Dépense / Revenu (création libre uniquement). |
| Nom | Champ « Ex. Tontine, Abonnement, Location », 24 caractères au plus, compteur « n/24 ». Prédéfinie : champ en lecture seule et « Le nom des catégories Pandigo n’est pas modifiable. L’icône et la couleur, si. ». |
| Icône | Grille de 6 colonnes (22 icônes : courses, véhicule, maison, santé, billet, sac, livre, énergie, téléphone, groupe, sport, voyage, cadeau, café, animal, outil, musique, travail, ordinateur, boutique, croissance, autre), chacune avec un libellé d’accessibilité. |
| Couleur | 11 pastilles de 36 dp : orange, bleu, rose, turquoise, violet, jaune, vert, cyan, indigo, brun, ardoise (valeurs claire et sombre au §8.1). |
| Validation | Nom vide : « Donnez un nom à la catégorie. » ; doublon (§5.5). |
| Résultat | Création → E16 sur l’onglet du type, toast « Catégorie « X » créée ». Depuis une saisie : la catégorie est sélectionnée et on revient à E09 ou E10. Modification → toast « Catégorie modifiée ». |

### 5.5 Anti-doublon **[CONFIRMÉ]**
- On compare les noms normalisés (minuscules, sans accents, espaces réduits) **dans le même type, archivées comprises**.
- Message : « « Voyage » existe déjà dans vos dépenses, parmi les archivées. » (ou sans « parmi les archivées »).
- Si l’existante est archivée : bouton « Restaurer « Voyage » plutôt ». Si elle est active et qu’on vient d’une saisie : « Utiliser « … » ».
- Le même nom dans des types différents est **autorisé** (par exemple une dépense « Location » et un revenu « Location ») [INFÉRÉ de la règle « par type »] (Q-26).

### 5.6 Archivage, restauration et historique **[CONFIRMÉ]**
- **Pas de suppression de catégorie.** Archiver demande une confirmation (E18).
- Une catégorie archivée **disparaît des sélecteurs** (E09, E10, E11, E13, configuration) et des mots-clés vocaux.
- Elle reste **visible** sur ses transactions passées : historique, détail (« (archivée) »), statistiques, tableau de bord.
- **Le budget lié est conservé** et continue d’être calculé et affiché (Q-27).
- Restauration depuis E16 › Archivées, ou depuis le message de doublon.
- Une transaction déjà rattachée à une catégorie archivée peut être modifiée et garder cette catégorie.

### 5.7 Sélection de catégorie pendant une saisie **[CONFIRMÉ]**
- E09 : 6 tuiles + « Toutes ». E10 : 5 puces (la catégorie déduite en premier) + « Toutes ». « Toutes » ouvre E11.
- Ordre : catégories **favorites** (configuration) d’abord, puis l’ordre de référence.
- La modification des favorites après la configuration n’est **pas conçue** (Q-15).

### 5.8 Création de budgets **[CONFIRMÉ]**
- Un budget = une **catégorie de dépense** + une **période** (hebdomadaire ou mensuelle) + une **limite** (> 0).
- **Au plus un budget par catégorie et par période** : une catégorie déjà suivie est désactivée, avec « déjà suivi ». Une catégorie peut donc avoir un budget hebdomadaire **et** un budget mensuel.
- Création possible via E13 et via la configuration (étape 3).
- Semaine : du lundi au dimanche [CONFIRMÉ par l’affichage « Début de semaine : Lundi »]. Mois : mois civil [INFÉRÉ].
- Non conçu : modification de la limite, suppression ou pause d’un budget, report du solde non dépensé, budget global sans catégorie, budget sur un revenu (Q-08, Q-29).

### 5.9 Dépassement d’un budget **[CONFIRMÉ]**
- La saisie **n’est jamais bloquée**.
- Le formulaire et la vérification vocale préviennent avant d’enregistrer (« Dépassement de N FCFA. Vous pouvez quand même enregistrer. »).
- Le toast indique « · {Cat} dépassé (N %) ».
- La carte du budget devient corail : bordure, % en corail, barre avec surplus hachuré, « Dépassé de N FCFA · la saisie reste possible ».
- Une alerte apparaît en tête du tableau de bord.
- Le reste à dépenser du tableau de bord peut devenir « Budgets dépassés de X » (en corail).
- L’aperçu d’effet (formulaire, vérification vocale, détail) et le toast ne tiennent compte que du **budget mensuel**, même si un budget hebdomadaire existe (Q-29).

---

## 6. Parcours utilisateurs et navigation

### 6.1 Carte de navigation

```mermaid
flowchart TD
    A[Lancement] --> SPL[E01 Splash]
    SPL -->|1re utilisation| ONB[E02 Présentation 1→2→3]
    ONB -->|Passer / Entrer| SET[E03 Configuration 1→2→3]
    SET -->|Terminer / Passer| HOME
    SPL -->|code activé| LOCK[E04 Déverrouillage]
    SPL -->|sinon| HOME
    LOCK -->|succès| HOME

    subgraph TABS[Barre d’onglets C01]
      HOME[E05 Tableau de bord]
      TX[E06 Historique]
      BUD[E12 Budgets]
      ST[E14 Statistiques]
    end

    HOME -->|engrenage| SETG[E15 Paramètres]
    HOME -->|ligne budget / alertes| BUD
    HOME -->|Analyser| ST
    HOME -->|Tout voir| TX
    HOME -->|transaction| DET
    HOME -->|Créer un budget| NB
    HOME -->|Vérifier et ajouter Android| FORM

    TABS -->|FAB +| ENTRY[E08 Nouvelle transaction]
    ENTRY -->|Saisir| FORM[E09 Formulaire]
    ENTRY -->|Dicter| VOICE[E10 Saisie vocale]
    FORM -->|micro| VOICE
    VOICE -->|clavier / Saisir à la main| FORM
    VOICE -->|Modifier / Saisir| FORM
    FORM -->|Toutes| PICK[E11 Sélecteur de catégorie]
    VOICE -->|Toutes| PICK
    PICK -->|+ Nouvelle| CATE[E17 Éditeur de catégorie]

    TX --> DET[E07 Détail]
    DET -->|Modifier| FORM
    BUD -->|+ / Créer| NB[E13 Nouveau budget]

    SETG --> CATS[E16 Catégories]
    CATS --> CATE
    CATE -->|Archiver| ARC[E18 Confirmation d’archivage]
    SETG --> SEC[E19 Confidentialité et sécurité]
    SEC --> PIN[E20 Code : créer / modifier / désactiver]
    PIN -->|création + biométrie dispo| BIO[E21 Biométrie]
    SEC -->|interrupteur biométrie| BIO
    SEC --> ALS[E22 Verrouillage automatique]
    SEC -->|désactiver| DIS[E23 Confirmation]
    DIS --> PIN
    SEC -->|Verrouiller maintenant| LOCK
    SETG -->|Android| NOTIF[E24 Détection des paiements]
    NOTIF -->|Autoriser| HOME
```

### 6.2 Parcours

**A. Premier lancement**
| # | Écran | Action | Résultat |
|---|---|---|---|
| 1 | E01 | (attente de 2,2 s ou tap) | → E02 page 1 |
| 2 | E02 p.1 | « Commencer » | → page 2 |
| 3 | E02 p.2 | « Suivant » (ou « Passer » → étape 6) | → page 3 |
| 4 | E02 p.3 | « Entrer dans Pandigo » | → E03 étape 1 |
| 5 | E03 é.1 | Garder XOF, choisir l’apparence → « Continuer » (ou « Passer la configuration » → étape 9) | → étape 2 |
| 6 | E03 é.2 | Toucher 0 à n catégories → « Continuer » / « Passer » | → étape 3 |
| 7 | E03 é.3 | Période, catégorie, limite → « Créer ce budget et commencer » | Budget créé |
| 8 | (variante) | « Commencer sans budget » / « Passer » | Pas de budget |
| 9 | E05 | Squelette de 750 ms, puis tableau de bord vide et toast de bienvenue | Fin |

**B. Créer une dépense manuellement**
FAB + → E08 « Saisir » → E09 : taper le montant → tuile de catégorie (ou « Toutes » → E11) → description (facultative) → « Auj. » ou « Hier » → regarder l’aperçu du budget → « Enregistrer la dépense » → retour à l’onglet d’origine avec un toast (et le statut du budget).

**C. Créer une dépense à la voix**
FAB + → E08 « Dicter » → E10 Prêt → micro → Écoute (mots en direct) → stop ou silence → Terminé → Analyse (surlignages) → Vérification : contrôler et corriger le type, la catégorie, la description, la date (tap sur le montant ou « Modifier » pour corriger le montant dans E09) → « Confirmer la dépense » → retour et toast « … par la voix ». Variantes : montant manquant → Précision (répondre ou « Saisir ») ; erreur → « Réessayer » ou « Saisir à la main » ; X à tout moment → rien n’est enregistré.

**D. Enregistrer un revenu**
Manuel : FAB + → « Saisir » → E09 sélecteur **Revenu** (la catégorie devient Salaire ou la première favorite des revenus) → montant → catégorie de revenu → « Enregistrer le revenu ». Vocal : « J’ai reçu 150 000 francs pour mon projet freelance » → vérification (Revenu, Freelance) → « Confirmer le revenu ».

**E. Créer une catégorie personnalisée**
Depuis les paramètres : E05 engrenage → E15 › Catégories → E16 (onglet du type) → + → E17 : nom, icône, couleur (type modifiable) → « Créer la catégorie » → E16 et toast. En cas de doublon : message et éventuellement « Restaurer « … » plutôt ».
Depuis une saisie : E09 « Toutes » → E11 → (recherche) « + Nouvelle » / « Créer « … » » → E17 (type imposé) → « Créer la catégorie » → retour à E09 avec la catégorie sélectionnée.

**F. Créer un budget mensuel**
Onglet Budgets → sélecteur « Mensuels » → + → E13 : « Mensuel », catégorie (non suivie), limite (ou raccourci), lire l’aperçu « Déjà dépensé… » → « Créer le budget » → E12 et toast. Autres accès : la ligne « Créer un budget » de E05 sans budget, et l’étape 3 de la configuration.

**G. Consulter les statistiques**
Onglet Statistiques (ou « Analyser » sur E05) → Mois : barres sur 6 mois, répartition, cumul comparé au mois précédent ; Semaine : barres par jour, répartition, comparaison avec la semaine précédente.

**H. Exporter l’historique**
Onglet Historique → icône d’export, ou E15 › Données › « Exporter l’historique » → [PROPOSÉ] génération du CSV et feuille de partage → toast « Export CSV prêt · N transactions ». Sans données : toast « Aucune transaction à exporter pour l’instant ».

**I. Activer le code**
E15 › Confidentialité et sécurité → E19 « Activer un code d’accès » (ou interrupteur) → E20 : (lien « Utiliser un code à 6 chiffres » au besoin) saisir → confirmer (si différent : erreur et recommencer) → E21 : « Activer Face ID / l’empreinte » (vérification puis coche) ou « Plus tard » → E19 et toast → ajuster le **verrouillage automatique** (E22) au besoin.

**J. Déverrouiller par la biométrie**
Ouverture de l’app (ou retour après le délai) → E01 → E04 mode biométrique → « Déverrouiller avec Face ID » → « Vérification… » → coche « Déverrouillé » → E05 (squelette). Secours : « Utiliser le code » → pavé (la touche biométrie revient au mode biométrique).

---

## 7. Données et règles métier

> Cette section décrit **les informations à gérer**. Les attributs sont présentés comme des **besoins** ; le schéma SQL du handoff (`HANDOFF.md` §7) reste une **[PROPOSITION]**.

### 7.1 Transaction
| Attribut | Description | Statut |
|---|---|---|
| Identifiant | Unique ; le handoff propose un UUID (en vue de la synchronisation) | [INFÉRÉ] / format [PROPOSÉ] |
| Type | Dépense ou revenu (dans le prototype : signe du montant) | [CONFIRMÉ] |
| Montant | Entier positif saisi, 9 chiffres au plus ; stockage signé ou type séparé à décider | [CONFIRMÉ] / stockage [PROPOSÉ] |
| Devise | Devise de l’app | [À DÉCIDER] Q-03 |
| Catégorie | Référence à une catégorie **du même type** ; conservée même si la catégorie est archivée | [CONFIRMÉ] |
| Description | Texte facultatif ; si vide, le nom de la catégorie | [CONFIRMÉ] |
| Date | Jour de l’opération (aujourd’hui ou hier en saisie manuelle ; jusqu’à avant-hier à la voix) | [CONFIRMÉ] (portée Q-05) |
| Heure | Heure de création, non modifiable dans le design | [CONFIRMÉ] (Q-06) |
| Source | Manuelle, vocale, suggestion de notification (le toast distingue la voix) | [INFÉRÉ] |
| Dates techniques | Création et modification ; suppression logique éventuelle | [PROPOSÉ] (Q-01) |

Contraintes : jamais de suppression automatique [CONFIRMÉ] ; catégorie et type cohérents [CONFIRMÉ].

### 7.2 Catégorie
| Attribut | Description | Statut |
|---|---|---|
| Identifiant ; clé de référence pour les prédéfinies | — | [INFÉRÉ] |
| Nom | 1 à 24 caractères ; non modifiable pour une prédéfinie | [CONFIRMÉ] |
| Nom normalisé | Pour l’anti-doublon | [INFÉRÉ] |
| Type | Dépense ou revenu, **immuable** | [CONFIRMÉ] |
| Icône | Parmi 22 | [CONFIRMÉ] |
| Couleur | Clé de palette parmi 11 (pas de couleur libre) | [CONFIRMÉ] |
| Prédéfinie ou personnalisée | — | [CONFIRMÉ] |
| Favorite | Issue de la configuration ; ordonne les sélecteurs | [CONFIRMÉ] |
| Archivée | Booléen ou date | [CONFIRMÉ] |
| Ordre d’affichage | Ordre de référence ; réordonnancement non conçu | [INFÉRÉ] |

Contraintes : unicité (type, nom normalisé), archivées comprises [CONFIRMÉ] ; aucune suppression [CONFIRMÉ].

### 7.3 Budget
| Attribut | Description | Statut |
|---|---|---|
| Catégorie | Catégorie **de dépense** | [CONFIRMÉ] |
| Période | Hebdomadaire ou mensuelle | [CONFIRMÉ] |
| Limite | Entier > 0, 9 chiffres au plus | [CONFIRMÉ] |
| Unicité | (catégorie, période) | [CONFIRMÉ] |
| Valeurs calculées | Dépensé sur la période en cours, %, statut, reste | [CONFIRMÉ] |
| Historique des périodes passées, report | Non conçus | [À DÉCIDER] Q-08, Q-29 |

### 7.4 Devise
Code (XOF, XAF, EUR, USD), libellé, abréviation affichée (« FCFA (XOF) »). Une seule devise active. [CONFIRMÉ pour la liste ; usage Q-03]

### 7.5 Préférences utilisateur
| Préférence | Valeurs | Statut |
|---|---|---|
| Première utilisation terminée | oui / non | [CONFIRMÉ] |
| Devise | XOF par défaut | [CONFIRMÉ] |
| Apparence | Sombre / Clair / Système (défaut Q-17) | [CONFIRMÉ] |
| Catégories favorites | Liste | [CONFIRMÉ] |
| Alertes de budget | oui (défaut) / non | [CONFIRMÉ] |
| Début de semaine | Lundi (affiché, non modifiable) | [CONFIRMÉ] (Q-14) |
| Détection des paiements (Android) | non (défaut) / oui | [CONFIRMÉ] |
| Période du tableau de bord, des statistiques, des budgets | Mois par défaut ; mémorisation non spécifiée | [À DÉCIDER] Q-35 |

### 7.6 Sécurité
| Donnée | Valeurs | Statut |
|---|---|---|
| Code activé | oui / non (défaut non) | [CONFIRMÉ] |
| Longueur du code | 4 / 6 | [CONFIRMÉ] |
| Code | Ne doit pas être stocké en clair ; méthode [PROPOSÉ] | [INFÉRÉ] |
| Biométrie activée | oui / non, seulement avec un code | [CONFIRMÉ] |
| Verrouillage automatique | immediate / 1m / 5m / 15m / never (défaut 1m dans le prototype) | [CONFIRMÉ] (Q-18) |
| Essais restants, fin du blocage | Compteur | [CONFIRMÉ] / persistance [PROPOSÉ] |

### 7.7 Suggestion de paiement détecté (Android)
Montant, source (application), date et heure, statut (en attente, acceptée, ignorée), transaction liée. [INFÉRÉ du design ; [PROPOSÉ] dans le handoff]

### 7.8 Règles métier confirmées (liste)
1. Le type d’une transaction et celui de sa catégorie sont identiques.
2. Montant > 0, au plus 9 chiffres.
3. La description est facultative ; par défaut, le nom de la catégorie.
4. Aucune transaction n’est enregistrée par la voix ou la détection sans confirmation.
5. Aucune suppression automatique de l’historique.
6. Les budgets ne portent que sur des catégories de dépense ; au plus un par (catégorie, période).
7. Seuils : avertissement à 80 %, dépassement à 100 % ; limite souple, jamais bloquante.
8. Solde = Σ revenus − Σ dépenses, toutes périodes.
9. Reste à dépenser = Σ limites − Σ dépensé dans les catégories budgétées de la période.
10. Semaine du lundi au dimanche.
11. Catégories : 1 à 24 caractères, unicité par type (archivées comprises), type immuable, nom des prédéfinies non modifiable, archivage sans suppression, historique conservé.
12. Les sélecteurs ne proposent que les catégories actives du bon type, favorites en premier.
13. Le code et la biométrie sont facultatifs et jamais imposés ; la biométrie exige un code.
14. Le code ne chiffre pas les données, et l’app ne doit pas le prétendre.
15. Voix : ne jamais inventer de montant ; demander une précision si la catégorie est comprise sans montant ; erreur si rien n’est compris.
16. Totaux de l’historique selon le filtre (dépenses seules, revenus seuls, ou les deux).

### 7.9 Formats d’affichage **[CONFIRMÉ par le prototype]**
- Montant : séparateur des milliers **U+202F** (espace fine insécable), aucune décimale, signe moins typographique **« − » (U+2212)**, « + » pour les revenus, suffixe « FCFA » plus petit et en gris.
- Dates : « Aujourd’hui · sam. 14 nov. », « Hier · ven. 13 nov. », « Jeu. 12 nov. » ; détail : « Sam. 14 nov. 2026 · 12:40 ».

---

## 8. Design system et spécifications d’interface

### 8.1 Couleurs (valeurs exactes du prototype et de `design-tokens.json`)
| Token | Sombre | Clair | Usage |
|---|---|---|---|
| bg | #0A0A0F | #F5F5F8 | Fond d’écran |
| surface | #15151C | #FFFFFF | Cartes, champs |
| surface2 | #1E1E27 | #F0F0F5 | Tuiles internes |
| segTrack | #15151C | #E7E7EE | Piste du sélecteur segmenté |
| line / line2 | #23232E / #2A2A36 | #ECECF2 / #DCDCE5 | Séparateurs, bordures |
| track | #2A2A36 | #E6E6EE | Fond des barres |
| text / text2 / text3 / text4 | #F3F3F7 / #C4C4D2 / #A3A3B3 / #868696 | #0E0E14 / #34343F / #5B5B6B / #6E6E7E | Hiérarchie du texte |
| placeholder | #4A4A5A | #B4B4C2 | Montant vide |
| primary | #5E55F2 | #5E55F2 | Boutons principaux (texte blanc) |
| accent | #9C96FF | #4B42DE | Liens, onglet actif, icônes |
| chipBg / chipFg | #2B2766 / #C9C6FF | #E8E6FF / #3F36C9 | Puces actives, surlignage des entités |
| spark (lime) | #D4F25C | #D4F25C | FAB, curseur, point du logo, confirmations (icône #0A0A0F) |
| income | #57D9A3 | #14855A | Revenus |
| expenseBar | #7C74FF | #6D64F5 | Barres de dépenses (statistiques) |
| statusOk | #9C96FF | #5E55F2 | Budget dans la limite |
| statusWarn / warnBg | #F5B13D / #2A2213 | #A86A00 / #FFF4DD | Budget ≥ 80 % |
| statusOver / overText / overBg / overLine / hatch | #FF6B5B / #FF8E81 / #2A1614 / #4A2622 / #5A2A26 | #D23F31 / #C4382B / #FDECEA / #F5C7C1 / #F7C9C3 | Dépassement, erreurs |
| goodBg | #13261E | #E3F6EC | Badge d’évolution favorable |
| segOn / segOnFg | #F3F3F7 / #0A0A0F | #FFFFFF / #0E0E14 | Segment actif |
| toastBg / toastFg | #F3F3F7 / #0A0A0F | #0E0E14 / #F5F5F8 | Toast |
| skeleton / highlight | #17171F / #24242F | #ECECF2 / #F7F7FA | Chargement |

**Palette des catégories** (clé : sombre / clair) : orange #F59E5B / #E0782A · blue #4FA3F7 / #2F7FD6 · pink #E66BA8 / #CF4A8D · teal #3CC6B0 / #169C86 · violet #A78BFA / #7B5BE0 · yellow #F4D35E / #B8930A · green #57D9A3 / #14855A · cyan #38BDF8 / #0E8FC7 · indigo #8B85FF / #5E55F2 · brown #C8946A / #9A6532 · slate #8A93A6 / #677085. « Autres » (rest) : #4A4A5A / #B4B4C2. Pastille d’icône : couleur à **16 %** ; tuile sélectionnée : **12 à 14 %** avec une bordure pleine de 2 dp.

**Marque** : indigo #5E55F2, lime #D4F25C, encre #0A0A0F. Logo : un « P » dont la boucle est un anneau de budget à 300°, avec un point lime en bout d’arc (`assets/brand/pandigo_mark.svg`, `pandigo_glyph.svg`).

### 8.2 Typographie
| Style | Famille | Taille / interligne / graisse | Usage |
|---|---|---|---|
| amountHero | Space Grotesk | 56 / 1.0 / 600 (−0.03em) | Montant en saisie |
| amount Vérification | Space Grotesk | 48 / 1.0 / 600 | Montant vocal |
| amount Détail | Space Grotesk | 44 / 1.0 / 600 | E07 |
| Solde | Space Grotesk | 40 / 1.05 / 600 | E05 |
| titleLarge | Space Grotesk | 32 / 40 px / 700 (−0.02em) | Titres d’écran |
| titleOnboarding | Space Grotesk | 28 / 1.15 / 700 | Présentation, configuration |
| titleMedium (h2) | Space Grotesk | 18 / 1.3 / 600 | Titres de carte |
| Question vocale | Space Grotesk | 30 / 1.2 / 600 | Précision |
| Transcription | Inter | 26 / 1.35 / 500 (−0.01em) | Saisie vocale |
| body | Inter | 15 / 1.47 / 500 | Lignes, libellés |
| subtle | Inter | 13 / 1.38 / 400 | Sous-titres |
| button | Inter | 16 / 600 | Boutons |
| overline | Inter | 11 / 600, majuscules, +0.08em | Surtitres |
| tabLabel | Inter | 10 / 500 (600 actif) | Onglets |

Les chiffres tabulaires sont obligatoires sur tous les montants. Polices : Inter et Space Grotesk, à embarquer [PROPOSÉ].

### 8.3 Espacements, rayons, ombres, tailles
- **Espacements** : 4, 8, 12, 16, 20, 24, 32 ; marge d’écran 20 (24 sur la présentation, la configuration et les codes) ; padding des cartes 16 à 20 ; écart entre sections 14 à 16.
- **Rayons** : 6 (puce de légende), 10 (puces), 11 (pastille d’icône), 12 (tuiles internes), 14 (champs, boutons, touches, tuiles de catégorie), 16 (cartes), 20 (feuilles, haut), 22 (barre d’onglets), 36 (touches du code).
- **Ombres** : aucune en sombre (l’élévation passe par les surfaces) ; en clair, `0 1px 2px rgba(14,14,20,.05)` sur les cartes et `0 1px 3px rgba(14,14,20,.12)` sur le segment actif ; les feuilles ont `0 -8px 30px rgba(0,0,0,.25)` ; le toast `0 8px 24px rgba(0,0,0,.3)`.
- **Tailles** : cible tactile ≥ 44 ; bouton 54 ; champ 50 ; sélecteur segmenté 44 ; puce 36 ; pastille d’icône 38 ; tuile de catégorie 74×72 ; touche de pavé 52 ; touche de code 72 ; micro 76 ; FAB 50 ; barre d’onglets 66 ; barre de progression de budget 8 (10 pour le résumé) ; anneau du tableau de bord 46 ; anneau des statistiques 168.

### 8.4 Mouvement
- Entrée d’écran : 280 ms (fondu et +6 dp).
- Feuille : 340 ms, `cubic(0.2,0.8,0.2,1)`, +48 dp.
- Sélecteur segmenté : 200 ms.
- Toast : 2,8 s.
- Secousse d’erreur : 420 ms.
- Pulsation biométrique : 1 s.
- Arc du splash : 1,1 s.
- Reflet du squelette : 1,3 s.
- Mot transcrit : 340 ms (opacité, flou de 5 px vers 0, +5 dp).
- Onde : 0,9 s en boucle.
- Halo du bouton d’enregistrement : 1,2 s.

### 8.5 Icônes
Trait de 2 px, extrémités arrondies, grille de 24 (style « lucide », dessinées pour le projet). Ni émoji ni logo tiers [CONFIRMÉ]. Jeu de catégorie de 23 dessins dans `CatIcon` (22 au choix + « grille »).

### 8.6 Composants réutilisables (inventaire)
| Composant | Où | Spécification résumée |
|---|---|---|
| Carte | Partout | `surface`, rayon 16, ombre légère en clair |
| Sélecteur segmenté | Période, type, thème, onglets de catégorie | Piste avec padding de 4, segment actif `segOn` rayon 9, 36 à 44 dp |
| Puce / chip filtre | E06, raccourcis, dates | 36 dp, rayon 10, active `chipBg` / `chipFg` |
| Bouton icône | En-têtes | 44×44, rayon 14 ; variante primaire |
| Bouton primaire / secondaire / texte | Partout | 54 dp, rayon 14 ; secondaire avec bordure `line2` ; texte 48 dp en `text3` |
| Champ texte | Description, recherche, nom, limite | 50 dp, rayon 14, bordure `line2`, `primary` au focus, `over` en erreur |
| Affichage du montant + curseur | E09 | 56, curseur lime |
| Pavé du montant | E09 | 3 colonnes, 52 dp, 1-9 / 000 / 0 / ⌫ |
| Pavé du code + points | E04, E20 | Touches rondes de 72, 4 ou 6 points |
| Pastille d’icône de catégorie (`CatIcon`) | Lignes | 38, teinte à 16 % |
| Tuile de catégorie | E09, E11, E13, configuration | 74×72 (ou adaptée à la grille), bordure de 2 si sélectionnée |
| Puce de catégorie | E10, configuration (budget) | 36 à 40 dp avec icône de 16 |
| Ligne de transaction | E05, E06 | ≥ 62 dp, montant signé |
| En-tête de jour | E06 | Surtitre + solde du jour |
| Barre de budget | E12, E09, E10, E07 | 8 dp, statut, hachures, repère du jour |
| Carte de budget | E12 | Voir E12 |
| Anneau de consommation | E05 | Dégradé conique |
| Barre empilée | E05 | 14 dp, 4 catégories + Autres |
| Anneau de répartition | E14 | 168 dp, épaisseur 22 |
| Barres appariées | E14 | Revenus / dépenses |
| Courbe cumulée | E14 | Ligne de 2,5, aire à 14 %, pointillés pour la période précédente |
| Ligne d’alerte | E05 | Point de statut + textes |
| Toast | Global | Voir C02 |
| Barre d’onglets + FAB | Global | Voir C01 |
| Interrupteur | E15, E19 | 46×28, pastille de 22 |
| Ligne de réglage | E15, E19 | ≥ 54 dp |
| Liste radio | E03, E22 | Anneau de 22 / point de 10 |
| Feuille du bas (dialogue / alerte) | E08, E11, E18, E22, E23 | Fond assombri, poignée de 36×5, rayon 20 |
| Barre de progression à segments | E02, E03 | 3 segments de 4 dp |
| État vide | E05, E06, E12, E16 | Pastille de 48 à 56, titre, texte, bouton |
| État d’erreur | E05 | Pastille `overBg` |
| Squelette | E05, E10 | Reflet animé |
| Carte de suggestion (Android) | E05 | Bordure `chipBg` |
| Éléments vocaux | E10 | Indicateur d’enregistrement, transcription, surlignage, onde, bouton micro / stop, exemples, invite de précision, carte d’erreur, vérification |

### 8.7 Cohérence iOS / Android **[CONFIRMÉ]**
Un seul design, rendu par des widgets maison :
- pas d’ondulation Material, pas d’AppBar Material, pas de widgets Cupertino natifs pour les éléments visibles ;
- transitions identiques sur les deux plateformes ;
- seules différences admises : les libellés biométriques (Face ID / empreinte), la présence de la détection des notifications (Android) et les composants système (dialogues de permission, partage, réglages).

### 8.8 Écarts de valeurs
Voir l’annexe A. Le fichier `pandigo_theme.dart` associe encore **une couleur fixe à chaque catégorie** et ne gère ni la palette de 11 couleurs ni les nouvelles catégories (Logement, Éducation, Commerce, Investissements) : il faut l’aligner.

---

## 9. Périmètre et feuille de route

### 9.1 V1 — périmètre d’implémentation **[CONFIRMÉ]**
1. Saisie manuelle des dépenses et revenus.
2. Saisie vocale avec confirmation obligatoire.
3. Catégories prédéfinies et personnalisées (dont l’archivage).
4. Budgets hebdomadaires et mensuels.
5. Indicateurs de consommation et alertes (80 % / 100 %), limites souples.
6. Historique des transactions (recherche, filtres, détail, modification).
7. Tableau de bord (solde, période, budgets, répartition, récentes).
8. Statistiques et graphiques.
9. Export CSV.
10. Stockage local hors ligne (SQLite).
11. Code facultatif (4 ou 6 chiffres) et biométrie, verrouillage automatique.
12. Présentation en 3 écrans et configuration facultative (devise, apparence, favorites, premier budget).
13. Thèmes sombre, clair et système.
14. Android : détection facultative des paiements via les notifications (suggestions à confirmer).

### 9.2 V1.x — améliorations prévues (hors itération en cours) **[CONFIRMÉ]**
- « Safe-to-Spend » (estimation de ce qu’on peut raisonnablement dépenser).
- Insights financiers plus avancés.

### 9.3 V2 — développements futurs **[CONFIRMÉ]**
- Assistant financier conversationnel (IA).
- Questions en langage naturel sur l’historique.
- Conseils budgétaires personnalisés.
- Rapports en langage naturel.
- Actions de l’app commandées à la voix.
- Analyse financière avancée par IA.
- Synchronisation cloud (Supabase et Firebase évoqués, non choisis).
- Intégrations avancées.

Wave et Orange Money au-delà de la lecture des notifications : rien n’est décidé (Q-24, Q-37).

### 9.4 Non classé (ni V1, ni planifié)
Comptes multiples, partage, multidevise actif, sauvegarde et restauration, rappels et notifications push, widgets, langues autres que le français (Q-02, Q-10, Q-16, Q-28).

---

## 10. Considérations techniques pour la passation

| # | Exigence (implicite ou explicite) | Ce que l’équipe doit supporter | Approche suggérée dans le handoff [PROPOSÉ] |
|---|---|---|---|
| T1 | Application Flutter iOS et Android [CONFIRMÉ] | Une base de code ; rendu identique ; composants maison | `MaterialApp` comme simple conteneur, `ThemeExtension` (`PdgColors`, `PdgTextStyles`) déjà rédigées |
| T2 | Local et hors ligne [CONFIRMÉ] | Toutes les fonctions sans réseau ; démarrage rapide | — |
| T3 | Persistance locale, SQLite [CONFIRMÉ] | Transactions, catégories, budgets, préférences ; migrations ; intégrité (type, unicité) | `drift` ou `sqflite` ; schéma du handoff §7 |
| T4 | Compatibilité future avec la synchronisation [CONFIRMÉ comme contrainte] | Identifiants globaux, dates de modification, suppressions logiques éventuelles | UUID, `updated_at`, `deleted_at` |
| T5 | Export CSV [CONFIRMÉ] | Générer un fichier, le partager | `csv` + `share_plus` ; format en Q-11 |
| T6 | Reconnaissance vocale [CONFIRMÉ] | Transcription en direct (résultats partiels), niveau sonore pour l’onde, fin sur silence, permissions, français | `speech_to_text` ; décider sur l’appareil ou non (Q-09) |
| T7 | Analyse de la phrase [CONFIRMÉ] | Extraction déterministe montant / type / catégorie / description / date, catégories personnalisées incluses ; tests | Parseur à règles en Dart pur (handoff §15.5) |
| T8 | Notifications Android [CONFIRMÉ, facultatif] | Accès aux notifications, filtrage des applis, extraction du montant, file de suggestions, aucune donnée envoyée | `NotificationListenerService` ; liste d’applis en Q-24 |
| T9 | Code d’accès [CONFIRMÉ] | Stockage sûr, 4 ou 6 chiffres, essais, blocage | Stockage sécurisé du système + hash PBKDF2 |
| T10 | Biométrie [CONFIRMÉ] | Détection de la disponibilité, activation, déverrouillage | `local_auth` |
| T11 | Verrouillage automatique [CONFIRMÉ] | Écoute du cycle de vie de l’app, mesure du temps en arrière-plan, verrouillage au démarrage à froid | `AppLifecycleState` |
| T12 | Thèmes [CONFIRMÉ] | Sombre, clair, système, à chaud | `ThemeMode` |
| T13 | Localisation prête [CONFIRMÉ] | Aucun texte en dur, formats fr | `flutter_localizations`, `intl` |
| T14 | Accessibilité [CONFIRMÉ comme exigence de design] | Cibles ≥ 44, contraste ≥ 4,5:1, `Semantics`, zone d’annonce pour la transcription, états jamais signalés par la seule couleur | — |
| T15 | Wave et Orange Money [À DÉCIDER] | Aujourd’hui seulement des exemples dans le texte de la détection Android ; aucune intégration | — (Q-37) |

---

## 11. Informations manquantes et décisions requises

### 11.1 Critiques (à décider avant l’implémentation)
| ID | Sujet | Constat | Options identifiées (non tranchées) |
|---|---|---|---|
| Q-01 | **Suppression d’une transaction** | Aucune suppression manuelle n’est designée ; seule la purge automatique est interdite. | Supprimer depuis le détail avec confirmation ; suppression logique ; aucune suppression (seulement corriger) |
| Q-02 | **Solde du compte** | Le solde affiché est le net de toutes les transactions ; pas de solde de départ, pas de comptes (Espèces, Banque, Mobile money). | Champ « Solde actuel » facultatif dans la configuration ; transaction d’ajustement ; comptes multiples (hors V1 ?) |
| Q-03 | **Devise** | 4 devises proposées à la configuration, mais « FCFA » codé partout ; aucune règle de changement après saisie ; pas de conversion. | Une seule devise fixée au départ ; changement avec avertissement « pas de conversion » ; limiter la V1 à XOF |
| Q-04 | **Code oublié sans biométrie** | Aucune issue designée. | Réinitialisation de l’app avec effacement des données (après avertissement et export) ; question secrète (non souhaitable) |
| Q-05 | **Choix de la date** | Manuel : aujourd’hui ou hier seulement ; voix : jusqu’à avant-hier. Ni date antérieure ni date future. | Sélecteur de date (le handoff proposait un appui long) ; date future autorisée ou non |
| Q-08 | **Cycle de vie d’un budget** | Ni modification de la limite, ni suppression ou pause ; tap sur une carte sans effet. | Écran de détail ou d’édition du budget |
| Q-09 | **Reconnaissance vocale et hors ligne** | Les moteurs système peuvent envoyer l’audio à Apple ou Google, ce qui va à l’encontre du hors ligne et de la confidentialité. | Exiger le mode sur l’appareil et masquer « Dicter » sinon ; l’autoriser avec une mention explicite |
| Q-10 | **Sauvegarde et restauration** | Les données sont seulement locales : perte totale si le téléphone change ou si l’app est réinitialisée (Q-04). | Import CSV ; sauvegarde fichier ; attendre la synchronisation V2 |

### 11.2 Importantes (pendant la planification)
| ID | Sujet | Constat |
|---|---|---|
| Q-06 | Heure de la transaction | Fixée à la création, non modifiable ; doit-elle être affichée et modifiable ? |
| Q-07 | Doublons de transactions | Aucune détection (par exemple une suggestion Android acceptée deux fois). |
| Q-11 | Format CSV | Colonnes, séparateur, encodage, période exportée, inclusion des catégories archivées : seulement [PROPOSÉ]. |
| Q-12 | Navigation temporelle | Historique, statistiques et budgets n’affichent que la période en cours ; pas de mois précédents ni de pagination (la planche statique montrait des flèches et des filtres Catégorie/Période). |
| Q-13 | Périodes de budget | Réinitialisation au début de chaque semaine ou mois [INFÉRÉ] ; historique des périodes passées, report du non-dépensé : non décidés. |
| Q-14 | Début de semaine | Affiché « Lundi », non modifiable ; faut-il un réglage ? |
| Q-15 | Modifier les favorites | Possible uniquement à la configuration ; aucun accès ensuite. |
| Q-16 | Notifications d’alerte | Les alertes de budget sont seulement dans l’app ; faut-il des notifications locales ? |
| Q-17 | Thème par défaut | Le prototype démarre en Sombre ; le handoff indiquait Système. |
| Q-18 | Verrouillage automatique par défaut | 1 minute dans le prototype ; le handoff initial proposait 60 s. À confirmer. |
| Q-19 | Blocage après les essais | 30 s fixes dans le prototype contre une escalade 30 s, 1, 5, 15 min proposée. |
| Q-20 | Lancer automatiquement la biométrie à l’ouverture | Non designé, proposé. |
| Q-21 | Libellés biométriques | Touch ID, reconnaissance faciale Android, « biométrie » générique. |
| Q-22 | Écrans de permission micro et de refus | Non dessinés. |
| Q-23 | Règles d’analyse vocale | Listes de mots-clés et valeurs par défaut (Alimentation, Autres revenus) à valider ; extensibilité. |
| Q-24 | Détection Android | Applis ciblées (identifiants), formats des notifications, catégorie proposée, plusieurs suggestions, notification d’une suggestion. |
| Q-25 | Ambiguïtés vocales | Plusieurs montants ou transactions dans une phrase, faible confiance, devise étrangère prononcée. |
| Q-26 | Même nom en dépense et en revenu | Autorisé par la règle actuelle (unicité par type) ; à confirmer. |
| Q-27 | Budget d’une catégorie archivée | Conservé et toujours calculé ; doit-il être masqué ou mis en pause ? |
| Q-29 | Budget mensuel et hebdomadaire sur la même catégorie | Autorisé ; l’aperçu ne montre que le mensuel. Quelle priorité et quel affichage ? |
| Q-30 | Accès à la gestion des catégories | Via Paramètres uniquement (et création depuis le sélecteur) ; le brief mentionnait aussi « les flux de transaction concernés ». Suffisant ? |
| Q-35 | Mémoriser la période choisie | Semaine/Mois sur le tableau de bord, les statistiques et les budgets. |

### 11.3 Optionnelles (peuvent attendre)
| ID | Sujet |
|---|---|
| Q-28 | Langues supplémentaires (anglais, wolof…) et reconnaissance vocale associée. |
| Q-31 | Personas et cibles formelles. |
| Q-32 | Réordonner les catégories ; limiter le nombre de catégories personnalisées. |
| Q-33 | Retours haptiques (proposés : appui sur le pavé, micro). |
| Q-34 | Masquage dans le sélecteur d’apps quand un code est actif (proposé). |
| Q-36 | Prénom ou profil (supprimé à l’itération 03 : « Bonjour » sans nom). |
| Q-37 | Wave et Orange Money au-delà des notifications (API, partenariat) : V2 ou au-delà. |
| Q-38 | Tablettes, orientation paysage, grandes tailles de texte (> 1,3). |

---

## 12. Passation finale

### 12.1 Fonctionnalités
- [ ] Splash avec routage (première utilisation / verrouillage / accueil)
- [ ] Présentation en 3 écrans (progression, Passer)
- [ ] Configuration facultative : devise et apparence, favorites, premier budget, chaque étape passable
- [ ] Création manuelle d’une dépense ou d’un revenu (pavé, catégories, description, Auj./Hier, aperçu du budget, toast)
- [ ] Feuille « Nouvelle transaction » (Dicter / Saisir)
- [ ] Saisie vocale : prêt, écoute, transcription en direct, terminé, analyse, précision, erreur, vérification, confirmation
- [ ] Analyse vocale (montant, type, catégorie dont personnalisées, description, date)
- [ ] Détail et modification d’une transaction
- [ ] Historique : groupes par jour, recherche, filtres, totaux conditionnels, états vides
- [ ] Catégories prédéfinies (9 + 5) et personnalisées : créer, modifier, archiver, restaurer, anti-doublon
- [ ] Sélecteur de catégorie avec recherche et création rapide
- [ ] Budgets hebdomadaires et mensuels : liste, résumé, création, statuts, repère du jour
- [ ] Alertes de budget (formulaire, vérification vocale, toast, tableau de bord, cartes) ; réglage on/off
- [ ] Tableau de bord : solde, revenus et dépenses de la période, ligne budget, alertes, répartition, récentes, chargement, erreur, vide
- [ ] Statistiques : barres revenus/dépenses, répartition, comparaisons
- [ ] Export CSV
- [ ] Paramètres (devise, catégories, début de semaine, apparence, confidentialité, alertes, détection, données)
- [ ] Code facultatif 4 ou 6 chiffres : créer, confirmer, modifier, désactiver ; essais et blocage
- [ ] Biométrie : activation, déverrouillage, indisponibilité
- [ ] Verrouillage automatique (5 options), verrouiller maintenant, déverrouillage
- [ ] Détection des paiements Android : écran d’accord, suggestions, ignorer, accepter
- [ ] Thèmes sombre, clair et système

### 12.2 Écrans
E01 Splash · E02 Présentation (3) · E03 Configuration (3) · E04 Déverrouillage (biométrie / code) · E05 Tableau de bord · E06 Historique · E07 Détail · E08 Nouvelle transaction · E09 Formulaire (nouveau / modification / vocal) · E10 Saisie vocale (9 états) · E11 Sélecteur de catégorie · E12 Budgets · E13 Nouveau budget · E14 Statistiques · E15 Paramètres · E16 Catégories · E17 Éditeur de catégorie · E18 Confirmation d’archivage · E19 Confidentialité et sécurité · E20 Code (créer / modifier / désactiver) · E21 Biométrie · E22 Verrouillage automatique · E23 Désactiver le code · E24 Détection Android · C01 Barre d’onglets · C02 Toast.

### 12.3 Composants réutilisables
Voir le §8.6 (35 composants).

### 12.4 Règles métier confirmées
Voir le §7.8 (16 règles), plus les formats du §7.9.

### 12.5 Décisions produit non résolues
- **Critiques** : Q-01, Q-02, Q-03, Q-04, Q-05, Q-08, Q-09, Q-10.
- **Importantes** : Q-06, Q-07, Q-11 à Q-27, Q-29, Q-30, Q-35.
- **Optionnelles** : Q-28, Q-31 à Q-34, Q-36 à Q-38.

### 12.6 Exigences techniques
T1 à T15 (§10).

### 12.7 Ordre d’implémentation recommandé (selon les dépendances, **non approuvé**)
1. Fondations : thème (tokens clair et sombre, palette de catégories), polices, composants de base (§8.6) et un catalogue interne pour les vérifier.
2. Couche de données locale : catégories (référence + personnalisées), transactions, budgets, préférences, sécurité ; formatage des montants et des dates ; règles budget (statuts, périodes, reste, solde), avec tests unitaires.
3. Navigation et coquille (barre d’onglets, FAB, feuilles) ; démarrage : splash, présentation, configuration.
4. Saisie manuelle (E08, E09, E11), puis historique et détail (E06, E07) ; modification.
5. Catégories (E16, E17, E18), dont l’archivage et l’anti-doublon.
6. Budgets (E12, E13), puis l’aperçu dans le formulaire.
7. Tableau de bord (E05), dont les états de chargement, d’erreur et vide.
8. Statistiques (E14).
9. Paramètres (E15) et export CSV.
10. Confidentialité et sécurité (E19 à E23), puis déverrouillage (E04) et cycle de vie.
11. Saisie vocale : analyseur et ses tests (corpus du §4.5), puis contrôleur d’états, puis E10 (après la décision Q-09).
12. Détection Android (E24) (après la décision Q-24).
13. Passe d’accessibilité, de mode clair et d’états limites ; tests des parcours A à J.

---

## Annexe A — Écarts entre artefacts (à connaître avant de coder)

| # | Sujet | Planches V1 statiques (S3) | Prototype (S1, référence) | Handoff (S4) |
|---|---|---|---|---|
| A1 | Grand montant du tableau de bord | « Reste à dépenser 74 500 » | **« Solde du compte »** (net de tout), reste à dépenser dans une ligne secondaire | Décrit encore « Reste à dépenser » au §10, à mettre à jour |
| A2 | Première utilisation | — | 3 écrans + configuration facultative, **aucun prénom, aucun code** | À jour (itération 03) |
| A3 | Filtres de l’historique | Tout / Dépenses / Revenus / Catégorie ▾ / Période ▾ | Tout / Dépenses / Revenus | — |
| A4 | Navigation entre périodes (statistiques) | Flèches ‹ › | Absente | — |
| A5 | Onglet de l’historique | Libellé « Historique », titre « Transactions » | Idem (incohérence de libellé à trancher) | — |
| A6 | Catégories | 7 catégories, couleurs fixes | 14 prédéfinies + personnalisées, palette de 11 couleurs | `pandigo_theme.dart` : couleurs fixes, catégories incomplètes |
| A7 | Bouton « Dupliquer » | Retiré dès la V1 | Absent | — |
| A8 | Essais du code | — | 5, puis 30 s | Escalade 30 s, 1, 5, 15 min [PROPOSÉ] |
| A9 | Thème par défaut | Sombre | Sombre (sans choix) | « Système » mentionné |
| A10 | Totaux de l’historique | Les deux toujours | Selon le filtre | — |
| A11 | Données de démonstration | 137 900 de dépenses | 155 400 (ajout Sport et Voyage) [DÉMO] | — |

## Annexe B — Correspondance du canevas Design

| Planche | Contenu |
|---|---|
| Main | Logo, déclinaisons, tailles minimales |
| DesignSystem | Couleurs, typographie, espacements, rayons, composants (V1) |
| Splash, Dashboard, Transactions, TransactionDetail, AddTransaction, Budgets, Statistiques | Concept visuel V1 (obsolètes fonctionnellement, voir l’annexe A) |
| Prototype | Prototype interactif complet ; réglages Tweaks `platform` (Android / iOS), `theme`, `start` (44 écrans ou états de départ) |
| CatIcon | Icônes de catégorie |
| FlowGallery | Présentation + configuration + arrivée vide |
| LightGallery | Mode clair (accueil, historique, ajout, budgets, statistiques) |
| StatesGallery | Vide (accueil, historique), chargement, erreur |
| VoiceGallery | Nouvelle transaction, saisie manuelle, 8 états vocaux, clair |
| CategoryGallery | Liste (dépenses, revenus vide), création, doublon, modification, archivage, sélecteur, clair |
| SecurityGallery | Réglages (inactif, actif, sans biométrie, clair), création 4 et 6 chiffres, confirmation, erreur, biométrie, délai, modification, désactivation, déverrouillage (biométrie, code) |
