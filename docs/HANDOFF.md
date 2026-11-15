# Pandigo — Handoff développeur (V1)

> Destinataire : Claude Code, qui implémente Pandigo en Flutter/Dart.
> Références visuelles : le canevas Design « Pandigo » (écrans clés, prototype interactif, galeries mode clair / parcours d’accueil / états).
> Fichiers livrés avec ce document :
>
> - `design-tokens.json` : la source de vérité des tokens.
> - `lib/core/theme/pandigo_tokens.dart` et `lib/core/theme/pandigo_theme.dart` : les tokens et le thème, prêts à l’emploi (Flutter ≥ 3.27, à cause de `Color.withValues`).
> - `assets/brand/pandigo_mark.svg` et `assets/brand/pandigo_glyph.svg` : le logo.

---

## 1. Périmètre V1

**Inclus**
- Première utilisation (itération 03) : **3 écrans de présentation**, puis une **configuration facultative** en 3 étapes (devise + apparence, catégories favorites, premier budget), chacune passable. Aucune permission, aucune question personnelle, **aucun code imposé**.
- **Catégories prédéfinies et personnalisées** (itération 03), séparées entre dépenses et revenus : créer, modifier, archiver, restaurer (§16).
- **Verrouillage facultatif** (itération 03) : code à 4 ou 6 chiffres, biométrie, verrouillage automatique réglable, activables dans Paramètres › Confidentialité et sécurité (§9).
- Tableau de bord avec un sélecteur semaine / mois.
- Saisie rapide d’une dépense ou d’un revenu, avec un aperçu de l’effet sur le budget.
- **Saisie vocale** (itération 02) : dicter une dépense ou un revenu, voir la transcription en direct, vérifier puis confirmer. Elle sert **uniquement** à créer une transaction (§15).
- Historique complet : recherche, filtres, détail, modification. **Aucune suppression automatique.**
- Budgets hebdomadaires et mensuels par catégorie, avec des **limites souples** (alerte, jamais de blocage).
- Statistiques : revenus contre dépenses, répartition, évolution, comparaisons.
- Paramètres : devise, catégories, thème sombre / clair / système, confidentialité et sécurité, alertes, export CSV, stockage.
- Android uniquement : détection facultative des paiements via les notifications. Elle propose une dépense à confirmer et n’est **pas** une intégration bancaire.

**Exclu de la V1** : comptes en ligne, synchronisation, multi-devise active, plusieurs portefeuilles, suppression automatique.

**Hors périmètre, à ne pas implémenter maintenant :**
- **V1.x** : « Safe-to-Spend », insights financiers avancés.
- **V2** : assistant conversationnel, questions sur l’historique, conseils budgétaires, rapports en langage naturel, commandes vocales de l’app, analyse IA avancée, synchronisation cloud.
La structure de données doit rester compatible avec une synchronisation future (voir §7 : UUID, `updated_at`, `deleted_at`).

## 2. Principes de mise en œuvre

1. **Un seul design pour iOS et Android.** On n’utilise ni l’apparence Material par défaut ni les widgets Cupertino. `MaterialApp` sert uniquement de conteneur (navigation, localisation, thème). Tous les éléments visibles sont des widgets `Pdg*` maison qui lisent `context.pdg` (couleurs) et `context.pdgText` (styles).
2. **Pas d’effet d’ondulation (ripple).** Le retour au toucher se fait par l’opacité (0.7 pendant l’appui) plus un retour haptique léger (`HapticFeedback.selectionClick`) sur le pavé et les puces.
3. **Fonctionnement hors ligne (offline-first).** SQLite est la source de vérité, et toute écriture est locale et immédiate.
4. **Montants en entiers.** Le XOF n’a pas de décimales : on stocke un `int` dans l’unité de la devise. Une dépense est négative, un revenu positif.
5. **Accessibilité.** Zones tactiles d’au moins 44 dp, contraste du texte d’au moins 4.5:1 (les tokens le respectent dans les deux thèmes), `Semantics` sur les boutons-icônes et les graphiques. Les états ne reposent jamais sur la couleur seule : il y a toujours un texte ou un pourcentage.
6. **Ni émoji ni icône de marque tierce.** Les icônes sont des traits de 2 px (style « lucide » : `lucide_icons` ou des SVG maison).

## 3. Architecture recommandée

```
lib/
  app/                 # PandigoApp, router, bootstrap (verrou, thème, locale)
  core/
    theme/             # pandigo_tokens.dart, pandigo_theme.dart (fournis)
    widgets/           # composants Pdg* (§5)
    format/            # MoneyFormatter, DateLabels
    security/          # PinService, BiometricService, AppLockController
    db/                # AppDatabase (drift), migrations
  features/
    onboarding/        # intro, profil, code, biométrie
    lock/              # écran de connexion
    dashboard/
    transactions/      # liste, détail, formulaire
    budgets/           # liste, création
    stats/
    settings/
    detection/         # Android : écoute notifications → suggestions
  l10n/                # app_fr.arb (+ futures langues)
```

| Besoin | Paquet conseillé |
|---|---|
| État | `flutter_riverpod` |
| Navigation | `go_router` (avec un `redirect` selon l’état d’onboarding et de verrou) |
| SQLite | `drift` (+ `sqlite3_flutter_libs`), sinon `sqflite` |
| Biométrie | `local_auth` |
| Stockage sécurisé (hash du code) | `flutter_secure_storage` |
| Hash du code | `cryptography` (PBKDF2-HMAC-SHA256, 150 000 itérations, sel aléatoire de 16 octets) |
| Graphiques | `CustomPainter` maison (plus simple et fidèle que fl_chart pour ces formes) |
| Export | `csv` + `share_plus` (feuille de partage native) |
| Notifications Android | `notification_listener_service` (ou un `NotificationListenerService` natif) |
| Reconnaissance vocale | `speech_to_text` (SFSpeechRecognizer sur iOS, SpeechRecognizer sur Android), locale `fr_FR`, résultats partiels activés |
| Permissions | `permission_handler` (micro et reconnaissance vocale) |
| Polices | Inter et Space Grotesk embarquées (`assets/fonts/`) ; pas de chargement réseau |
| i18n | `flutter_localizations` + `intl` (fr par défaut) |

## 4. Tokens (résumé)

Le détail complet est dans `design-tokens.json`, déjà converti en Dart.

- **Couleurs** : deux jeux, `PdgColors.dark` (direction principale) et `PdgColors.light`. Les marques sont fixes dans les deux thèmes : indigo `#5E55F2`, lime `#D4F25C`.
  - Le lime est réservé au bouton d’ajout (FAB), au curseur de saisie, au point du logo et aux confirmations.
  - Les revenus sont en vert (`income`). Les dépenses sont affichées dans la couleur de texte normale, pas en rouge, pour un ton moins anxiogène.
