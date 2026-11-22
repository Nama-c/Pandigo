# Pandigo — Plan d'implémentation

| Élément | Valeur |
|---|---|
| Version | 1.0 |
| Date | 15 novembre 2026 |
| Statut | **Accepté** le 15 novembre 2026 (`DECISIONS_LOG.md`, D-07) — étapes 0 à 4 faites |
| Destinataire | Agent d'implémentation (Opus 5.5), sous validation du Product Owner |

Ce plan suit l'ordre de dépendances suggéré au §12.7 de la spécification, adapté aux décisions v1.1 et v1.2. Il ne fixe aucun calendrier.

L'ordre conseillé par le handoff (§14) est proche. Il place la sécurité plus tôt, juste après la première utilisation ; ici elle vient après les fonctions de saisie et de consultation, parce que le code est facultatif et que la récupération du PIN attend un essai sur appareil et un écran à dessiner.

## 1. Règles communes à toutes les étapes

1. **Une étape = une branche** `feature/<nom>` créée depuis `develop`, fusionnée dans `develop` sans avance rapide.
2. **Avant de créer une branche** : annoncer son objet et sa branche d'origine, vérifier la branche courante et l'état de l'arbre de travail.
3. **Condition de fusion** : formatage, `flutter analyze` et `flutter test` au vert, critères de sortie de l'étape remplis, relecture du Product Owner.
4. **Commits** au format Conventional Commits. Aucun push automatique.
5. **Aucune règle produit inventée.** Une étape qui rencontre une question ouverte s'arrête sur ce point et le signale ; le reste de l'étape continue.
6. **Écrans non dessinés** : la logique (domaine, données, tests) est livrée ; l'interface attend le design. Ces points sont marqués ⛔ ci-dessous.
7. **Textes** : libellés exacts de la spécification, dans les fichiers ARB.

## 2. Étape 0 — Amorçage

| Action | Détail | Accord requis |
|---|---|---|
| Fichiers de dépôt | `.gitignore` et `.gitattributes` (ADR-0018) | Fait (`feature/repository-setup`) |
| Ressources de design | N-14 tranchée (D-03) : sources du canevas dans `design/canvas/`, exports HTML et PDF retirés du suivi, historique conservé | Fait (`feature/repository-setup`) |
| Commit initial sur `main` | Documents, design, `CLAUDE.md` ; seule exception à « aucun commit direct sur `main` » | Fait |
| Branche `develop` | Créée depuis le commit initial | Fait |
| Mise à jour de `CLAUDE.md` | Branches `bugfix/*`, registre des décisions, renvoi vers `docs/` | Fait (`feature/repository-setup`) |

### Essais préalables sur appareils réels

Ils lèvent les incertitudes techniques avant d'engager les étapes concernées. Leur code est jetable et n'est pas fusionné.

| Essai | Question | Étape qui en dépend |
|---|---|---|
| E-1 Voix locale | Le français est-il reconnu hors ligne sur un iPhone sous iOS 15 et sur des téléphones Android 8, 11, 12 et 14 ? | 13 |
| E-2 Dérivation de clé | Durée d'Argon2id en Dart sur un téléphone Android d'entrée de gamme | 12 |
| E-3 Code de l'appareil | `local_auth` propose-t-il bien le code de l'appareil sur Android 8 à 10 ? | 11 |
| E-4 SQLite embarqué | `sqlite3` 3.x se compile-t-il pour iOS 15 et l'API 26 ? | 3 — **fait le 17/11/2026** : voir `TECH_STACK.md` §3 |

## 3. Étapes

### Étape 1 — `feature/project-scaffold`
- **Contenu** : création du projet Flutter, identifiant `com.pandigo.app` (D-06), versions minimales iOS 15 et API 26 (D-05), exclusion des sauvegardes du système (D-04), arborescence de `ARCHITECTURE.md` §3, règles d'analyse, localisation française, polices embarquées, script de vérification, test d'architecture sur les imports.
- **Sortie** : l'application vide se lance sur iOS et Android ; le script de vérification passe.
- **Dépend de** : outils de développement iOS et Android complets sur le poste (Xcode, CocoaPods, outils Android).
- **État** : fait le 16 novembre 2026. `tool/check.sh` passe ; builds de debug Android et iOS réussis ; application lancée sur Android 17 (Galaxy S25) et iOS 27 (iPhone 11). Icône et écran de lancement : ceux de Flutter par défaut, à remplacer à l'étape 2.

