# Pandigo — Choix technologiques

| Élément | Valeur |
|---|---|
| Version | 1.0 |
| Date | 15 novembre 2026 |
| Statut | **Accepté** le 15 novembre 2026 (`DECISIONS_LOG.md`, D-07) : ce document détaille les ADR 0001 à 0018 acceptés ; les points marqués **[O]** restent ouverts |

Étiquettes : **[V]** décision produit validée · **[R]** recommandation technique · **[T]** à déterminer par mesure ou essai.

Seuls Flutter/Dart, SQLite et l'absence de service distant sont des exigences produit. Le reste est une recommandation technique, acceptée avec les ADR ; les versions de paquets se figent dans `pubspec.lock`.

## 1. Socle

| Élément | Valeur | Statut |
|---|---|---|
| Framework | Flutter, une seule base pour iOS et Android | **[V]** |
| Version installée | Flutter 3.44.6, Dart 3.12.2 (canal stable) | Constaté sur le poste |
| Version à retenir | 3.44.x ou plus récente : `go_router`, `speech_to_text`, `flutter_svg` et `local_auth_android` exigent Flutter ≥ 3.44.0 | **[R]** |
| Fixation de la version | Version de Flutter consignée dans le dépôt et dans `CLAUDE.md` à la création du projet | **[R]** |
| iOS minimum | 15 ; Flutter exige 13 | **[V]** figé le 15/11/2026 (D-05) |
| Android minimum | 8.0 / API 26 ; Flutter exige API 24 | **[V]** figé le 15/11/2026 (D-05) |
| Identifiant de l'application | `com.pandigo.app` (Android : `applicationId` et `namespace` ; iOS : Bundle Identifier) | **[V]** (D-06) |

Le détail de la vérification des versions minimales est dans `ARCHITECTURE.md` §17 et ADR-0017.

## 2. Dépendances proposées

Versions relevées sur pub.dev le 15 novembre 2026. Elles seront figées dans `pubspec.lock` à la création du projet.

### 2.1 Application