- **Catégories** : une couleur par catégorie et par thème. La pastille d’icône utilise la couleur à 16 % d’opacité, la tuile sélectionnée 12 % avec une bordure de 2 px dans la couleur pleine.
- **Typographie** : Space Grotesk pour les titres et les montants (chiffres tabulaires obligatoires), Inter pour le texte.
- **Espacements** : 4, 8, 12, 16, 20, 24, 32. La marge d’écran est de 20 et le padding des cartes de 16.
- **Rayons** : 6 (puce de légende), 10 (puce), 14 (champ, bouton, touche), 16 (carte), 20 (feuille), 22 (barre d’onglets), 36 (touche de code ronde).
- **Élévation** : en sombre, aucune ombre ; la hiérarchie vient des surfaces `bg → surface → surface2`. En clair, une ombre de 1 px sur les cartes.
- **Mouvement** : un écran entre en fondu avec un décalage Y de 6 sur 280 ms ; une feuille modale monte de 48 sur 340 ms ; un toast reste visible 2,8 s.

## 5. Composants

| Widget | Rôle | Spécifications clés | États |
|---|---|---|---|
| `PdgScaffold` | Page standard | Fond `bg`, marges horizontales 20, haut = zone sûre + 10 ; garder 120 dp en bas quand la barre d’onglets est visible | — |
| `PdgLargeTitle` | Titre d’écran | `titleLarge`, avec éventuellement un sous-titre `subtle` au-dessus (« Bonjour, Chris ») | — |
| `PdgCard` | Conteneur | `surface`, rayon 16, padding 16 à 20, `cardShadow` | — |
| `PdgSegmented` | Choix exclusif (Semaine/Mois, Dépense/Revenu, Hebdo/Mensuel, Thème) | Hauteur 44, piste `segTrack` avec un padding de 4 ; segment actif `segOn`/`segOnFg` avec un rayon de 9 ; animation de 200 ms | par défaut, actif, appuyé |
| `PdgChip` | Filtre | Hauteur 36, rayon 10, `surface`/`text2` ; actif `chipBg`/`chipFg` en 600 | par défaut, actif |
| `PdgIconButton` | Action icône | 44×44, rayon 14, `surface` ; variante primaire `primary` ; `Semantics(label)` obligatoire | par défaut, appuyé, désactivé |
| `PdgButton` | Action principale ou secondaire | Hauteur 54, rayon 14 ; `primary` / `secondary` (bordure `line2`) / `text` (`text3`, hauteur 48) | par défaut, appuyé, désactivé, chargement (indicateur à la place du libellé) |
| `PdgTextField` | Saisie | Hauteur 50, rayon 14, bordure `line2` qui passe à `primary` au focus et à `statusOver` en erreur ; message d’erreur en `statusOverText`, taille 13, sous le champ | vide, focus, rempli, erreur |
| `PdgAmountDisplay` | Montant en saisie | `amountHero` de 56 ; `placeholder` quand la valeur est 0 ; curseur lime de 3×44 qui clignote à 1 s ; suffixe « FCFA » en 18/`text3` | vide, rempli, erreur (secousse de 420 ms) |
| `PdgAmountKeypad` | Pavé de saisie | Grille de 3 colonnes, touches de 52 dp, écart de 8, rayon 14 : 1-9, `000`, 0, ⌫ ; au plus 9 chiffres ; pas de zéro en premier | appuyé |
| `PdgPinPad` + `PdgPinDots` | Code d’accès | 4 points de 16 dp (contour `line2`, rempli `text`, erreur `statusOver`) ; touches rondes de 72 dp sur 3 colonnes, écart de 16×28 ; touche en bas à gauche : biométrie (verrouillage) ou vide | vide, partiel, erreur (secousse + message) |
| `PdgCategoryIcon` | Pastille de catégorie | 38 dp, rayon 11, fond teinté à 16 %, icône de 19 à 20 dp dans la couleur de la catégorie | — |
| `PdgCategoryTile` | Sélection de catégorie | 74×72, rayon 14, icône de 22 + libellé de 11 ; sélectionnée : bordure de 2 dans la couleur pleine et fond à 12 % | par défaut, sélectionnée, désactivée (opacité 0.4 + « déjà suivi ») |
| `PdgTransactionRow` | Ligne d’historique | Hauteur min. 62 ; icône, titre (15/500), sous-titre (catégorie · heure), montant (`amountMedium` signé « −3 500 » / « +30 000 » en `income`) ; séparateur `line` | par défaut, appuyé |
| `PdgDayHeader` | Groupe par jour | `overline` (« Aujourd’hui · sam. 14 nov. ») + solde net du jour à droite | — |
| `PdgBudgetBar` | Progression du budget | Hauteur 8 (10 pour le résumé), piste `track` ; remplissage dans la couleur du statut ; repère « aujourd’hui » de 2×14 en `text` ; en dépassement : partie pleine = limite/dépensé, séparateur de 2 dp, puis le surplus hachuré à 135° (bandes de 3 dp `statusOver`/`hatch`) | ok, warn, over |
| `PdgBudgetCard` | Budget par catégorie | Icône, nom, « dépensé / limite FCFA », % en couleur de statut, barre, ligne d’état ; en dépassement, bordure 1 dp `statusOverLine` | ok, warn, over |
| `PdgRingGauge` | Consommation globale | 78 dp, anneau de 7 dp, couleur de statut, % au centre | ok, warn, over |
| `PdgStackedBar` | Répartition compacte | Hauteur 14, rayon 5, écart de 2 entre les segments ; 4 principales catégories + « Autres (n) » en `rest` | vide (piste seule + texte) |
| `PdgDonut` | Répartition détaillée | 168 dp, épaisseur 22, total au centre | vide |
| `PdgBarPairChart` | Revenus contre dépenses | Paires de barres (`income` / `expenseBar`), 6 mois ou 7 jours, haut des barres arrondi à 3, période courante en gras | — |
| `PdgTrendChart` | Cumul mensuel | Ligne de 2.5 dp `statusOk` + aire à 14 %, mois précédent en pointillé `text4` (4/4), point final de 5 dp | — |
| `PdgAlertRow` | Alerte budget sur l’accueil | Point de 10 dp dans la couleur du statut + titre + sous-titre coloré + chevron ; mène à Budgets | warn, over |
| `PdgToast` | Confirmation | En bas, au-dessus de la barre d’onglets (106 dp) ; `toastBg`/`toastFg`, rayon 14 ; point de couleur (lime = ok, ambre = warn, corail = over) ; 2,8 s | — |
| `PdgTabBar` | Navigation principale | Flottante, marges de 16, bas à 26 dp + zone sûre, hauteur 66, rayon 22, `surface` + bordure `line2` ; 5 emplacements : Accueil, Historique, **[+] FAB lime 50×50 rayon 16**, Budgets, Statistiques ; actif en `accent`/600 | — |
| `PdgSwitch` | Interrupteur | 46×28, rayon 14 ; activé `primary`, désactivé `line2` ; pastille blanche de 22 ; `Semantics(toggled)` | on, off |
| `PdgSettingsRow` | Ligne de paramètre | Hauteur min. 54 ; libellé + sous-libellé facultatif + valeur, chevron ou interrupteur | — |
| `PdgEmptyState` | État vide | Icône dans une pastille de 56, titre en 18 Space Grotesk, texte `subtle` de 260 dp max, bouton primaire de 48 | — |
| `PdgErrorState` | Erreur de chargement | Pastille `statusOverBg` + icône `statusOver`, titre, texte rassurant, bouton « Réessayer » | — |
| `PdgSkeleton` | Chargement | Blocs `skeleton` avec un reflet `skeletonHighlight` animé sur 1,3 s ; reprend la forme de l’écran final | — |
| `PdgDetectedPaymentCard` | Suggestion Android | Carte avec une bordure `chipBg`, l’en-tête « Paiement détecté · à confirmer », le montant et deux boutons : « Ignorer » et « Vérifier et ajouter » | — |

