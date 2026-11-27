<p align="center">
  <img src="design/assets/brand/pandigo_mark.svg" width="96" alt="Logo Pandigo">
</p>

<h1 align="center">Pandigo</h1>

<p align="center">
  Vos dépenses et revenus, notés en quelques secondes, gardés sur votre téléphone.<br>
  Application de finances personnelles en français, pensée pour l'Afrique de l'Ouest (franc CFA par défaut).
</p>

<p align="center">
  <img src="docs/images/dashboard.png" width="200" alt="Tableau de bord">
  <img src="docs/images/history.png" width="200" alt="Historique">
  <img src="docs/images/budgets.png" width="200" alt="Budgets">
  <img src="docs/images/statistics.png" width="200" alt="Statistiques">
</p>

## Ce que fait Pandigo

- **Saisie rapide** d'une dépense ou d'un revenu au pavé numérique, avec catégories, date passée ou future et description.
- **Dictée** : « J'ai payé 2 500 de taxi » remplit le formulaire. La reconnaissance se fait sur le téléphone, rien n'est envoyé en ligne, et rien n'est enregistré sans confirmation.
- **Budgets** hebdomadaires ou mensuels par catégorie, alerte à 80 % et au dépassement, sans jamais bloquer une saisie ; modification, suspension et corbeille.
- **Tableau de bord et statistiques** : solde, revenus et dépenses de la période, répartition par catégorie, tendances du mois et de la semaine.
- **Historique** avec recherche, filtres, opérations à venir et corbeille de 30 jours.
- **Détection des paiements (Android, version Play Store)** : avec votre accord, Pandigo lit les notifications d'applis de paiement mobile (Wave, Orange Money, Djamo…) et propose la dépense à confirmer. Ce n'est pas une connexion bancaire.
- **Notifications locales** : budget atteint, paiement détecté, opération du jour, rappel du soir ; toutes désactivables.
- **Confidentialité** : aucune inscription, aucun serveur. Code d'accès et biométrie facultatifs, sauvegarde chiffrée (Argon2id et AES-256-GCM) à garder où vous voulez, export CSV et import de relevés (CSV, Excel, PDF).
- **Devises** : franc CFA (XOF, XAF), euro et dollar ; les montants de devises différentes ne sont jamais additionnés.

<p align="center">
  <img src="docs/images/dashboard_light.png" width="200" alt="Tableau de bord en thème clair">
  <br><sub>Thème sombre par défaut, thème clair et thème du système au choix.</sub>
</p>

## Technique

| | |
|---|---|
| Plateformes | Android 8.0 (API 26) et plus, iOS 15 et plus, en portrait |
| Code | Flutter 3.44 et Dart 3.12, un seul code pour les deux plateformes |
| Données | SQLite local par Drift, migrations versionnées et testées |
| État | Riverpod, couches présentation / domaine / données (`docs/ARCHITECTURE.md`) |
| Interface | Design system maison (composants `Pdg*`), aucun aspect Material ou Cupertino par défaut |
| Langue | Français, prêt pour d'autres langues (fichiers ARB) |

Les décisions d'architecture sont dans `docs/ADR/`, les décisions produit dans `docs/DECISIONS_LOG.md`, les exigences dans `docs/PANDIGO_CAHIER_DES_CHARGES_CONSOLIDE_v1.1.md`.

## Démarrer

```sh
flutter pub get                     # dépendances et textes générés
tool/check.sh                       # format, analyse statique et tous les tests
flutter run                         # sur le téléphone ou le simulateur connecté
flutter run -t lib/dev/catalog_main.dart   # catalogue des composants (développement)
```

Deux APK Android sont produits avec la clé de publication : la version complète pour le Play Store (`flutter build apk --release`) et la version du site, sans la détection des paiements, que Play Protect bloquerait hors Play Store (`tool/build_site_apk.sh`).

Les captures de ce fichier sont produites avec des données fictives :

```sh
flutter test tool/screenshots/screenshots_test.dart --update-goldens
```

## Organisation du dépôt

```
lib/app/         démarrage, navigation, dépendances
lib/core/        thème, composants, base de données, montants, dates, textes
lib/features/    une fonctionnalité par dossier : domain/ data/ presentation/
test/            tests unitaires, de widgets et parcours complets
docs/            exigences, architecture, ADR, décisions
design/          sources du design (canevas, jetons, marque)
```

Le travail suit Git Flow : `main` pour les versions publiées, `develop` pour l'intégration, une branche `feature/…` par fonctionnalité, fusionnée sans avance rapide. Les messages de commit suivent Conventional Commits.

## Site web

Un site de présentation est en préparation ; il sera publié sur Vercel.
