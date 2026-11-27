# Pandigo — Décisions produit encore ouvertes

| Élément | Valeur |
|---|---|
| Version | 1.0 |
| Date | 15 novembre 2026 |
| Objet | Recenser ce que le Product Owner doit encore trancher, et ce qui bloque quoi |

Ce document ne propose une option que lorsqu'elle est marquée « Recommandation ». **Aucune de ces recommandations n'est une décision.**

## 1. Rappel des décisions déjà validées

Sources : addendum v1.1 du cahier des charges et document « Décisions produit et questions tranchées » v1.2 du 15 novembre 2026.

| Sujet | Décision validée |
|---|---|
| Suppression d'une transaction | Manuelle, confirmée, logique, restaurable 30 jours, puis purge |
| Solde initial | Facultatif, positif, nul ou négatif, opération distincte, modification traçable |
| Devises | Chaque transaction garde sa devise ; aucune conversion ; jamais d'addition entre devises |
| PIN oublié | Authentification par l'appareil, puis nouveau PIN ; le PIN n'est pas un chiffrement |
| Dates | Passées ou futures ; les futures sont des opérations planifiées, hors budgets et statistiques |
| Budgets | Créer, modifier, suspendre, supprimer |
| Voix | Locale en priorité ; aucun prestataire cloud en V1 ; point d'extension ; confirmation obligatoire |
| Sauvegarde | Fichier chiffré par phrase secrète, indépendant du PIN, restaurable ailleurs, restauration par remplacement, pas de fusion |
| Diagnostics | Journaux locaux, export volontaire, aucun service distant |
| Git | Git Flow, branches `bugfix/*` acceptées |

### Deux remarques sur les documents

0. **Le lien de « handoff » est le canevas Design** (§4.0). Le document `HANDOFF.md`, lui, a été déposé dans `docs/` le 15 novembre 2026 et analysé (§4.3). Il est antérieur à la spécification et en partie périmé : il se lit comme un recueil de propositions.
1. **Le texte des décisions v1.2 n'est pas dans le dépôt.** Les décisions qui en dépendent et leurs ambiguïtés sont recensées dans `DECISIONS_LOG.md` §2. Il devrait être déposé dans `docs/` pour faire référence au même titre que le cahier des charges.
2. **Collision de numérotation.** Le §3 du document v1.2 réutilise Q-06 à Q-09 pour d'autres sujets que la spécification (dans celle-ci : Q-06 heure de la transaction, Q-07 doublons, Q-08 budgets, Q-09 voix). Pour éviter toute confusion, les documents d'architecture désignent les décisions complémentaires par leur sujet : versions minimales, rapports de plantage, ressources de design, Git.

## 2. Questions nouvelles issues de l'analyse d'architecture

Priorité : **A** bloque le modèle de données ou une étape proche · **B** bloque un écran ou une étape plus lointaine · **C** peut attendre.