## 6. Navigation

```
/splash                        (au moins 1,8 s, animation du logo)
  ├─ première utilisation → /onboarding (3 écrans ; « Passer » sur les écrans 1 et 2 → configuration)
  │     → /setup/currency → /setup/categories → /setup/budget → /home   (chaque étape : « Passer »)
  ├─ code activé → /lock  (biométrie, ou code en secours)  → /home
  └─ sinon → /home
Coquille avec onglets (ShellRoute) :
  /home          Tableau de bord
  /transactions  Historique  → /transactions/:id (détail) → /transactions/:id/edit (formulaire)
  /budgets       Budgets     → /budgets/new (feuille modale)
  /stats         Statistiques
Modales et pages poussées :
  [+] FAB / états vides      → feuille « Nouvelle transaction » : Dicter | Saisir
  /add                       Formulaire manuel ; tuile « Toutes » → feuille sélecteur de catégorie (+ création rapide)
  /add/voice                 Saisie vocale ; puce « Toutes » dans la vérification → même sélecteur
  /settings                  depuis l’icône engrenage de l’accueil
  /settings/categories       Gestion des catégories → /settings/categories/new | /:id/edit (feuille) → confirmation d’archivage
  /settings/security         Confidentialité et sécurité → /settings/security/pin (créer | modifier | désactiver)
                             → /settings/security/biometrics (activation) ; feuille « Verrouillage automatique »
  /settings/detection        Android uniquement (route absente sur iOS)
```

**Le `redirect` de go_router** applique trois règles, dans cet ordre :
1. Si l’onboarding n’est pas terminé, rediriger vers `/onboarding` (la configuration n’est **pas** requise : `/setup/*` est une suite facultative).
2. Si un code est activé **et** l’application est verrouillée, rediriger vers `/lock`.
3. Sinon, laisser passer.

**Quand verrouiller** (uniquement si un code est activé) :
- au démarrage à froid ;
- au retour au premier plan, selon le réglage `auto_lock` : `immediate` (dès `paused`), `1m`, `5m`, `15m` (temps passé en arrière-plan mesuré à partir de `paused`), `never` (seulement au démarrage à froid) ;
- quand l’utilisateur touche « Verrouiller maintenant ».

## 7. Données (SQLite)

```sql
CREATE TABLE categories (
  id TEXT PRIMARY KEY,            -- uuid ; les prédéfinies ont un id stable (seed)
  builtin_key TEXT UNIQUE,        -- food, transport, housing, health, leisure, shopping, education, utilities, communication,
                                  -- salary, freelance, business, investments, other_income ; NULL pour une catégorie personnalisée
  label TEXT NOT NULL,            -- prédéfinie : clé l10n ; personnalisée : texte saisi (1 à 24 caractères)
  label_norm TEXT NOT NULL,       -- minuscules, sans accents ni espaces doublés (anti-doublon)
  kind TEXT NOT NULL CHECK (kind IN ('expense','income')),  -- immuable après création
  color_key TEXT NOT NULL,        -- orange, blue, pink, teal, violet, yellow, green, cyan, indigo, brown, slate
  icon TEXT NOT NULL,             -- voir §16.3
  is_custom INTEGER NOT NULL DEFAULT 0,
  is_preferred INTEGER NOT NULL DEFAULT 0,  -- choisie à la configuration : affichée en premier dans les sélecteurs
  sort_order INTEGER NOT NULL,
  archived_at INTEGER,            -- NULL = active ; une catégorie n’est jamais supprimée
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (kind, label_norm)       -- pas de doublon par type, archivées comprises
);

CREATE TABLE transactions (
  id TEXT PRIMARY KEY,            -- uuid (compatible future sync)
  amount INTEGER NOT NULL,        -- négatif = dépense, positif = revenu, unité de la devise
  currency TEXT NOT NULL DEFAULT 'XOF',
  category_id TEXT NOT NULL REFERENCES categories(id),
  description TEXT,
  occurred_at INTEGER NOT NULL,   -- epoch ms, heure locale de saisie
  source TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','voice','notification')),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER              -- réservé (soft delete futur) ; jamais de purge automatique
);
CREATE INDEX idx_tx_occurred ON transactions(occurred_at DESC);
CREATE INDEX idx_tx_category ON transactions(category_id, occurred_at);

CREATE TABLE budgets (
  id TEXT PRIMARY KEY,
  category_id TEXT NOT NULL REFERENCES categories(id),
  period TEXT NOT NULL CHECK (period IN ('weekly','monthly')),
  limit_amount INTEGER NOT NULL CHECK (limit_amount > 0),
  currency TEXT NOT NULL DEFAULT 'XOF',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (category_id, period)    -- une catégorie = au plus un budget par période
);

CREATE TABLE detected_payments (  -- Android uniquement
  id TEXT PRIMARY KEY,
  amount INTEGER NOT NULL,
  raw_source TEXT NOT NULL,       -- package de l’app émettrice
  detected_at INTEGER NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending','accepted','dismissed')),
  transaction_id TEXT REFERENCES transactions(id)
);

CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);
-- currency=XOF (choisie à la configuration), theme=dark|light|system (choisi à l’onboarding, modifiable dans Paramètres), week_start=monday,
-- budget_alerts=1, pin_enabled=0|1, pin_length=4|6, biometrics_enabled=0|1, auto_lock=immediate|1m|5m|15m|never, detection_enabled=0|1, onboarding_done=0|1
```