### Étape 2 — design system, en trois branches (D-08)
Valeurs et icônes tirées du canevas (ADR-0016). Chaque branche est validée sur appareil puis fusionnée dans `develop` avant la suivante.

**2a — `feature/design-tokens`**
- **Contenu** : correction de `design-tokens.json` d'après le prototype (écarts I-3, I-4 et I-11 de `OPEN_PRODUCT_DECISIONS.md` §5 ; 22 tailles de texte conservées, D-09) ; générateur de tokens et test de fraîcheur ; alignement du thème (palette de 11 couleurs, 14 catégories, transition identique sur les deux plateformes, règle de statut des budgets retirée du thème) ; graisse 500 de Space Grotesk.
- **Sortie** : tokens et thème générés ; tests des tokens et du thème dans les deux thèmes.
- **État** : fait le 16 novembre 2026 (fusion `bea9936`), validé sur Galaxy S25.

**2b — `feature/design-assets`**
- **Contenu** : extraction des icônes du canevas vers `assets/icons/` (23 icônes de catégorie depuis `CatIcon.dc.html`, icônes d'interface depuis `Prototype.dc.html`), affichage par `flutter_svg` ; icône de l'application et écran de lancement natif à partir du logo.
- **Sortie** : chaque icône rendue dans un test ; icône et écran de lancement vérifiés sur appareil.
- **État** : fait le 16 novembre 2026 : 23 icônes de catégorie et 33 icônes d'interface, `PdgIcon`, icône de l'application (adaptative et à thème sur Android), écran de lancement sombre (D-11) ; validé sur Galaxy S25 et iPhone 11.

**2c — `feature/design-components`**
- **Contenu** : composants Pdg* de l'inventaire §8.6, avec les noms et les états décrits par le handoff (§5) ; catalogue interne des composants en clair et en sombre. Les éléments vocaux (handoff §15.4) et la carte de suggestion Android sont reportés aux étapes 13 et 14 (D-10).
- **Sortie** : chaque composant a un test de widget dans les deux thèmes ; images de référence pour les composants complexes ; comparaison visuelle avec le prototype sur appareil.
- **État** : fait le 16 novembre 2026, en cinq groupes validés un à un sur Galaxy S25 (D-13), puis sur iPhone 11 : base (C1), structure (C2), saisie (C3), catégories et transactions (C4), budgets et graphiques (C5). Catalogue : `flutter run -t lib/dev/catalog_main.dart`. Images de référence des graphiques (macOS). Restent à vérifier sur l'écran réel : le fond des tuiles du sélecteur de catégorie (E11).

- **Dépend de** : rien d'extérieur.

### Étape 3 — base locale, en deux branches (D-14)

**3a — `feature/money-time`**
- **Contenu** : Dart pur, sans Flutter ni persistance. `core/money` : type `Money`, registre des devises XOF, XAF, EUR, USD (D-15), formatage des montants. `core/time` : jour civil, horloge injectable, périodes hebdomadaires (lundi-dimanche) et mensuelles. `core/error` : `Failure`, `Result`, journal de diagnostic tournant avec sa règle de contenu. Formatage des dates en français (`core/l10n`).
- **Sortie** : tests unitaires (mélange de devises refusé, formats U+202F et U+2212, périodes en fin de mois et d'année, passage de minuit, journal sans champ interdit) ; test d'architecture : les modules purs de `core/` n'importent ni Flutter ni plugin.
- **État** : fait le 17 novembre 2026, validé par le Product Owner. Propositions retenues : suffixes « € » et « $ » (XAF affiché « FCFA »), année ajoutée aux dates hors de l'année courante, semaine à cheval sur deux mois « 30 nov.–6 déc. », jours restants sans le jour même, espace insécable avant le suffixe.

**3b — `feature/local-database`**
- **Contenu** : essai E-4 sur Galaxy S25 et iPhone d'abord ; schéma version 1 de `DATA_MODEL.md` (avec `budget_revisions`, D-17, et corbeille des budgets, D-16), déclencheurs, DAO, prédicats, repositories, 14 catégories de référence ; fournisseurs Riverpod (dont le jour courant) ; démarrage avec purge de la corbeille.
- **Sortie** : tests unitaires des règles (§7.8 de la spécification) ; tests de données en mémoire ; instantané du schéma version 1.
- **Dépend de** : 3a et essai E-4 (`DATA_MODEL.md` et ADR-0004 à 0010 acceptés).
- **État** : fait le 17 novembre 2026, validé par le Product Owner. E-4 réussi (`TECH_STACK.md` §3) ; démarrage vérifié sur Galaxy S25 et iPhone 11 (base créée, journal écrit). Fournisseurs déclarés dans le domaine (ADR-0019, D-18). Propositions retenues : 9 chiffres comptés en unités principales (N-02), nom de catégorie nettoyé à l'enregistrement, événement `restored` du journal des budgets, restauration d'un budget refusée si sa place est prise, catégorie archivée non bloquée par les données (seuls les sélecteurs la masquent), thème non fixé tant que Q-17 est ouverte. Reporté à l'étape 4 : écran d'échec d'ouverture de la base (à dessiner).

### Étape 4 — coquille et première utilisation, en deux branches (D-20)

**4a — `feature/app-shell`**
- **Contenu** : routeur (`go_router`, ADR-0003), coquille à onglets (C01) avec FAB, hôte des feuilles du bas et du toast (C02), transitions identiques sur les deux plateformes ; thème lu dans les réglages et appliqué en direct, sombre par défaut (D-19) ; onglets réduits à leur grand titre jusqu'à leur étape (D-21).
- **Sortie** : navigation entre les quatre onglets ; feuille et toast de démonstration testés ; changement de thème en direct ; vérifié sur Galaxy S25 et iPhone 11.
- **État** : fait le 17 novembre 2026, validé sur Galaxy S25 et iPhone 11.

**4b — `feature/onboarding`**
- **Contenu** : splash (E01), présentation en 3 pages (E02), configuration en 3 étapes passables (E03 : devise et apparence, catégories favorites, premier budget) ; redirection de démarrage selon la première utilisation.
- **Sortie** : parcours A, jusqu'à l'accueil vide et au toast de bienvenue.
- **État** : fait le 17 novembre 2026, validé sur Galaxy S25 et iPhone 11. Propositions retenues : splash de 2,2 s (prototype, jeton `splash.autoAdvanceMs`) ; limite du premier budget saisie en unités principales de la devise choisie, suffixe de cette devise (N-02 reste ouverte). Non reproduit : squelette de 750 ms de l'accueil (étape 8). Un détail visuel reste à revoir avec le Product Owner.
- ⛔ Saisie du solde initial pendant la configuration : écran non dessiné.
- ⛔ Écran d'échec d'ouverture de la base au démarrage (reporté de l'étape 3b) : non dessiné.

### Étape 5 — `feature/transactions`
- **Contenu** : E08, E09, E11, E06, E07 ; création, modification, recherche, filtres, totaux selon le filtre.
- **Sortie** : parcours B et D.
- **État** : fait le 17 novembre 2026, validé sur Galaxy S25 et iPhone 11, en deux lots (saisie, puis consultation). Décisions D-22 à D-26 : feuille calendrier « Autre date », suppression depuis E07 avec confirmation, « Dicter » désactivée, virgule en EUR et en USD. Propositions retenues : toast « Dépense planifiée au … » pour une date future ; résumé de E06 sans le mois (Q-12) et totaux par devise (N-01) ; carte budget de E07 pour une dépense du mois courant ; export, micro et création de catégorie depuis E11 désactivés jusqu'à leur étape. Reportés : aperçu d'impact et statut de budget du toast (étape 7).
- **Corbeille des transactions** (`feature/trash`, après l'étape 5) : faite le 17 novembre 2026 d'après le design fourni par le Product Owner (D-27), validée sur Galaxy S25 et iPhone 11. Confirmation « Mettre à la corbeille », toast de 5 s avec « Annuler », écran Corbeille depuis l'historique (restaurer, tout restaurer, vider), conservation de 30 jours maintenue et affichée (D-28). L'accès par les Paramètres viendra avec l'écran Paramètres.
- ⛔ Liste des opérations planifiées et corbeille des budgets : non dessinées (D-24, N-05, N-07).

### Étape 6 — `feature/categories`
- **Contenu** : E16, E17, E18 ; archivage, restauration, anti-doublon, création depuis une saisie.
- **Sortie** : parcours E.
- **État** : fait le 17 novembre 2026, validé sur Galaxy S25 et iPhone 11. Accès par un écran Paramètres (E15) réduit aux lignes prêtes, depuis l'engrenage du tableau de bord (D-30). Proposition retenue : un même nom permis dans les deux types (Q-26, inféré). Non dessiné : modification des favorites après la configuration (Q-15).

### Étape 6 bis — `feature/import` (D-31)
- **Contenu** : import de transactions depuis un fichier (design `ImportGallery.dc.html`) ; schéma version 2 et première migration avec copie de sécurité (ADR-0020, ADR-0014).
- **Lot 1** : CSV et Excel .xlsx ; accès depuis les Paramètres et l'historique vide ; correspondance des colonnes ; vérification (à classer, doublons, erreurs) ; import annulable ; « Source » dans E07 ; modèle CSV.
- **Lot 2** : PDF texte avec `pdfrx` ; erreur des PDF scannés.
- **État** : fait le 17 novembre 2026, les deux lots validés sur Galaxy S25 et iPhone 11, migration 1 → 2 vérifiée sur les deux appareils. Correction validée : la catégorie déduite prend la meilleure correspondance, pas la première (« Courses du marché » ne part plus en Éducation). Propositions retenues : mots-clés des catégories, sens d'après le signe sans colonne de sens, messages pour .xls, fichier illisible et PDF sans opération, modèle CSV, analyse des relevés PDF (date en début de ligne, colonnes Débit / Crédit / Solde). `pdfrx` 2.4.8, dernière version compatible avec Dart 3.12.
- ⛔ Annulation d'un import après l'écran de fin : non dessinée (la base le permet, D-33).
- ⛔ Écran d'échec d'ouverture de la base (migration ratée) : toujours non dessiné ; la base d'origine est rétablie et l'échec journalisé.

### Étape 7 — `feature/budgets`
- **Contenu** : E12, E13 ; statuts, repère du jour, aperçu d'impact dans le formulaire, toast de statut.
- **Sortie** : parcours F.
- **État** : fait le 19 novembre 2026, validé sur Galaxy S25 et iPhone 11. Décisions D-35 à D-38 : budget mensuel sinon hebdomadaire pour l'aperçu, la carte de E07 et le toast (Q-29) ; rien hors de la période en cours ni pour une opération planifiée ; virgule et pas de raccourcis en EUR et en USD dans E13 ; « Dernier jour ». Propositions retenues : le résumé de E12 ne compte que la devise principale et signale les budgets d'une autre devise (N-01) ; les budgets suspendus n'apparaissent pas dans E12 (aucun écran ne permet encore d'en suspendre) ; message « Cette catégorie a déjà un budget sur cette période » si elle est prise entre-temps. Parcours F : `test/app/journey_f_test.dart`.
- ⛔ Modification, suspension, suppression : logique livrée, écrans non dessinés. Règles de rétroactivité : N-06.
- ⛔ Ligne budget et alertes du tableau de bord (E05), réglage « Alertes de budget » : étapes 8 et 10.

### Étape 8 — `feature/dashboard`
- **Contenu** : E05 complet, états vide, chargement, erreur.
- **Dépend de** : N-01 pour l'affichage en présence de plusieurs devises ; à défaut, seule la devise principale est affichée et le cas est signalé.
- **État** : fait le 19 novembre 2026, validé sur Galaxy S25 et iPhone 11. Sans décision sur N-01, la règle par défaut s'applique : solde, tuiles, ligne budget, alertes et répartition dans la devise principale, et la phrase « Les opérations en EUR ne sont pas comptées ici. » signale les autres devises ; les dernières transactions montrent toutes les devises. Propositions retenues : le squelette s'affiche pendant la lecture réelle des données, sans délai imposé de 750 ms ; la carte d'erreur apparaît si la lecture du solde, des totaux ou de la devise échoue, et « Réessayer » relance la lecture ; « Analyser » ouvre l'onglet Statistiques, encore réduit à son titre (étape 9). Une ligne budget, une alerte ou « Créer un budget » mènent à E12 ou E13 sur la période choisie. Parcours : `test/app/journey_dashboard_test.dart`.
- ⛔ Carte « Paiement détecté » : avec la détection Android (étape ultérieure).

### Hors étape — `feature/data-reset` (D-39)
- **Contenu** : « Effacer toutes les données » dans les Paramètres, confirmation en tapant « EFFACER », retour à la présentation ; `DataReset` (`lib/core/database/data_reset.dart`) vide la base dans une transaction, recrée les catégories prédéfinies et vide le journal de diagnostic.
- **État** : fait le 19 novembre 2026, validé sur Galaxy S25 et iPhone 11. Parcours : `test/app/journey_erase_test.dart`. Avec la même branche : marge de 16 points sur iOS (D-40), marge verticale des lignes de réglage, libellés des tuiles de E05 qui passent à la ligne.

### Étape 9 — `feature/statistics`
- **Contenu** : E14, cinq graphiques, comparaisons.
- **Sortie** : parcours G, sur données réelles et non sur l'historique fictif du prototype.
- **État** : fait le 22 novembre 2026, validé sur Galaxy S25 et iPhone 11. Les cinq graphiques sont les composants de l'étape 2 (barres appariées sur 6 mois et sur 7 jours, anneau, courbe cumulée, tuiles de comparaison), alimentés par `watchDailyTotals` (revenus et dépenses réalisés par jour et par devise) et les règles pures de `lib/features/statistics/domain/statistics.dart`. Opérations réalisées seulement, devise principale seulement, autres devises signalées comme sur E05 (N-01) ; période en cours seulement (Q-12) ; la période choisie est gardée pendant la session, pas d'un lancement à l'autre (Q-35). Propositions retenues : pas de badge ±N % sans dépense sur la période précédente (le prototype afficherait « +0 % ») ; échelle de la courbe à 10 % au-dessus de la plus haute des deux courbes (le plancher de 200 000 du prototype est de démo) ; le mois précédent est comparé au même jour, ou à son dernier jour s'il est plus court, et sa courbe s'arrête au dernier jour de l'axe ; la semaine en cours est comparée à toute la semaine précédente, comme le prototype ; pas de squelette, carte d'erreur avec « Réessayer ». Parcours : `test/app/journey_g_test.dart`.

### Étape 10 — `feature/settings-export`
- **Contenu** : E15, export CSV, export du rapport de diagnostic.
- **Sortie** : parcours H.
- **Dépend de** : Q-11 (format CSV).
- **État** : fait le 22 novembre 2026, validé sur Galaxy S25 et iPhone 11. Q-11 tranchée (D-41) : toutes les transactions actives, planifiées comprises, sans la corbeille, par date puis heure croissantes ; UTF-8 avec BOM, « ; », colonnes `date;heure;type;categorie;description;montant;devise`, montant signé à tiret ASCII, virgule décimale pour EUR et USD. Export depuis l'icône de E06 et « Exporter l’historique » de E15 ; rapport de diagnostic dans Données (D-42). E15 gagne la section Préférences (« Alertes de budget »). Nouvelle fonctionnalité `lib/features/data_portability/` (règles pures, encodage `csv`, partage `share_plus` derrière `fileSharerProvider`, version `package_info_plus` derrière `appInfoReaderProvider`), flux dans `lib/app/router/export_flows.dart`. Propositions retenues : export au premier appui sans confirmation ; toast « Rapport de diagnostic prêt ». Parcours : `test/app/journey_h_test.dart`.
- ⛔ Changement de devise, solde initial dans les paramètres : non dessinés (N-03, N-08).

### Étape 11 — `feature/security`
- **Contenu** : E19 à E23, E04, verrouillage automatique, biométrie, essais et blocage, récupération du PIN.
- **Sortie** : parcours I et J.
- **Dépend de** : essai E-3 ; Q-18, Q-19, N-04.
- **État** : fait le 22 novembre 2026, validé sur Galaxy S25 et iPhone 11. Décisions : blocage 30 s, 1, 5, 15 min (D-43), « Après 1 minute » par défaut (D-44), biométrie lancée à l'ouverture (D-45), code oublié par l'authentification de l'appareil, sinon effacement des données (D-46). Code haché (PBKDF2-HMAC-SHA256, 150 000 itérations, sel de 16 octets) avec sa longueur et le compteur d'essais dans le trousseau ou le Keystore ; délai et biométrie dans `settings`. Verrouillage en surcouche au-dessus du routeur (ADR-0003), au démarrage à froid, après le délai et par « Verrouiller maintenant » ; un écran du système ouvert par Pandigo (partage, code du téléphone) ne verrouille pas. Android : `FlutterFragmentActivity` et thèmes AppCompat exigés par `local_auth`. Propositions retenues : libellés « Face ID » ou « Touch ID » sur iOS, « Empreinte digitale » sur Android (Q-21) ; textes de la feuille « Aucun verrouillage sur ce téléphone » ; pas de masquage dans le sélecteur d'applications (Q-34, hors V1). Parcours : `test/app/journey_i_j_test.dart`.
- ⚠️ Essai E-3 (code de l'appareil sur Android 8 à 10) non fait : aucun appareil disponible.

### Étape 12 — `feature/backup-restore`
- **Contenu** : codec de sauvegarde, chiffrement, restauration par remplacement, sauvegarde de sécurité préalable.
- **Sortie** : tests du codec (aller-retour, altération, mauvaise phrase, version trop récente) ; test de restauration atomique.
- **Dépend de** : essai E-2 ; approbation d'ADR-0013 ; N-10.
- **État** : fait le 22 novembre 2026, validé sur Galaxy S25 et iPhone 11. Essai E-2 (D-51) : Argon2id 64 Mio, t=3, p=4 retenu (374 ms sur Galaxy S25, 532 ms sur iPhone 11 ; PBKDF2 600 000 : 4,3 s sur iPhone, non délégué) ; aucun téléphone d'entrée de gamme mesuré. Fichier `pandigo_sauvegarde_AAAA-MM-JJ.pandigo` : signature, en-tête JSON en clair authentifié, JSON compressé chiffré en AES-256-GCM. Export logique des tables (DATA_MODEL.md §8) ; validation complète par un remplacement à blanc annulé, puis remplacement dans une seule transaction ; purge de la corbeille après ; PIN et réglages liés à l'appareil gardés. Phrase de 12 caractères au moins (D-47), restauration depuis la présentation (D-48), sauvegarde de sécurité proposée (D-49), écrans faits avec les composants (D-50). Les écrans du système ouverts par Pandigo (partage, sélecteur, code du téléphone) ne verrouillent pas : `core/platform/system_screen_guard.dart`. Tests : `test/features/data_portability/backup_test.dart`, parcours `test/app/journey_backup_test.dart`.
- ⚠️ Durée d'Argon2id sur un téléphone d'entrée de gamme : à mesurer avec `lib/dev/kdf_bench_main.dart`.

### Étape 13 — `feature/voice-entry`
- **Contenu** : parseur et son corpus, machine d'états, adaptateur de reconnaissance locale, éléments vocaux du design system (handoff §15.4, D-10), E10, permissions.
- **Sortie** : parcours C.
- **Dépend de** : essai E-1 ; N-09 ; Q-22, Q-23, Q-25.
- **Ordre interne** : parseur et tests, puis machine d'états, puis interface.

### Étape 14 — `feature/payment-detection`
- **Contenu** : service Android, file de suggestions, E24, carte de suggestion (composant reporté de l'étape 2, D-10).
- **Dépend de** : Q-07, Q-24.

### Étape 15 — `release/1.0.0`
- **Contenu** : passe d'accessibilité, mode clair, états limites, parcours A à J sur appareils, numéro de version.
- **Sortie** : fusion dans `main` avec l'étiquette `v1.0.0`, puis dans `develop`.

## 4. Dépendances entre étapes

```
0 ─► 1 ─► 2 ─┐
        └► 3 ─┴► 4 ─► 5 ─► 6 ─► 7 ─► 8 ─► 9 ─► 10 ─► 11 ─► 12 ─► 15
                      │                                      ▲
                      └────────────► 13 ─► 14 ───────────────┘
```

Les étapes 13 et 14 ne dépendent que de l'étape 5 ; elles sont placées en fin de plan parce qu'elles portent le plus d'incertitude et attendent le plus de décisions.

## 5. Ce qui peut démarrer dès l'approbation

Les étapes 0 à 3 ne dépendent d'aucune décision produit ouverte ni d'aucun écran manquant. L'architecture et le modèle de données sont acceptés ; elles peuvent commencer dès la fin de l'amorçage du dépôt.

## 6. Définition de « terminé » pour une étape

- Critères de sortie atteints.
- Tests unitaires, de données et de widgets écrits pour le code livré.
- Aucun texte en dur ; les deux thèmes vérifiés.
- Aucune règle produit ouverte tranchée en silence : les points rencontrés sont consignés dans `OPEN_PRODUCT_DECISIONS.md`.
- Toute migration de schéma livrée avec son instantané, son test et, si une table sauvegardée est touchée, la mise à niveau de la charge utile de sauvegarde.
- `CLAUDE.md` mis à jour si une commande ou une convention change.