| ID | Priorité | Question | Pourquoi elle se pose | Recommandation éventuelle |
|---|---|---|---|---|
| N-01 | B | Que montrent le tableau de bord, les budgets et les statistiques quand des transactions existent dans plusieurs devises ? | Les montants ne s'additionnent pas entre devises (validé) | Aucune. À défaut, seule la devise principale est affichée et la présence d'autres devises est signalée |
| N-02 | A | ~~Comment saisit-on des centimes en EUR ou en USD ?~~ (tranchée : la touche « 000 » devient « , », D-26) | Le pavé du design n'a pas de séparateur décimal et la règle « entier sans décimales » ne vaut que pour le franc CFA | Aucune. Le stockage proposé accepte déjà les décimales |
| N-03 | B | ~~Liste définitive des devises~~ (tranchée : XOF, XAF, EUR, USD, D-15) ; que deviennent les budgets et le solde initial exprimés dans l'ancienne devise après un changement ? | Un budget en XOF ne peut pas compter des dépenses en EUR | Aucune |
| N-04 | B | ~~Que faire si l'utilisateur a oublié son PIN et que son téléphone n'a ni biométrie ni code d'appareil ?~~ (tranchée : D-46) | Sans issue, l'application reste inaccessible | Aucune. La seule issue technique connue est la réinitialisation des données, après avertissement |
| N-05 | B | ~~Opérations planifiées : où les consulter ? Faut-il une confirmation à l'échéance ?~~ (tranchée : D-65) L'aperçu budget d'une dépense future s'affiche-t-il ? (non, D-36) | Aucun écran n'existe ; la règle validée dit seulement qu'elles sont consultables à part | Recommandation technique : bascule automatique le jour venu, sans confirmation |
| N-06 | B | ~~Budgets : une modification de limite s'applique-t-elle à la période en cours ? Garde-t-on l'historique des périodes ? Que se passe-t-il à la reprise après suspension ?~~ (tranchée : D-63) | Explicitement laissé ouvert par la décision sur les budgets | Journal des révisions conservé (D-17) ; rétroactivité, historique affiché et reprise restent ouverts |
| N-07 | B | Corbeille : quel écran ? (tranchée pour les transactions : design fourni, D-27 ; la corbeille des budgets : D-64) ~~Un budget supprimé est-il lui aussi restaurable pendant 30 jours ?~~ (oui, D-16) La sauvegarde contient-elle la corbeille ? | La politique des 30 jours n'est validée que pour les transactions | Recommandation : la sauvegarde contient la corbeille |
| N-08 | A | Solde initial : un seul, ou un par devise ? Apparaît-il dans l'historique ? Que signifie-t-il si l'utilisateur saisit ensuite des transactions antérieures ? | Conséquence directe de « devise d'origine » et de « dates passées » | Recommandation : un solde de départ par devise, sans date d'effet |
| N-09 | A | ~~Dictée sur Android 8 à 11 : la reconnaissance strictement locale n'y est pas garantie. Masquer « Dicter », ou accepter le moteur du système avec une information à l'utilisateur ?~~ (tranchée : D-52) | Constat vérifié dans le plugin ; la décision validée interdit tout cloud non consenti | Recommandation : masquer « Dicter » quand la reconnaissance locale du français n'est pas confirmée |
| N-10 | B | ~~Phrase secrète : longueur ou règles minimales ? La restauration est-elle proposée dès la première utilisation, sur un nouvel appareil ?~~ (tranchée : D-47, D-48) | Une phrase faible affaiblit le chiffrement ; « restaurable sur un nouvel appareil » suppose un point d'entrée | Recommandation : proposer la restauration dès l'écran de bienvenue |
| N-11 | ✅ Tranchée | Faut-il exclure les données de Pandigo des sauvegardes du système (iCloud, sauvegarde automatique d'Android) ? | Par défaut, ces mécanismes copient la base hors du téléphone, ce qui contredit « données uniquement sur l'appareil » | **Tranchée le 15/11/2026 (D-04)** : exclues ; la sauvegarde chiffrée de Pandigo est la méthode de référence |
| N-12 | ✅ Tranchée | Versions minimales à figer : iOS 15 et Android 8.0 ? | Hypothèses de travail compatibles avec tous les composants vérifiés | **Tranchée le 15/11/2026 (D-05)** : iOS 15 et API 26 |
| N-13 | A | Écrans à dessiner pour les décisions v1.1 et v1.2 (voir §4.2). Les icônes ne sont plus un manque : leur source est dans le canevas (§4.1) | Bloque l'interface de neuf fonctions validées, pas leur logique | — |
| N-14 | ✅ Tranchée | Que versionner : les sources du canevas Design (17 fichiers, 0,4 Mo), `Pandigo.html` (14 Mo), `Pandigo.pdf` (11 Mo) ? | À décider avant le premier commit, car l'historique ne se réécrit pas sans autorisation | **Tranchée le 15/11/2026 (D-03)** : sources du canevas dans `design/canvas/` ; exports retirés du suivi, historique conservé |
| N-15 | C | Dictée en v1.x : comment améliorer nettement la reconnaissance et la compréhension (phrases ambiguës, devise prononcée, plusieurs transactions, faible confiance, éventuel moteur en ligne avec consentement, ADR-0011) ? | La V1.0 est acceptée avec un parseur à règles (D-57) ; le Product Owner prévoit une amélioration importante après la V1.0 | À cadrer avant la version 1.x concernée ; un fournisseur en ligne demanderait un nouvel ADR |
| N-16 | C | « Poches » (version future) : suivre où se trouve l'argent (portefeuille Wave, coffre, Orange Money, espèces, banque) et les transferts entre poches, distincts des dépenses ? Effet sur le solde, l'historique, la détection et la sauvegarde ? | Demandé par le Product Owner le 27/11/2026 ; en V1, la détection ignore simplement les mouvements internes (D-60) | À concevoir après la V1.0 ; demandera un changement de schéma et sans doute un ADR |

## 3. Questions de la spécification toujours ouvertes

Aucune ne remet en cause l'architecture. La colonne « Effet » indique ce qu'il faudra ajuster.

| ID | Question | Effet technique | Priorité |
|---|---|---|---|
| Q-06 | L'heure d'une transaction est-elle modifiable ? | Un champ de formulaire | C |
| Q-07 | Détection des doublons, notamment pour les notifications Android (tranchée pour l'import : D-34 ; pour la détection : D-59) | Une règle dans le repository, éventuellement un index | B |
| Q-11 | ~~Format exact du CSV (colonnes, séparateur, encodage, période)~~ (tranchée : D-41) | Paramètres de l'export | B |
| Q-12 | Navigation vers les périodes antérieures | Paramètre de période dans les requêtes, déjà prévu | B |
| Q-13 | Historique des périodes de budget, report du non-dépensé | Voir N-06 | B |
| Q-14 | Début de semaine réglable ? | Une clé de réglage | C |
| Q-15 | Favorites modifiables après la configuration ? | Un écran | C |
| Q-16 | ~~Notifications locales de dépassement de budget ?~~ (tranchée : D-67) | Une dépendance et une permission supplémentaires | C |
| Q-17 | ~~Thème par défaut~~ **Tranchée** : sombre (D-19) | Une valeur par défaut | — |
| Q-18 | ~~Délai de verrouillage par défaut~~ (tranchée : D-44) | Une valeur par défaut | B |
| Q-19 | ~~Temporisation après des PIN incorrects~~ (tranchée : D-43) | Paramètres de la politique d'essais | B |
| Q-20 | ~~Biométrie lancée automatiquement à l'ouverture ?~~ (tranchée : D-45) | Un comportement d'écran | C |
| Q-21 | Libellés biométriques par plateforme | Textes | C |
| Q-22 | ~~Écrans de permission micro refusée~~ (tranchée : D-53) | Écrans à dessiner | B |
| Q-23 | ~~Mots-clés du parseur et catégories par défaut~~ (tranchée : D-54) | Données du parseur | B |
| Q-24 | ~~Applications et formats de notification pris en charge~~ (tranchée : D-58) | Module Android | B |
| Q-25 | Phrases ambiguës, plusieurs transactions dans une phrase (plusieurs montants : D-55 ; faible confiance et devise prononcée : ouverts) | Règles du parseur | B |
| Q-26 | Même nom de catégorie en dépense et en revenu | Aucune : l'unicité par type l'autorise déjà | C |
| Q-27 | Budget d'une catégorie archivée | Une règle de requête | B |
| Q-29 | ~~Budget hebdomadaire et mensuel sur la même catégorie : lequel afficher ?~~ (tranchée : le mensuel, sinon l’hebdomadaire, D-35) | Règle d'affichage | B |
| Q-30 | Accès à la gestion des catégories | Navigation | C |
| Q-35 | Mémoriser la période choisie | Une clé de réglage | C |
| Q-28, Q-31 à Q-34, Q-36 à Q-38 | Langues, personas, réordonnancement, haptique, masquage dans le sélecteur d'applications, profil, intégrations, tablettes | Aucun en V1 | C |

## 4. Ressources de design : état constaté le 15 novembre 2026

Contenu réel de `design/` : `PANDIGO_SPECIFICATION.md`, `design-tokens.json`, `pandigo_tokens.dart`, `pandigo_theme.dart`, `Pandigo.html`, `Pandigo.pdf`, `assets/brand/pandigo_mark.svg`, `assets/brand/pandigo_glyph.svg`.

### 4.0 Canevas Claude Design (lien transmis le 15 novembre 2026)

Lien : `https://claude.ai/code/artifact/74a1c999-fd1a-42a4-a83e-957e0bcbbc7a`. Il a été lu en entier et comparé aux fichiers locaux.

| Constat | Détail |
|---|---|
| Nature | C'est le **canevas Design lui-même**, pas un document de handoff : 17 planches en fichiers source (`project/*.dc.html`) et un index (`project/canvas.json`). Aucun fichier téléversé |
| Même contenu que `Pandigo.html` | Les 17 planches sont identiques à celles de l'export local : scripts identiques au caractère près, balisage identique hors encodage technique de l'export. **Aucun écran, composant ni règle supplémentaire** |
| Ce que le canevas apporte | Des sources lisibles et légères (0,4 Mo contre 14 Mo), donc vérifiables et versionnables ; les icônes en tracés SVG ; les 44 états de départ du prototype |
| `HANDOFF.md` | Absent du canevas : « Livrable 3 — Handoff » y désigne les galeries (parcours d'accueil, mode clair, états). Le document a été fourni séparément, voir §4.3 |
| Captures d'écran | Aucune, ni dans le canevas ni en local |

### 4.0 bis Vérification de la spécification contre le prototype

| Point vérifié | Résultat |
|---|---|
| 24 écrans (E01 à E24) | **Confirmés** : 19 écrans et 5 surcouches (nouvelle transaction, sélecteur de catégorie, confirmation d'archivage, délai de verrouillage, désactivation du code) |
| 44 états de départ | Confirmés (annexe B de la spécification) |
| Catégories prédéfinies, palette de 11 couleurs, 22 icônes au choix | Confirmées |
| Parseur vocal (§4.5), essais du PIN, délais de verrouillage | Conformes au code du prototype |
| Valeurs de couleur | Les variables du prototype sont **identiques** à `design-tokens.json`, en sombre et en clair |
| Écrans sans état de départ dédié | E07 (détail), E13 (nouveau budget), E24 (détection) et l'état vocal « terminé » ne s'atteignent qu'en naviguant ; ils sont décrits par la spécification |
| Écarts de la spécification | Mineurs, listés au §5 (I-11 à I-13) |

### 4.1 Manquant par rapport à ce que le document v1.2 annonce

| Ressource attendue | État |
|---|---|
| `HANDOFF.md` | **Présent** dans `docs/` depuis le 15 novembre 2026 (539 lignes). Analyse au §4.3 |
| Captures d'écran | **Absentes** en tant que fichiers. Les 17 planches existent dans le canevas, dans `Pandigo.html` et dans `Pandigo.pdf` |
| Icônes de catégorie | **Disponibles** : 23 tracés SVG (22 au choix et l'icône « grille ») dans `CatIcon.dc.html`. Il reste à les extraire en fichiers |
| Icônes d'interface | **Disponibles** : une trentaine de tracés SVG en ligne dans `Prototype.dc.html`. À extraire et à nommer |
| Polices Inter et Space Grotesk | À ajouter au projet (licence libre) ; le canevas les charge depuis Google Fonts |

### 4.2 Écrans à dessiner pour les décisions validées

| Fonction validée | Écran manquant |
|---|---|
| Suppression d'une transaction | Confirmation, corbeille et restauration |
| Solde initial | Saisie à la configuration et dans les paramètres, affichage |
| Changement de devise | Réglage, avertissement « pas de conversion » |
| Dates passées et futures | Sélecteur de date, liste des opérations planifiées |
| Cycle de vie des budgets | Détail, modification, suspension, suppression |
| PIN oublié | Parcours de récupération |
| Sauvegarde et restauration | ~~Création, phrase secrète, choix du fichier, confirmation du remplacement~~ (avec les composants existants, D-50) |
| Diagnostics | ~~Entrée « Exporter un rapport de diagnostic »~~ (placée dans Données, D-42) |
| Permission micro refusée | Écran de refus (Q-22) |

### 4.3 `HANDOFF.md` : apports et parties périmées

Le handoff est le document de passation rédigé pendant la conception (itérations 01 à 03). La spécification le classe en source S4 : à jour pour les tokens, **proposition non validée** pour le reste. Ordre de priorité retenu : décisions v1.2, addendum v1.1, prototype et spécification, puis handoff.

**Ce qu'il apporte et que les fichiers locaux n'avaient pas**

| Apport | Section du handoff | Usage |
|---|---|---|
| Fiche détaillée de 31 composants `Pdg*` : dimensions, rayons, états (appuyé, désactivé, chargement, erreur) | §5 | Base du design system (ADR-0016) |
| Fiche de 11 composants vocaux : transcription en direct, onde, bouton micro, surlignage des entités | §15.4 | Idem, pour E10 |
| Retour au toucher : opacité 0,7 à l'appui, retour haptique léger sur le pavé et les puces, plus marqué sur le micro | §2, §15.4 | Composants ; l'haptique reste ouverte (Q-33) |
| Table des routes | §6 | Reprise dans `ARCHITECTURE.md` §6 |
| Schéma SQL proposé | §7 | Comparé dans `DATA_MODEL.md` §11 |
| Paramètres du hash du PIN : PBKDF2-HMAC-SHA256, 150 000 itérations, sel de 16 octets | §3, §9 | Repris dans ADR-0012 |
| Délais vocaux : silence final 0,9 s, écoute de 30 s au plus, analyse affichée 600 ms au moins ; conduite en cas d'interruption | §15.6 | Repris dans ADR-0011 |
| Textes des permissions iOS, écran « Micro non autorisé » | §15.6 | Proposition pour Q-22 |
| Détection Android : liste blanche d'applications, expression d'extraction du montant, texte brut non conservé | §11 | Module `payment_detection` |
| Historique paginé par 50 | §8 | Proposition technique, reprise dans `ARCHITECTURE.md` §7 |
| Masquage dans le sélecteur d'applications quand un code est actif | §9 | Proposition, Q-34 |
| Une phrase de test de plus pour le parseur (« J'ai pris un taxi », arrêt prématuré → précision) | §15.5 | Tests |

**Ce qui est périmé dans le handoff** (le prototype et les décisions validées priment)

| Sujet | Handoff | État actuel |
|---|---|---|
| Grand montant du tableau de bord | « Reste à dépenser » avec anneau de 78 | « Solde du compte », anneau de 46 dans une ligne secondaire |
| Prénom et profil | « Bonjour, {prénom} », carte profil dans les paramètres, dossier d'onboarding « profil, code, biométrie » | Supprimés à l'itération 03 : aucun profil, aucun code à l'accueil |
| Points du code | 4 points | 4 ou 6 |
| Parseur : « loyer » | Factures | Logement ; le prototype ajoute aussi Éducation, Commerce et Investissements |
| Date du formulaire | Auj. / Hier, appui long pour un sélecteur | Vrai sélecteur de date, passé ou futur (validé) |
| Devises | Une seule devise affichée en V1 | Devise d'origine par transaction, sans conversion (validé) |
| Suppression | `deleted_at` « réservé », aucune suppression | Suppression logique et corbeille de 30 jours (validé) |
| Code oublié | Réinitialisation des données envisagée | Authentification par l'appareil (validé) ; secours ouvert (N-04) |
| Voix hors ligne | Question ouverte | Locale en priorité, pas de cloud en V1 (validé) |
| Moteur SQLite | `sqlite3_flutter_libs` | Paquet en fin de vie ; `drift_flutter` seul |
| Compteur de catégories | « 16 actives · 2 personnalisées » | Donnée de démonstration |

**Propositions du handoff non reprises par l'architecture, avec la raison**

| Proposition du handoff | Choix de l'architecture | Raison |
|---|---|---|
| Montant signé (négatif = dépense) | Montant positif et type explicite | Règle validée « montant > 0, le signe vient du type » ; contrôle de cohérence avec la catégorie |
| `occurred_at` en millisecondes | Jour civil local et heure | Un budget ne doit pas changer de période avec le fuseau (ADR-0008) |
| Verrouillage par redirection vers `/lock` | Surcouche au-dessus du routeur | Conserve la pile et les saisies en cours (ADR-0003) |
| État du code dans la table `settings` | Dans le stockage sécurisé | Un seul endroit pour ce qui touche au code ; rien dans la sauvegarde (ADR-0012) |
| `lucide_icons` | Icônes extraites du canevas | Dessins propres au projet (ADR-0016) |
| Plugin `notification_listener_service` | Service natif du module | Une dépendance tierce de moins sur un point sensible ; à réévaluer à l'étape 14 |

### 4.4 Limite de l'analyse

`Pandigo.pdf` n'a pas pu être affiché, faute d'outil de rendu sur le poste. Les 17 planches ont été lues dans leur code source (canevas et `Pandigo.html`), pas vues en image. La référence visuelle utilisée est donc le code des planches, la spécification et les tokens. Le code donne les valeurs exactes (couleurs, tailles, rayons, espacements) ; il ne remplace pas un contrôle visuel sur appareil.

## 5. Incohérences entre ressources

À arbitrer avant l'étape « design system ». Conformément à la spécification, le prototype interactif prime sur les planches statiques.

| # | Sujet | Ressource A | Ressource B | Proposition |
|---|---|---|---|---|
| I-1 | Couleurs de catégorie | `pandigo_theme.dart` : 9 couleurs fixes par catégorie | Tokens et prototype : palette de 11 couleurs au choix | **Corrigé** (`feature/design-tokens`) : `PdgColors.palette`, clés `PdgCategoryColor` |
| I-2 | Catégories prédéfinies | `pandigo_theme.dart` : 9 clés, sans Logement, Éducation, Commerce, Investissements | Prototype : 14 catégories | Suivre le prototype. Thème **corrigé** (`feature/design-tokens`) : il ne connaît plus les catégories, seulement la palette ; les 14 catégories relèvent des données de référence (`DATA_MODEL.md` §6, étape 3) |
| I-3 | Anneau du tableau de bord | Tokens : `ringGauge` 78 | Prototype et spécification §8.3 : 46 | **Levé par le canevas** : 46. La valeur des tokens vient de la planche statique V1 (anneau de 76) |
| I-4 | Montant du solde | Tokens : `amountXL` 38 | Prototype et spécification §8.2 : 40 | **Levé par le canevas** : 40. La valeur 38 vient de la planche statique V1 |
| I-5 | Styles typographiques | Tokens : 12 styles | Prototype : 22 tailles de texte distinctes, de 9 à 56 | **Tranchée** (D-09) : les 22 tailles sont conservées, sans regroupement |
| I-6 | Nombre d'icônes | Spécification §5.2 : 22 icônes | Spécification §8.5 : 23 dessins | 22 au choix + 1 icône « grille » d'interface |
| I-7 | Tokens Dart « générés » | En-tête du fichier | Aucun générateur dans le dépôt | **Corrigé** (`feature/design-tokens`) : `tool/generate_tokens.dart`, test de fraîcheur |
| I-8 | Titre de l'historique | Onglet « Historique » | Titre d'écran « Transactions » | À trancher (annexe A5 de la spécification) |
| I-9 | Suffixe monétaire | « FCFA » codé partout dans le prototype | Devises EUR et USD proposées | Le suffixe dépend de la devise de chaque montant |
| I-10 | `CLAUDE.md` | « the directory is not a git repository » | Le dépôt est initialisé | **Corrigé** (`feature/repository-setup`) |
| I-11 | Tokens absents du JSON | `design-tokens.json` | Prototype : couleurs décoratives du splash (`deco1`, `deco2`), ombre de carte, ombre du segment actif | **Corrigé** (`feature/design-tokens`) : `deco1`, `deco2`, `categoryRest`, `scrim` ; ombres du toast, de la feuille et de l'interrupteur |
| I-12 | Noms des tokens | JSON : `statusOk`, `statusWarn`, `statusOver`, `skeleton`, `expenseBar` | Prototype : `ok`, `warn`, `over`, `skel`, `expBar` | Sans effet : les valeurs sont identiques ; garder les noms du JSON |
| I-13 | Identifiant d'écran | Spécification : `archiveSheet` (E18) | Prototype : pas d'écran de ce nom, la confirmation dépend de l'état `archiveId` | Sans effet sur le produit |
| I-14 | Tuile de catégorie | Tokens : 74 × 72 | Prototype : 74 × 72 dans le formulaire, hauteur 78 dans le sélecteur E11 | Deux variantes du même composant |
| I-16 | Clés des catégories prédéfinies | Handoff : clés anglaises (`food`, `housing`, `utilities`…) | Prototype : identifiants français (`alim`, `logement`, `factures`…) | Clés du handoff retenues dans `DATA_MODEL.md` §6, cohérentes avec les clés d'icône et de couleur |
| I-17 | Mots-clés du parseur | Handoff §15.5 : 9 catégories, « loyer » en Factures | Prototype et spécification §4.5 : 13 catégories, « loyer » en Logement | Le prototype fait foi ; le contenu reste à valider (Q-23) |
| I-18 | Thème si la configuration est passée | Handoff : thème système | Prototype : sombre | Tranché : sombre (D-19) |
| I-19 | Blocage après 5 essais | Handoff : 30 s, puis 1, 5 et 15 min | Prototype : 30 s fixes | Ouvert (Q-19) |
| I-15 | Planches statiques V1 | Tableau de bord statique : « Reste à dépenser » en grand, anneau de 76, sélecteur de mois | Prototype : « Solde du compte », anneau de 46, pas de sélecteur de mois | Le prototype fait foi (annexe A de la spécification) ; les planches statiques ne servent que pour l'identité visuelle |

## 6. Détails techniques à déterminer (ne relèvent pas du Product Owner)

| Sujet | Moyen |
|---|---|
| Français reconnu hors ligne selon les appareils | Essai E-1 du plan d'implémentation |
| Durée de la dérivation de clé Argon2id | Essai E-2 |
| Code de l'appareil via `local_auth` sur Android 8 à 10 | Essai E-3 |
| Minimums de plateforme du paquet `sqlite3` 3.x | Essai E-4 |
| Taille et rotation du journal de diagnostic | À fixer à l'étape 3 |