Le hash du code d’accès, son sel et le compteur d’essais vont dans `flutter_secure_storage`, **jamais en SQLite**.

## 8. Règles métier

- **Périodes.** La semaine va du lundi 00:00 au dimanche 23:59. Le mois est le mois civil. Tout se calcule dans le fuseau horaire de l’appareil.
- **Dépense d’un budget** : somme des dépenses de la catégorie sur la période en cours. Le pourcentage vaut dépensé / limite.
- **Statut** :
  - `ok` en dessous de 80 % ;
  - `warn` de 80 % à moins de 100 % ;
  - `over` à partir de 100 % (voir `budgetStatus()`).
- **Limite souple.** On n’empêche jamais un enregistrement. Le formulaire montre l’aperçu « 82 % → 86 % » ; au-delà de 100 %, il affiche « Dépassement de X FCFA. Vous pouvez quand même enregistrer. » Après l’enregistrement, le toast reprend le statut.
- **Reste à dépenser** (accueil) : somme des limites de la période moins la somme de ce qui a été dépensé dans les catégories budgétées. S’il est négatif, afficher « Budgets dépassés de X » en `statusOver`.
- **Repère « aujourd’hui »** : (jour écoulé dans la période) / (durée de la période).
- **Comparaisons (statistiques)** :
  - Mois : le cumul au jour J comparé au cumul du mois précédent au même jour.
  - Semaine : la semaine en cours comparée à la semaine précédente entière.
  - Le badge est ambre quand on dépense plus, vert quand on dépense moins.
- **Format des montants** :
  - séparateur des milliers : espace fine insécable U+202F ;
  - pas de décimales en XOF ;
  - signe moins typographique « − » (U+2212) ;
  - « FCFA » en suffixe, plus petit.
  - Mettre en œuvre via `NumberFormat.decimalPattern('fr')` en contrôlant le séparateur.
- **Libellés de date** : « Aujourd’hui · sam. 14 nov. », « Hier · ven. 13 nov. », puis « Jeu. 12 nov. ».
- **Historique** : trié par `occurred_at DESC` et paginé par 50 (chargement infini). La recherche porte sur la description et le libellé de catégorie, insensible à la casse et aux accents.
- **Totaux de l’historique** : avec le filtre « Dépenses », n’afficher que le total des sorties ; avec « Revenus », que le total des entrées ; avec « Tout », les deux.

## 9. Confidentialité et sécurité (itération 03)

- **Rien n’est imposé.** Pas de code à l’onboarding ni au premier lancement. Tout se règle dans Paramètres › Confidentialité et sécurité.
- **Écran « Confidentialité et sécurité »** :
  - code désactivé : carte d’invitation « Protégez l’accès à Pandigo » avec le bouton « Activer un code d’accès » ;
  - section *Verrouillage* : interrupteur Code d’accès (« Activé · 4 chiffres »), « Modifier le code » (si actif), interrupteur Biométrie (désactivé avec la mention « Nécessite un code d’accès » sans code, « Non disponible sur cet appareil » sans capteur), Verrouillage automatique › valeur ;
  - « Verrouiller maintenant » (si actif) ;
  - section *Vos données* : « Stockées sur ce téléphone » et « Ce que protège le code ». **Formulation obligatoire** : le code protège l’ouverture de l’app et **ne chiffre pas** la base locale. Ne jamais laisser entendre le contraire.
- **Créer un code** : longueur 4 par défaut, avec un lien « Utiliser un code à 6 chiffres » (et inversement) pendant la première saisie. Puis confirmation ; si les codes diffèrent : « Les codes ne correspondent pas. Recommencez. », secousse et retour à la première saisie. Ensuite, si l’appareil a de la biométrie, écran d’activation (« Activer Face ID ? » / « Activer l’empreinte » + « Plus tard »), sinon retour aux réglages avec le toast « Code d’accès activé ».
- **Modifier le code** : code actuel, puis nouveau code (choix 4 ou 6 chiffres), puis confirmation, puis toast « Code d’accès modifié ».
- **Désactiver le code** : feuille de confirmation (« Pandigo s’ouvrira sans code… la biométrie sera désactivée. Vos données ne sont pas modifiées. ») avec « Continuer » et « Garder le code », puis saisie du code actuel. Le code et la biométrie sont alors désactivés.
- **Verrouillage automatique** : feuille avec 5 options radio. *Immédiatement*, *Après 1 minute* (par défaut), *Après 5 minutes*, *Après 15 minutes*, *Jamais* (code seulement au démarrage).
- **Biométrie** (`local_auth`, `biometricOnly: true`) :
  - iOS : « Face ID » ou « Touch ID » selon `getAvailableBiometrics` ; ajouter `NSFaceIDUsageDescription`.
  - Android : « Empreinte digitale » ; utiliser `FlutterFragmentActivity`.
  - Elle n’est disponible que si un code existe (le code reste le secours).
- **Écran de connexion** : « Pandigo est verrouillé » et une raison facultative (« Verrouillé automatiquement · après 1 minute »). La biométrie est proposée d’abord, sinon le pavé (touche biométrie en bas à gauche) et le lien « Utiliser le code ».
- **Essais** : 5. Ensuite temporisation de 30 s, puis 1, 5 et 15 min, avec un compteur persistant. Message : « Code incorrect · N essais restants ».
- **Stockage** : hash PBKDF2 + sel du code dans `flutter_secure_storage`, jamais en SQLite. La longueur du code est stockée pour dessiner le bon nombre de points.
- **Code oublié** : avec la biométrie, se déverrouiller puis changer le code. **Sans biométrie, voir §13.**
- **Sélecteur d’apps** : masquer le contenu (`FLAG_SECURE` sur Android ; écran flouté sur iOS en `inactive`) **seulement si un code est activé**.

## 10. Spécifications par écran

### Splash
Logo de 112 dp sur `bg`. L’anneau se dessine en 1,1 s, puis le point lime apparaît, puis le nom « pandigo » (Space Grotesk 44/600) et le slogan « Vos finances, en clair. ». Une barre de progression de 40×4 en bas. L’écran reste au moins 1,8 s, pendant que la base s’ouvre en parallèle. Un tap permet de passer.

### Présentation (3 écrans)
Barre de progression en 3 segments en haut, avec « Passer » à droite sur les écrans 1 et 2 (qui mène à la configuration). Une illustration de 372 dp construite avec les vrais composants, puis le titre (`titleOnboarding`), le texte et un CTA de 54. Balayage horizontal possible (`PageView`), avec un fondu et une montée de 8 dp de l’illustration.

