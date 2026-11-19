# Pandigo — Registre des décisions du Product Owner

| Élément | Valeur |
|---|---|
| Objet | Consigner les décisions explicites du Product Owner prises après l'addendum v1.1 du cahier des charges |
| Mise à jour | 17 novembre 2026 |
| Règle | Ce registre ne contient que des décisions énoncées explicitement par le Product Owner. Il ne reconstitue aucun document absent et n'invente aucune règle |

Ordre de priorité : ce registre et l'addendum v1.1 priment sur la spécification v1.0 ; les ADR acceptés (`docs/ADR/`) en sont la traduction technique.

## 1. Décisions consignées

| ID | Date | Sujet | Décision | Effet |
|---|---|---|---|---|
| D-01 | 15/11/2026 | Architecture | Les 18 ADR (0001 à 0018) sont acceptés et font référence. | `docs/ADR/README.md` |
| D-02 | 15/11/2026 | Suppression des transactions | Suppression logique, restauration possible pendant 30 jours, puis purge définitive. Aucune transaction active n'est jamais supprimée automatiquement. | Addendum v1.1 (Q-01, §2.1, §3) aligné ; ADR-0006 |
| D-03 | 15/11/2026 | Exports du canevas dans Git | L'historique existant est conservé, sans réécriture. `design/Pandigo.html` et `design/Pandigo.pdf` sont retirés du suivi pour les commits suivants et restent sur le poste. Les sources du canevas sont versionnées dans `design/canvas/`. | ADR-0018, option V ; N-14 tranchée |
| D-04 | 15/11/2026 | Sauvegardes du système | Les données de Pandigo sont exclues des sauvegardes automatiques du système. Android : `allowBackup` et règles d'extraction des données configurés en conséquence. iOS : données sensibles exclues des sauvegardes iCloud. La sauvegarde chiffrée de Pandigo reste la méthode de sauvegarde de référence. | N-11 tranchée ; appliqué dans `feature/project-scaffold` |
| D-05 | 15/11/2026 | Versions minimales | iOS 15 ; Android 8.0 (API 26). | N-12 tranchée ; ADR-0017 |
| D-06 | 15/11/2026 | Identifiant de l'application | `com.pandigo.app` : `applicationId` et `namespace` Android, Bundle Identifier iOS. | Appliqué dans `feature/project-scaffold` |
| D-07 | 15/11/2026 | Statut des documents d'architecture | `ARCHITECTURE.md`, `DATA_MODEL.md`, `TECH_STACK.md` et `IMPLEMENTATION_PLAN.md` sont acceptés : ils détaillent les ADR acceptés. Les points marqués **[O]** restent ouverts. | Statuts harmonisés |
| D-08 | 16/11/2026 | Découpage de l'étape 2 | L'étape « design system » est réalisée en trois branches successives : `feature/design-tokens` (tokens, générateur, thème), `feature/design-assets` (icônes, icône de l'application, écran de lancement natif) et `feature/design-components` (composants `Pdg*`). Chacune est validée sur appareil puis fusionnée dans `develop`. | `IMPLEMENTATION_PLAN.md`, étape 2 |
| D-09 | 16/11/2026 | Tailles de texte | Les 22 tailles de texte du prototype sont conservées, sans regroupement. | I-5 tranchée ; `design-tokens.json` (`typography.scale`) |
| D-10 | 16/11/2026 | Périmètre des composants de l'étape 2 | Les éléments de la saisie vocale et la carte de suggestion Android sont réalisés avec leur fonctionnalité (étapes 13 et 14), pas à l'étape 2. | `IMPLEMENTATION_PLAN.md`, étapes 2, 13 et 14 |
| D-11 | 16/11/2026 | Écran de lancement natif | Fond toujours sombre (`#0A0A0F`, fond du thème sombre par défaut) avec le logo centré, quel que soit le thème du téléphone. Le splash animé E01 suit. | `feature/design-assets` |
| D-12 | 16/11/2026 | Catalogue des composants | Point d'entrée séparé, `lib/dev/catalog_main.dart` (`flutter run -t lib/dev/catalog_main.dart`), jamais inclus dans l'application réelle ; aucun menu caché. | `feature/design-components` |
| D-13 | 16/11/2026 | Validation du lot 2c | Validation sur Galaxy S25 après chacun des cinq groupes de composants (C1 à C5), avant de passer au suivant ; vérification sur iPhone avant la fusion. | `feature/design-components` |
| D-14 | 16/11/2026 | Découpage de l'étape 3 | L'étape « base locale » est réalisée en deux branches successives : `feature/money-time` (Dart pur : `core/money`, `core/time`, `core/error` avec `Failure`, `Result` et journal de diagnostic), puis `feature/local-database` (essai E-4 sur Galaxy S25 et iPhone d'abord, schéma Drift version 1, déclencheurs, prédicats, 14 catégories prédéfinies, repositories, fournisseurs Riverpod, démarrage avec purge). | `IMPLEMENTATION_PLAN.md`, étape 3 |
| D-15 | 16/11/2026 | Devises de la V1 | XOF et XAF (0 décimale), EUR et USD (2 décimales). | N-03 tranchée pour la liste ; le devenir des budgets après un changement de devise reste ouvert |
| D-16 | 16/11/2026 | Suppression d'un budget | Un budget supprimé va dans une corbeille pendant 30 jours, puis il est purgé, comme les transactions (D-02). | N-07 tranchée pour les budgets ; l'écran de corbeille reste ouvert |
| D-17 | 16/11/2026 | Journal des révisions de budget | La table `budget_revisions` est conservée dans le schéma version 1. | N-06 : la recommandation devient une décision ; les règles de rétroactivité et de reprise restent ouvertes |
| D-18 | 17/11/2026 | Fournisseurs Riverpod | Les fournisseurs des repositories sont déclarés dans le domaine de chaque fonctionnalité et branchés sur leurs implémentations au démarrage de l'application. | ADR-0019 |
| D-19 | 17/11/2026 | Thème par défaut | Avant tout choix de l'utilisateur (premier lancement, configuration passée), le thème est **sombre**, comme le prototype et l'écran de lancement natif (D-11). | Q-17 et I-18 tranchées |
| D-20 | 17/11/2026 | Découpage de l'étape 4 | Deux branches successives, validées sur appareil : `feature/app-shell` (routeur, coquille à onglets, FAB, hôte des feuilles et du toast, thème lu dans les réglages), puis `feature/onboarding` (E01, E02, E03 : parcours A). | `IMPLEMENTATION_PLAN.md`, étape 4 |
| D-21 | 17/11/2026 | Onglets avant leurs étapes | Jusqu'à leur étape (5, 7, 8, 9), les onglets Accueil, Historique, Budgets et Statistiques n'affichent que leur grand titre ; le FAB est visible et n'ouvre rien avant l'étape 5. | `feature/app-shell` |
| D-22 | 17/11/2026 | Date d'une transaction (E09) | Aux puces « Auj. » et « Hier » s'ajoute une puce « Autre date » qui ouvre une feuille calendrier dans le style Pandigo (mois, flèches, jours) ; toute date passée ou future peut être choisie (v1.1). Design proposé, à valider sur appareil. | N-05 et N-13 en partie ; `feature/transactions` |
| D-23 | 17/11/2026 | Suppression d'une transaction (E07) | Bouton « Supprimer » sous « Modifier » dans E07, feuille de confirmation indiquant que la transaction reste restaurable pendant 30 jours, puis retour à l'historique et toast « Transaction supprimée ». Design proposé. | Q-01 (v1.1), N-13 en partie |
| D-24 | 17/11/2026 | Corbeille et opérations planifiées | Écrans reportés après l'étape 5 ; les transactions datées dans le futur restent hors de l'historique, du solde, des budgets et des statistiques jusqu'à leur jour (ADR-0008). | N-05 et N-07 restent ouvertes pour leurs écrans |
| D-25 | 17/11/2026 | Tuile « Dicter » avant la saisie vocale | La feuille E08 garde ses deux tuiles ; « Dicter » est désactivée (opacité des éléments désactivés, annoncée comme indisponible) jusqu'à l'étape de la saisie vocale. | `feature/transactions` |
| D-26 | 17/11/2026 | Centimes en EUR et en USD | En EUR et en USD, la touche « 000 » du pavé devient « , » (2 chiffres après la virgule au plus) ; en XOF et en XAF, le pavé reste celui du design. | N-02 tranchée |
| D-27 | 17/11/2026 | Design de la suppression et de la corbeille | Le Product Owner fournit le design (`design/canvas/TrashGallery.dc.html`, prototype mis à jour) : suppression depuis E07 (« Mettre à la corbeille »), toast de 5 s avec « Annuler », écran Corbeille (restaurer une transaction ou toutes, « Vider » avec confirmation), accès depuis l'historique et les paramètres. Il remplace la proposition D-23 et l'écran reporté de D-24 pour les transactions. Le prototype du dépôt est remplacé par cette version. | N-07 et N-13 en partie ; `feature/trash` |
| D-28 | 17/11/2026 | Durée de conservation dans la corbeille | La règle validée reste : restaurable 30 jours, puis purge automatique (ADR-0006, D-02). Les textes du design qui disent « tant que vous ne videz pas la corbeille » et « à tout moment » sont adaptés aux 30 jours, et chaque ligne indique le délai restant. « Vider » efface plus tôt, définitivement, après confirmation. | Écart entre le design et ADR-0006 tranché en faveur de l'ADR |
| D-29 | 17/11/2026 | Barre d'onglets sur iPhone | Sur iOS seulement, la barre d'onglets est plus basse et plus grande : 10 dp au-dessus de la zone sûre (au lieu de 26), hauteur 72 (au lieu de 66), marges latérales de 12 (au lieu de 16). Android garde la géométrie du prototype. Exception voulue par le Product Owner à la règle de l'identité unique (seules différences jusqu'ici : libellés biométriques, détection Android, dialogues système). | `feature/ios-tab-bar` ; `PdgTabBar` |
| D-30 | 17/11/2026 | Accès à la gestion des catégories avant l'étape 10 | L'engrenage du tableau de bord ouvre dès l'étape 6 un écran Paramètres (E15) réduit aux lignes prêtes : Devise (lecture seule), Catégories (E16), Début de semaine (lecture seule), Apparence, Corbeille (D-27) et Stockage. Confidentialité, préférences et export s'ajoutent à leurs étapes. | `feature/categories` |
| D-31 | 17/11/2026 | Import de fichiers : périmètre et lots | Le Product Owner fournit le design de l'import (`design/canvas/ImportGallery.dc.html`, prototype remplacé). Livré avant l'étape 7 en deux lots validés sur appareil : CSV et Excel .xlsx, puis PDF texte. Un .xls est refusé avec un message invitant à l'enregistrer en .xlsx ou en CSV. | ADR-0020 ; `feature/import` |
| D-32 | 17/11/2026 | Lecture des PDF | `pdfrx` (PDFium, licence libre) plutôt que Syncfusion (licence commerciale). | ADR-0020 |
| D-33 | 17/11/2026 | Origine des transactions importées | Schéma version 2 : source « import », nom du fichier et lot d'import enregistrés ; ligne « Source » dans E07 ; « Annuler cet import » met le lot à la corbeille, même plus tard. | ADR-0020, ADR-0014 |
| D-34 | 17/11/2026 | Doublon probable à l'import | Même jour, même montant, même sens et même devise qu'une transaction active : ligne décochée, importable si on la coche. | Q-07 tranchée pour l'import ; reste ouverte pour la détection Android |
| D-35 | 19/11/2026 | Budget mensuel et hebdomadaire sur une même catégorie | L'aperçu de E09, la carte budget de E07 et le statut du toast suivent le budget mensuel de la catégorie ; sans budget mensuel, ils suivent l'hebdomadaire. | Q-29 tranchée ; `feature/budgets` |
| D-36 | 19/11/2026 | Aperçu et toast hors de la période en cours | L'aperçu de E09, la carte de E07 et le statut du toast n'apparaissent que si la dépense compte dans la période en cours de son budget : rien pour une date d'une période passée ni pour une opération planifiée (ADR-0008). | `feature/budgets` |
| D-37 | 19/11/2026 | Limite d'un budget en EUR ou en USD (E13) | La limite accepte une virgule et 2 décimales (comme D-26) ; les raccourcis 10 000 / 25 000 / 50 000 / 75 000 sont masqués. En XOF et en XAF, E13 reste celui du design. | N-02 étendue à E13 |
| D-38 | 19/11/2026 | Dernier jour d'une période (E12) | Le résumé affiche « Dernier jour » au lieu de « 0 jour restant ». | `feature/budgets` |
| D-39 | 19/11/2026 | Effacer toutes les données | Demande du Product Owner, non dessinée : dernière ligne des Paramètres (section Données, carte à part, libellé corail) « Effacer toutes les données ». Une feuille d'alerte liste ce qui sera effacé et dit que c'est définitif ; « Tout effacer » ne s'active qu'après avoir tapé « EFFACER ». Tout est effacé (transactions et corbeille, imports, budgets et leur journal, catégories personnalisées, soldes initiaux, réglages, journal de diagnostic) ; les catégories prédéfinies sont recréées et l'application repart sur la présentation (E02). Toute donnée ajoutée plus tard (code, verrouillage, sauvegardes, suggestions Android) doit être couverte. | Q-04 et N-04 en partie (issue de secours possible) ; `feature/data-reset` |
| D-40 | 19/11/2026 | Marges latérales sur iPhone | Sur iOS seulement, les écrans ont 16 points de marge latérale au lieu de 20 : avec la barre d'onglets à 12 (D-29), les cartes paraissaient resserrées. Android garde les 20 dp du prototype. Les feuilles du bas et les marges intérieures des cartes ne changent pas. Nouvelle exception voulue à l'identité unique. | `context.pdgGutter` ; `feature/data-reset` |

Hypothèses annoncées le 16/11/2026 et non contestées, appliquées comme propositions (pas comme décisions) : un solde initial par devise, sans date d'effet (recommandation de N-08) ; montants en EUR et en USD affichés avec 2 décimales (saisie des centimes : D-26).

## 2. Décisions issues du document « Décisions produit » v1.2, dont le texte manque

Les ADR citent comme validées **[V]** des décisions d'un document « Décisions produit et questions tranchées » v1.2 du 15 novembre 2026. **Ce document n'est pas dans le dépôt.** Les ADR qui les citent sont acceptés (D-01) ; leur contenu technique fait donc référence. Le texte source de la décision produit reste à déposer.

| Décision citée | ADR | Ce que dit l'addendum v1.1 | Ambiguïté à lever |
|---|---|---|---|
| Suppression logique, 30 jours, purge | 0006 | « Ne jamais purger automatiquement » ; choix logique ou physique laissé à la conception | **Levée** par D-02 |
| Chaque transaction garde sa devise ; aucune conversion ; jamais d'addition entre devises ; aucun taux inventé | 0007 | « Règle recommandée à confirmer » (§2.3) | Confirmer que la recommandation v1.1 est devenue une décision |
| Transaction future = opération planifiée, consultable à part, hors budgets et statistiques, non récurrente | 0008 | « Règle à définir » (§2.5) | Confirmer |
| Solde initial positif, nul ou négatif ; modification traçable | 0009 | Modifier ou remplacer l'ouverture « reste à spécifier » (§2.2) | Confirmer |
| Aucun prestataire vocal cloud en V1, point d'extension pour plus tard | 0011 | Une option cloud peut être proposée après consentement (Q-09) | Compatibles si la V1 ne livre simplement pas l'option cloud ; confirmer |
| Restauration par remplacement après confirmation, sauvegarde de sécurité proposée, aucune fusion, phrase secrète indépendante du PIN | 0013 | « Remplacement ou fusion à spécifier » (§2.8) | Confirmer |
| Aucun service distant de rapport de plantage ; journaux locaux ; export volontaire | 0015 | Non traité | Confirmer |
| Branches `bugfix/*` dans Git Flow | 0018 | Non traité ; absent de la version initiale de `CLAUDE.md` | Couvert par l'ADR accepté ; confirmer |
| La sauvegarde contient la corbeille (option 1) | 0006 | Non traité | L'ADR retient l'option 1 mais la cite parmi les points restant ouverts (N-07) |

**Collision de numérotation** : le §3 du document v1.2 réutilise Q-06 à Q-09 pour d'autres sujets que la spécification. Les documents du dépôt désignent ces décisions par leur sujet, jamais par ces numéros.

Les questions encore ouvertes sont suivies dans `OPEN_PRODUCT_DECISIONS.md`.