| Besoin | Paquet | Version relevée | Justification | Alternatives écartées |
|---|---|---|---|---|
| État et injection | `flutter_riverpod` | 3.5.0 | Consomme directement les flux Drift ; dépendances remplaçables en test ; pas de génération de code | Bloc (plus verbeux pour le même résultat) ; Provider (moins sûr à la compilation) |
| Navigation | `go_router` | 18.1.4 | Coquille à onglets, redirections de démarrage, maintenu par l'équipe Flutter | `auto_route` (génération de code) ; Navigator manuel |
| Base locale | `drift` + `drift_flutter` | 2.35.4 / 0.3.1 | Requêtes typées, flux réactifs, migrations testables, tests en mémoire | `sqflite` (SQL en chaînes, ni flux ni test de migration) ; Isar, Hive, ObjectBox (ne sont pas SQLite, contraire à l'exigence) |
| Moteur SQLite | `sqlite3` | 3.x (via `drift_flutter`) | SQLite embarqué, identique sur tous les appareils | SQLite du système (versions hétérogènes) |
| Secrets | `flutter_secure_storage` | 11.2.0 | Trousseau iOS et Keystore Android | — |
| Biométrie et code de l'appareil | `local_auth` | 3.0.2 | Paquet officiel ; accepte aussi le code de l'appareil, nécessaire à la récupération du PIN | — |
| Reconnaissance vocale | `speech_to_text` | 7.5.0 | Résultats partiels, niveau sonore, mode strictement local | Canal natif maison (coût élevé) |
| Cryptographie | `cryptography` + `cryptography_flutter` | 2.9.0 / 2.3.4 | AES-GCM et PBKDF2 délégués au système ; Argon2id disponible en Dart | `pointycastle` ; libsodium |
| Fichiers | `path_provider`, `file_picker`, `share_plus` | 2.1.6 / 13.4.0 / 13.3.1 | Emplacements, choix du fichier à importer ou à restaurer, enregistrement du modèle d'import, partage du CSV, de la sauvegarde et du diagnostic | `file_selector` |
| Compression | `archive` | 4.7.1 | gzip de la charge utile de sauvegarde | — |
| CSV | `csv` | 8.0.0 | Échappement correct, à l'export comme à l'import | Écriture manuelle |
| Excel (import) | `archive` + `xml` | 4.7.1 / 7.0.1 | Lecteur .xlsx maison : archive ZIP de fichiers XML, valeurs des cellules seulement (ADR-0020) | `excel` 4.0.6 (impose `archive` 3.6, en conflit avec la sauvegarde) |
| PDF (import, lot 2) | `pdfrx` | 2.4.8 | Texte des relevés PDF, sur l'appareil (D-32) ; dernière version compatible avec Dart 3.12 (Flutter 3.44.6), les versions 2.6 et suivantes exigeant Dart 3.13 | Syncfusion (licence commerciale) |
| Localisation et formats | `flutter_localizations`, `intl` | SDK / 0.20.3 | Fichiers ARB, dates en français | — |
| Images vectorielles | `flutter_svg` | 2.4.0 | Logo et icônes de catégorie | Police d'icônes |
| Utilitaires | `uuid`, `clock`, `logging` | 4.6.0 / 1.1.3 / — | Identifiants, horloge injectable, journal local | — |
| Version de l'application | `package_info_plus` | 10.2.2 | En-tête de sauvegarde et rapport de diagnostic | — |

### 2.2 Développement

| Besoin | Paquet | Remarque |
|---|---|---|
| Génération Drift | `drift_dev`, `build_runner` | Seule génération de code du projet |
| Tests | `flutter_test`, `integration_test` | SDK |
| Doublures | `mocktail` 1.0.5 | Sans génération de code |
| Fichiers SQLite de test | `sqlite3` | Copie de sécurité avant migration (ADR-0014) |
| Analyse statique | `flutter_lints` | Règles renforcées dans `analysis_options.yaml` |

### 2.3 Volontairement absents

| Non retenu | Raison |
|---|---|
| Service de rapport de plantage ou d'analyse d'audience | Décision validée : aucun service distant **[V]** |
| `google_fonts` | Télécharge les polices à l'exécution ; Inter et Space Grotesk sont embarquées |
| `freezed`, `riverpod_generator` | Dart 3 (classes scellées, records) suffit ; limite la génération de code à Drift |
| Bibliothèque de graphiques | Cinq graphiques très spécifiques (hachures, repère du jour, anneau conique), dessinés en `CustomPainter` |
| SQLCipher | Le chiffrement de la base n'est pas une exigence de la V1 |
| Client HTTP, SDK cloud | Aucune fonction réseau en V1 **[V]** |
| `shared_preferences` | Les préférences sont en base pour entrer dans la sauvegarde |
| `device_info_plus` | `dart:io` suffit pour le rapport de diagnostic |

### 2.4 Comparaison avec les paquets proposés par le handoff

Le handoff (`docs/HANDOFF.md` §3) propose une liste de paquets. Elle concorde avec la présente sélection pour l'état, la navigation, Drift, la biométrie, le stockage sécurisé, la cryptographie, les graphiques dessinés, le CSV, le partage, la voix, les polices embarquées et la localisation.

| Paquet du handoff | Décision ici | Raison |
|---|---|---|
| `sqlite3_flutter_libs` | Non retenu | En fin de vie ; remplacé par `drift_flutter` |
| `lucide_icons` | Non retenu | Les icônes du projet sont extraites du canevas |
| `notification_listener_service` | Non retenu pour l'instant | Service natif dans le module ; à réévaluer à l'étape 14 |
| `permission_handler` | À évaluer à l'étape 13 | `speech_to_text` demande lui-même le micro ; le besoin restant est d'ouvrir les réglages du système après un refus |

## 3. Constats de vérification

1. **`sqlite3_flutter_libs` est en fin de vie** (version `0.6.0+eol`). Le moteur SQLite est désormais fourni par le paquet `sqlite3` 3.x. Il ne faut dépendre que de `drift_flutter`. Essai E-4, fait le 17 novembre 2026 avec `sqlite3` 3.5.2, `drift` 2.35.4 et `drift_flutter` 0.3.1 :
   - binaires Android compilés pour l'API 24 (note `NT_ANDROID_TYPE_IDENT`, NDK r29), pour arm64-v8a, armeabi-v7a et x86_64 : compatibles avec l'API 26 ;
   - binaire iOS `minos 12.0`, framework `MinimumOSVersion 13.0` : compatible avec iOS 15 ;
   - exécuté sur Galaxy S25 (Android 17, API 37) et iPhone 11 (iOS 27.2.1) : SQLite 3.53.4, clés étrangères, déclencheur `RAISE(ABORT)`, index unique partiel, `RETURNING` et fonctions JSON fonctionnent.
   - Les minimums ne sont pas essayés sur un appareil sous iOS 15 ou Android 8 ; ils reposent sur les métadonnées des binaires.
   - **Téléchargement à la compilation** : par défaut, le hook de `sqlite3` télécharge les binaires précompilés depuis les versions GitHub du paquet, vérifiés par empreinte sha256 inscrite dans le paquet publié sur pub.dev. La première compilation exige donc le réseau ; l'application, elle, n'en a jamais besoin. Une compilation depuis `sqlite3.c` (`hooks.user_defines.sqlite3.source: source`) reste possible si cette dépendance devient inacceptable **[R]**.
2. **`cryptography` n'a pas été publié depuis novembre 2025.** Il ne sert qu'à des primitives standard, derrière une interface du domaine ; il reste remplaçable.
3. **`cryptography_flutter` délègue AES-GCM et PBKDF2 au système**, pas Argon2id, qui s'exécute en Dart. D'où la mesure demandée avant de figer la dérivation de clé (ADR-0013).
4. **`speech_to_text` sur Android** n'utilise la reconnaissance strictement locale qu'à partir de l'API 31 ; en dessous, il transmet seulement une préférence pour le hors ligne.
5. **Tous les plugins vérifiés** acceptent iOS 15 et l'API 26.

## 4. Plateforme native

| Sujet | iOS | Android |
|---|---|---|
| Voix | Textes d'usage du micro et de la reconnaissance vocale | Permission `RECORD_AUDIO` |
| Biométrie | Texte d'usage de Face ID | `USE_BIOMETRIC` |
| Détection des paiements | Sans objet | Service d'écoute des notifications, en Kotlin, dans le module `payment_detection` |
| Sauvegarde du système | Données sensibles exclues des sauvegardes iCloud (D-04) | `allowBackup` et règles d'extraction des données excluant Pandigo des sauvegardes (D-04) |
| Icône d'application | `pandigo_mark.svg` | Icône adaptative à partir de `pandigo_glyph.svg` |

## 5. Outillage

- **Icônes** : un script de `tool/` extrait les tracés SVG du canevas (`CatIcon.dc.html`, `Prototype.dc.html`) vers `assets/icons/`. Aucun jeu d'icônes tiers.
- **Tokens** : `tool/generate_tokens.dart` génère `lib/core/theme/pandigo_tokens.dart` (constantes, `PdgColors`, `PdgTextStyles`) depuis `design-tokens.json`, qui reste la source de vérité ; un test échoue si le fichier généré n'est plus à jour.
- **Vérification locale** : un script unique enchaîne formatage, analyse et tests. Il sert de condition de fusion tant qu'aucune intégration continue n'existe.
- **Code généré** : les fichiers produits par Drift sont versionnés **[R]**, pour que le projet se compile sans étape préalable.