| # | Titre | Texte | CTA | Illustration |
|---|---|---|---|---|
| 1 | Bienvenue sur Pandigo | L’application pour comprendre, suivre et maîtriser vos finances personnelles : revenus, dépenses et budgets réunis au même endroit. | Commencer | Logo + cartes flottantes Revenus / Dépenses / alerte budget / reste à dépenser |
| 2 | Comprenez vos finances | Classez revenus et dépenses par catégorie, fixez des budgets à la semaine ou au mois et soyez prévenu à l’approche d’une limite. | Suivant | Mini tableau de bord : sélecteur Semaine/Mois, anneau, répartition, 3 budgets (ok / 82 % / dépassé) |
| 3 | Enregistrez sans effort | Saisissez une opération au clavier ou dictez-la : vous vérifiez et corrigez toujours avant d’enregistrer. La voix reste facultative. | Entrer dans Pandigo | Carte d’écoute (transcription avec entités, onde, micro), ligne de transaction « à vérifier », mention « ou au clavier » |

### Configuration facultative (3 étapes)
En-tête : retour · « Configuration · n sur 3 » · « Passer ». Barre de progression en 3 segments.
1. **Devise** : liste radio avec Franc CFA BCEAO (XOF, présélectionné), Franc CFA BEAC (XAF), Euro, Dollar US, puis le sélecteur Apparence (Sombre / Clair / Système, aperçu immédiat). Lien « Passer la configuration » (vers l’accueil, avec XOF et le thème système).
2. **Catégories favorites** : grille de 3 colonnes avec les catégories de dépense, sélection multiple (coche dans la couleur de la catégorie), compteur « 3 sélectionnées ». Elles passent en tête des sélecteurs (`is_preferred`).
3. **Premier budget** : Hebdomadaire / Mensuel, puces de catégories (favorites d’abord), limite avec raccourcis 25 000 / 50 000 / 75 000 / 100 000. CTA « Créer ce budget et commencer » ; lien « Commencer sans budget ». Erreurs : « Choisissez une catégorie, ou passez cette étape. » et « Indiquez une limite supérieure à 0. »

On arrive sur l’accueil, vide si rien n’a été saisi, avec ses états vides et le toast « Bienvenue sur Pandigo ».

### Code et biométrie
Voir §9. L’écran du code a un en-tête « Nouveau code », « Modifier le code » ou « Désactiver le code », un titre, un texte, des points (4 ou 6, espacés de 18 ou 14 dp), une ligne d’erreur, le lien de longueur, puis le pavé rond de 72 dp.

### Connexion (verrouillage)
Logo de 64 dp, « Bonjour, {prénom} », « Pandigo est verrouillé ». Deux modes :
- **Biométrie** : un cercle de 120 dp avec l’état « Vérification… » puis « Déverrouillé ».
- **Code** : les points et le pavé, plus une aide en bas.

Après le déverrouillage : l’accueil avec un squelette pendant le chargement des données.

### Tableau de bord
- **Haut de l’écran** : « Bonjour, {prénom} » au-dessus du titre, bouton Paramètres à droite. En dessous, le sélecteur Semaine / Mois et la période (« Nov. 2026 » / « 9–15 nov. »).
- **Contenu, dans l’ordre** :
  1. La carte de suggestion Android (si elle existe).
  2. La carte principale :
     - « Reste à dépenser » avec la jauge en anneau et « sur X budgétés · N jours restants » ;
     - sans budget sur la période : « Dépenses du mois / de la semaine » et un raccourci « Créer » ;
     - puis les deux tuiles Revenus / Dépenses.
  3. Au plus 2 alertes de budget, triées par % décroissant, masquées si l’option est désactivée.
  4. « Où va votre argent » : barre empilée, légende des 4 premières catégories + Autres, lien « Analyser ».
  5. « Dernières transactions » : les 4 dernières et un lien « Tout voir ».
- **États** :
  - chargement : squelette de 3 cartes ;
  - erreur : `PdgErrorState` « Impossible de charger vos données » ;
  - vide : montants à 0, « La répartition apparaîtra dès votre première dépense. » et le bouton « Ajouter une dépense ».

### Ajouter / modifier une transaction (feuille plein écran)
Sélecteur Dépense / Revenu, montant, rangée de catégories qui défile sur le côté (celles du type choisi), description (facultative ; par défaut, le libellé de la catégorie), date (Auj. / Hier, appui long pour un sélecteur de date), aperçu de l’effet sur le budget, pavé, bouton « Enregistrer la dépense » / « le revenu » / « les modifications ».

- **Erreur** : montant à 0 → secousse + « Saisissez un montant supérieur à 0 ».
- **Après l’enregistrement** : retour à l’écran d’origine et toast avec le statut du budget.
- **En modification** : même formulaire, pré-rempli, avec l’indication « Modification de « … » ».

### Historique
Titre, bouton d’export, champ de recherche, puces Tout / Dépenses / Revenus, ligne « Novembre 2026 · N opérations » avec les totaux (voir §8), puis les groupes par jour.

États vides :
- **Aucune donnée** : « Votre historique est vide » et le bouton « Ajouter une transaction ».
- **Aucun résultat** : « Aucune transaction trouvée » et le bouton « Réinitialiser ».

### Détail d’une transaction
Grande pastille de catégorie, titre, montant de 44, tableau (Type, Catégorie, Date, Devise), carte « Budget {catégorie} » montrant la part de cette dépense, bouton « Modifier ».

### Budgets
- Sélecteur Hebdomadaires / Mensuels, bouton « + » en primaire.
- Carte de résumé : restant, dépensé / total, barre avec le repère du jour, légende des 3 états.
- Cartes de budget triées par % décroissant.
- État vide : « Aucun budget mensuel / hebdomadaire » et le bouton « Créer un budget ».

### Nouveau budget (feuille)
Période, grille de catégories (4 colonnes ; celles qui ont déjà un budget sur la période sont désactivées avec « déjà suivi »), limite (clavier numérique + raccourcis 10 000 / 25 000 / 50 000 / 75 000), aperçu « Déjà dépensé ce mois-ci : X FCFA, soit Y % ».

Erreurs : « Choisissez une catégorie » et « Indiquez une limite supérieure à 0 ».

### Statistiques
- Sélecteur Semaine / Mois et libellé de la période.
- Carte « Revenus vs dépenses » : solde, 6 mois ou 7 jours.
- Carte « Répartition des dépenses » : anneau et liste triée avec mini-barres relatives.
- Carte de comparaison : en mode Mois, courbe du cumul face au mois précédent ; dans les deux modes, deux tuiles chiffrées.
- Vide : « Pas encore de dépenses sur cette période. »

### Paramètres
Ordre des sections : Général (Devise, **Catégories** › « 16 actives · 2 personnalisées », Début de semaine), Apparence, **Confidentialité** (› Confidentialité et sécurité, avec l’état « Code activé · Face ID » ou « Aucun code d’accès »), Préférences, Données. Le reste ci-dessous est conservé.

1. **Carte profil** : initiale + prénom + « Espace local · cet appareil ».
2. **Général** : Devise, Début de semaine.
3. **Apparence** : Sombre / Clair / Système (application immédiate, via `ThemeMode`).
4. **Sécurité** : Code d’accès › Modifier, interrupteur de biométrie, Verrouiller maintenant.
5. **Préférences** : alertes de budget ; Détection des paiements (Android uniquement).
6. **Données** : Exporter l’historique (CSV), Stockage local.

### Détection des paiements (Android uniquement)
Explication en 3 engagements :
1. Rien n’est enregistré sans votre confirmation.
2. Aucune connexion à vos comptes ; seul le texte des notifications est lu, sur le téléphone.
3. Désactivable à tout moment.

« Autoriser l’accès aux notifications » ouvre `Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS`. Au retour, vérifier la permission et afficher « Activée ». Wave et Orange Money sont cités **à titre d’exemple**, sans logo ni prétention d’intégration.

## 11. Détection Android : mise en œuvre

- `NotificationListenerService` filtre une liste blanche de packages, configurable. Les noms de packages sont à vérifier sur le Play Store avant de coder.
- Extraction du montant par regex sur le texte, par exemple `(\d[\d\s. ]*)\s?(F|FCFA|XOF)`, avec des tests unitaires sur des exemples réels anonymisés.
- Un montant trouvé crée une ligne `detected_payments(status='pending')` et une carte de suggestion sur l’accueil. Une notification locale est facultative.
- « Vérifier et ajouter » ouvre le formulaire pré-rempli (`source='notification'`). « Ignorer » passe la ligne à `dismissed`.
- Aucun envoi réseau. Le texte brut de la notification n’est **pas** stocké, seulement le montant et le package.

## 12. Export CSV

- **Colonnes** : `date (ISO 8601), type (depense|revenu), categorie, description, montant, devise`.
- **Format** : séparateur `;`, encodage UTF-8 avec BOM (lisible dans Excel FR).
- **Nom du fichier** : `pandigo_transactions_AAAA-MM-JJ.csv`, partagé via la feuille de partage native.
- **Retours** : toast « Export CSV prêt · N transactions » ; en cas d’erreur, « L’export a échoué. Réessayez. » (point corail).

## 13. Questions ouvertes (décisions à prendre par Chris)

1. **Code oublié sans biométrie.** Proposer une réinitialisation complète, qui efface les données locales après un avertissement explicite et un export préalable conseillé ? En V1 sans compte, il n’y a pas d’autre option sûre.
2. **Devises autres que XOF** : la V1 affiche une seule devise ; changer de devise après saisie ne convertit pas les montants (à dire dans l’écran Devise des paramètres).
3. **Liste exacte des apps de paiement mobile** à écouter sur Android.
4. **Reconnaissance vocale hors ligne.** Exiger le mode sur l’appareil (`onDevice: true`), quitte à masquer « Dicter » quand il n’est pas disponible ? Le texte de l’écran ne doit rien promettre tant que ce n’est pas tranché.

*Tranché à l’itération 03 : code facultatif de 4 ou 6 chiffres, verrouillage automatique réglable sur 5 options.*

## 14. Ordre d’implémentation conseillé pour Claude Code

1. Thème : copier les fichiers fournis, déclarer les polices dans `pubspec.yaml`, ajouter `ThemeMode` dans les paramètres.
2. Composants de base : Card, Segmented, Chip, IconButton, Button, TextField, Switch, Toast, TabBar, puis une page catalogue de démonstration (`/dev/catalog`) pour les valider.
3. Base drift avec le schéma du §7, les seeds des catégories et les repositories, avec tests.
4. Formateurs (montant, dates) et règles budget (`budgetStatus`, périodes), avec tests unitaires.
5. Navigation : `go_router` avec les redirections onboarding et verrou.
6. Onboarding (3 écrans) et configuration facultative ; puis `CategoryRepository` (seeds, personnalisées, archivage, anti-doublon) ; puis Confidentialité et sécurité (PinService + secure storage, biométrie, `AppLockController` avec `auto_lock`) et l’écran de connexion.
7. Formulaire d’ajout et de modification, puis l’historique et le détail.
8. Budgets : liste et création.
9. Tableau de bord.
10. Statistiques (CustomPainters).
11. Paramètres et export CSV.
12. Détection Android (derrière `Platform.isAndroid`).
12 bis. Saisie vocale : `VoiceParser` pur Dart d’abord (tests sur le corpus du §15), puis `VoiceController` (machine à états), puis les écrans.
13. États vides, d’erreur et de chargement partout, puis passe d’accessibilité (Semantics, échelle de texte jusqu’à 1.3 sans débordement).
14. Tests de widgets sur les parcours clés : première utilisation, ajouter une dépense, créer un budget, dépasser un budget.

## 15. Saisie vocale (itération 02)

### 15.1 Principes
- C’est une **méthode de saisie**, pas un assistant : elle ne fait que pré-remplir une transaction. Toute phrase qui n’en décrit pas une aboutit à l’état d’erreur « Je n’ai pas reconnu de transaction ».
- **Jamais d’enregistrement sans confirmation explicite.** La sortie de la saisie vocale est toujours l’écran de vérification (ou le formulaire manuel pré-rempli).
- Même modèle et mêmes validations que la saisie manuelle : `TransactionDraft` → `TransactionService.create()` avec `source='voice'`.
- Utilisable à une main : toutes les commandes sont dans le tiers bas de l’écran, avec un bouton principal de 76 dp au centre.
- Pas de bulles de chat, pas d’avatar, pas de dégradés. La transcription est l’élément central.

### 15.2 Points d’entrée
- **Bouton + (FAB)** → feuille « Nouvelle transaction » avec deux grandes tuiles : **Dicter** (fond `chipBg`, micro dans un cercle `primary`) et **Saisir** (fond `surface2`, icône clavier), puis « Annuler ». Le scrim est cliquable pour fermer.
- **Formulaire manuel** : bouton micro (44 dp, `accent`) en haut à droite, pour passer en dictée.
- **Écran vocal** : bouton clavier en haut à droite, pour revenir à la saisie manuelle.

### 15.3 Machine à états (`VoiceController`)
```
ready ──tap micro──▶ listening ──stop / 0,9 s de silence──▶ stopped (≈0,45 s) ──▶ processing
processing ──montant trouvé──────────────▶ review
processing ──catégorie sans montant──────▶ clarify ──réponse vocale──▶ clarifyListening ──▶ clarifyProcessing ──▶ review | clarify(erreur)
                                                   └──« Saisir »──▶ formulaire manuel pré-rempli (mode voice)
processing ──rien entendu────────────────▶ error(silence)
processing ──ni montant ni catégorie─────▶ error(notTransaction)
error ──Réessayer──▶ listening      error ──Saisir à la main──▶ /add
review ──Confirmer──▶ enregistrement + toast « Dépense enregistrée par la voix »
review ──Modifier / tap montant──▶ /add (mode voice, pré-rempli ; « Confirmer la dépense »)
review ──Recommencer (micro)──▶ ready      toute étape ──Annuler / X──▶ retour, rien n’est enregistré
```

### 15.4 Écrans et composants
| Composant | Spécifications |
|---|---|
| `PdgEntryChooserSheet` | Feuille du bas, rayon 20, poignée de 36×5, titre 20 Space Grotesk, deux tuiles de 148 dp de haut (rayon 16), libellé 17/600 + sous-libellé 13 |
| `PdgVoiceTopBar` | X (annuler) · libellé central (« Saisie vocale », « Une précision ») ou **indicateur d’enregistrement** (pilule `surface` de 32 dp : point `statusOver` de 8 dp qui clignote à 1,2 s + « Écoute · 0:03 » en chiffres tabulaires) · bouton clavier |
| `PdgLiveTranscript` | Inter 26/1.35, graisse 500, interlettrage −0.01em, mots séparés de 0.28em. Chaque nouveau mot entre en 340 ms (opacité 0→1, flou 5→0, Y +5→0). Le **dernier mot partiel** est en `text3`, puis passe en `text` quand le suivant arrive. `Semantics(liveRegion: true)`. Vide pendant l’écoute : « Je vous écoute… » en `text4` |
| `PdgEntityHighlight` | Pendant l’analyse et la vérification, les éléments compris (montant, devise, type, mot-clé de catégorie, date) passent en `chipFg` sur `chipBg`, rayon 6 et padding horizontal de 4, avec une transition de 300 ms. Ils montrent à l’utilisateur ce que Pandigo a retenu |
| `PdgWaveform` | 28 barres de 3 dp (rayon 2, espacement 4, hauteur max 44), couleur `accent`. En écoute : échelle Y pilotée par le **niveau sonore réel** (`onSoundLevelChange`, lissé sur 80 ms). Au repos : échelle 0.12, opacité 0.45. `excludeSemantics` |
| `PdgMicButton` | 76 dp, `primary`, icône blanche de 30. Prêt : micro, « Commencer à parler ». En écoute : carré stop de 14 dp, halo pulsé (`primary` 45 % → 0 sur 18 dp, 1,2 s), « Arrêter l’enregistrement ». Occupé : `surface` + indicateur rotatif. Retour haptique `mediumImpact` au démarrage et à l’arrêt |
| `PdgVoiceExamples` | État prêt : surtitre « Par exemple » et 3 ou 4 phrases cliquables (hauteur 44, chevron `accent`). En production, un tap insère l’exemple comme modèle ; ce n’est pas une commande |
| `PdgVoiceProcessing` | Indicateur rotatif de 16 dp + « Analyse de votre phrase… » + 3 puces squelettes. Durée réelle : celle du parsing (< 50 ms) ; garder **au moins 600 ms** d’affichage pour la lisibilité |
| `PdgClarifyPrompt` | Transcription d’origine en 16/`text3` avec entités, puces de contexte (catégorie, description), question en Space Grotesk 30/600 : « Combien avez-vous dépensé ? » ou « … reçu ? ». Réponse vocale affichée en 26, ou « Saisir » qui ouvre le pavé |
| `PdgVoiceError` | Ancienne transcription en `text4`, puis une carte `statusWarnBg` avec titre et explication. Actions : « Réessayer » (primaire, icône micro) et « Saisir à la main » (secondaire) |
| `PdgVoiceReview` | En-tête X · « Vérification » · micro (recommencer). Carte citation (icône micro + transcription avec entités). Type en surtitre coloré, **montant 48** cliquable (« Touchez le montant pour le corriger »). Carte de champs : Type (segmenté), Catégorie (puces défilantes, la sélection en premier, raison « Déduit de « déjeuner » » en 12/`text4`), Description (champ), Date (Auj. / Hier / Avant-hier), Devise. Aperçu de l’effet sur le budget. Mention « Rien n’est enregistré avant votre confirmation. ». Boutons : « Modifier » (secondaire, 1fr) et « Confirmer la dépense » (primaire, 1.6fr) |

### 15.5 `VoiceParser` (pur Dart, déterministe, hors ligne)
Entrée : la transcription finale (fr). Sortie : `VoiceDraft { type, amount?, currency='XOF', categoryKey?, keyword?, description, date }`.

1. **Montant** :
   - d’abord les chiffres : `\d[\d\s .]*` (« 3 500 », « 150.000 ») ;
   - sinon les nombres en lettres (un… soixante, cent(s), mille), mais **seulement** si la phrase contient « mille », « cent(s) », « franc(s) » ou « FCFA », pour éviter que « un taxi » donne 1 ;
   - ne **jamais** inventer de montant.
2. **Type** : revenu si l’on trouve reçu, gagné, touché, salaire, versement, encaissé ou vendu ; sinon dépense.
3. **Catégorie** (premier mot-clé trouvé, dans le jeu du type détecté) :
   - Alimentation : déjeuner, dîner, restaurant, resto, petit-déj, courses, marché, supermarché, boulangerie, repas, pain.
   - Transport : taxi, bus, transport, essence, carburant, moto, train.
   - Loisirs : cinéma, concert, sortie, match.
   - Factures : électricité, facture, eau, loyer, internet.
   - Shopping : vêtements, chaussures, habits, boutique.
   - Santé : pharmacie, médecin, hôpital, médicaments.
   - Communication : crédit, forfait, recharge, téléphone.
   - Freelance : freelance, projet, mission, client.
   - Salaire : salaire, paie.
4. **Description** : le groupe après « pour (le|la|les|l’|un|une|des|du|mon|ma|mes) » s’il ne commence pas par un chiffre ; sinon un libellé par mot-clé (taxi → « Course en taxi », courses → « Courses ») ; sinon le libellé de la catégorie. Mettre une majuscule à l’initiale.
5. **Date** : « avant-hier » → J−2, « hier » → J−1, sinon aujourd’hui (« ce matin » et « ce soir » restent aujourd’hui).
6. **Décision** : montant présent → `review` ; catégorie sans montant → `clarify` ; ni l’un ni l’autre → `error(notTransaction)` ; transcription vide → `error(silence)`.

**Corpus de tests minimal (attendus) :**
| Phrase | Type | Montant | Catégorie | Description | État |
|---|---|---|---|---|---|
| J’ai dépensé 3 500 francs pour le déjeuner avec mes collègues. | Dépense | 3 500 | Alimentation | Déjeuner avec mes collègues | review |
| J’ai pris un taxi ce matin pour 2 000 francs. | Dépense | 2 000 | Transport | Course en taxi | review |
| J’ai reçu 150 000 francs pour mon projet freelance. | Revenu | 150 000 | Freelance | Projet freelance | review |
| J’ai acheté des courses. | Dépense | — | Alimentation | Courses | clarify → « Huit mille francs » = 8 000 |
| Combien j’ai dépensé ce mois-ci ? | — | — | — | — | error(notTransaction) |
| J’ai pris un taxi (arrêt prématuré) | Dépense | — | Transport | Course en taxi | clarify |

La V1 utilise ce parseur à règles, ce qui suffit pour le périmètre et ne demande ni réseau ni modèle. Une compréhension plus riche par IA relève de la V2 et ne doit pas être ajoutée maintenant.

### 15.6 Permissions et cas limites
- **Premier tap sur le micro** : demander les permissions micro et reconnaissance vocale.
  - iOS : `NSMicrophoneUsageDescription` (« Pandigo utilise le micro pour enregistrer vos dépenses à la voix ») et `NSSpeechRecognitionUsageDescription`.
  - Android : `RECORD_AUDIO`.
- **Refus** : écran d’erreur « Micro non autorisé » avec « Ouvrir les réglages » et « Saisir à la main ».
- **Reconnaissance indisponible** (pas de moteur, langue fr absente) : masquer la tuile « Dicter » et le bouton micro.
- **Délais** : silence final de 0,9 s (`pauseFor`), écoute de 30 s au maximum (`listenFor`).
- **Interruption** (appel, passage en arrière-plan) : arrêter, garder la transcription et aller à `processing`.
- **Accessibilité** : la transcription est annoncée (live region), tous les boutons ont un libellé, et la vérification est entièrement utilisable au lecteur d’écran.

## 16. Catégories prédéfinies et personnalisées (itération 03)

### 16.1 Règles
- Deux familles **étanches** : dépense et revenu. Un sélecteur ne propose que les catégories actives du type de la transaction ; le dépôt (repository) refuse aussi une transaction dont le type ne correspond pas à celui de sa catégorie.
- Le **type est immuable** une fois la catégorie créée (affiché verrouillé à l’édition, avec son explication).
- **Pas de suppression, seulement l’archivage.** Une catégorie archivée disparaît des sélecteurs et de la création de budget, mais les transactions passées **gardent leur catégorie** et restent visibles partout (historique, détail « Sport (archivée) », statistiques). Les budgets liés sont conservés.
- **Anti-doublon** : `label_norm` unique par type, archivées comprises. À l’enregistrement, si le nom existe : « « Voyage » existe déjà dans vos dépenses, parmi les archivées. » avec le bouton « Restaurer « Voyage » plutôt ». Depuis un sélecteur, si la catégorie existante est active : « Utiliser « … » ».
- Catégories prédéfinies : le nom n’est pas modifiable (localisé), l’icône et la couleur le sont, et elles peuvent être archivées.
- **Prédéfinies** :
  - dépenses : Alimentation, Transport, Logement, Santé, Loisirs, Shopping, Éducation, Factures, Communication ;
  - revenus : Salaire, Freelance, Commerce, Investissements, Autres revenus.

### 16.2 Écran « Catégories » (Paramètres › Catégories)
- Bouton + (primaire) en haut à droite, titre, sélecteur « Dépenses · 11 » | « Revenus · 5 », puis la phrase d’aide « Proposées uniquement lors de la saisie d’une dépense. ».
- **Mes catégories** : lignes (icône, nom, « Personnalisée · N opérations », chevron). État vide : carte en pointillés avec « Aucune catégorie personnalisée », un exemple contextualisé (tontine, abonnement / location) et le bouton « Créer une catégorie ».
- **Catégories Pandigo** : mêmes lignes, avec le nombre d’opérations.
- **Archivées · n** : repliées par défaut (« Afficher » / « Masquer ») ; icône grisée, « N opérations conservées », bouton « Restaurer ».

### 16.3 Créer / modifier (feuille plein écran)
- Aperçu en direct : pastille de 68 dp, nom (ou « Nom de la catégorie » en `text4`), badge du type.
- **Type** : sélecteur Dépense / Revenu (création uniquement). Verrouillé à l’édition, et verrouillé aussi quand on crée depuis une saisie, où le type est imposé par la transaction.
- **Nom** : 24 caractères maximum, compteur « 9/24 », exemples dans le placeholder. Erreurs : « Donnez un nom à la catégorie. » et doublon (§16.1). `aria-invalid` sur le champ.
- **Icône** : grille de 6 colonnes avec 22 icônes : `food, car, home, health, ticket, bag, book, bolt, phone, users, dumbbell, plane, gift, coffee, paw, wrench, music, briefcase, laptop, store, trend, other`. Chaque icône a un libellé d’accessibilité.
- **Couleur** : 11 pastilles de 36 dp (`orange, blue, pink, teal, violet, yellow, green, cyan, indigo, brown, slate`), chacune avec une variante claire et une variante sombre ; la sélection est marquée par un anneau et une coche.
- CTA « Créer la catégorie » ou « Enregistrer » ; en édition, « Archiver la catégorie » (texte `statusOverText`).
- **Confirmation d’archivage** (feuille) : « Archiver « Sport » ? » puis « Elle ne sera plus proposée lors de la saisie. Son opération passée reste visible dans l’historique, avec cette catégorie. Son budget est conservé. Vous pourrez la restaurer à tout moment. », avec « Archiver » et « Annuler ».

### 16.4 Sélecteur de catégorie (saisie manuelle et vocale)
- **Formulaire manuel** : rangée de 6 tuiles (favorites d’abord, la sélection toujours visible) + tuile en pointillés « Toutes ».
- **Vérification vocale** : 5 puces + puce « Toutes ».
- **« Toutes »** ouvre une feuille avec le titre « Choisir une catégorie », un badge du type (« Dépenses » / « Revenus »), une recherche (insensible aux accents) et une grille de 4 colonnes. La dernière tuile, « + Nouvelle » (« Créer « texte cherché » » si une recherche est en cours), ouvre l’éditeur avec le type imposé ; à l’enregistrement, la nouvelle catégorie est sélectionnée et l’utilisateur revient à sa saisie.
- La **saisie vocale** reconnaît aussi les catégories personnalisées actives citées par leur nom (« J’ai payé la tontine 10 000 francs » → Tontine), avant les mots-clés des catégories Pandigo.
