# ADR-0018 — Git Flow, fichiers de dépôt et ressources volumineuses

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : Git Flow obligatoire ; branches `main`, `develop`, `feature/*`, `bugfix/*`, `release/*`, `hotfix/*` ; aucun commit direct sur `main` ; Conventional Commits ; aucun push automatique ; aucune réécriture d'historique sans autorisation. Pour les ressources volumineuses : versionner ce qui sert au développement, étudier Git LFS pour les gros exports binaires, laisser hors dépôt les archives redondantes, proposer un `.gitignore` et un `.gitattributes`.

État constaté le 15 novembre 2026 : branche `main`, aucun commit, aucun remote, aucun `.gitignore` ; ni l'extension `git flow` ni Git LFS ne sont installés. `design/Pandigo.html` pèse 14 Mo et `design/Pandigo.pdf` 11 Mo.

## Problème

Comment amorcer le dépôt dans le respect de Git Flow, et que faire des deux exports de 25 Mo avant le premier commit, puisque l'historique ne sera pas réécrit ?

## Options étudiées

**Outillage Git Flow**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Commandes Git ordinaires, règles documentées | Rien à installer ; chaque opération est explicite | Discipline manuelle |
| B. Extension `git flow` | Commandes raccourcies | Outil de plus ; les branches `bugfix/*` demandent une configuration |

**Exports volumineux**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. `Pandigo.html` dans Git LFS, `Pandigo.pdf` hors dépôt | Le prototype, référence du comportement, est versionné sans alourdir l'historique ; le PDF reprend les mêmes 17 planches | Git LFS à installer ; le futur remote doit le prendre en charge |
| Y. Les deux dans Git LFS | Tout est versionné | Le PDF est redondant |
| Z. Les deux en commit ordinaire | Aucun outil | 25 Mo définitifs dans l'historique, et autant à chaque nouvel export |
| W. Les deux hors dépôt | Dépôt léger | La référence de comportement n'est plus versionnée |
| V. Sources du canevas Design dans le dépôt (`design/canvas/` : 17 fichiers `.dc.html` et `canvas.json`, 0,4 Mo de texte) ; `Pandigo.html` et `Pandigo.pdf` hors dépôt | La référence de comportement est versionnée, lisible et comparable d'une version à l'autre ; aucun outil à installer ; dépôt léger | Les sources ne s'ouvrent pas seules dans un navigateur : pour voir le prototype, il faut le canevas en ligne ou l'export local |

Le canevas (lien transmis le 15 novembre 2026) contient exactement les 17 planches de `Pandigo.html`, qui n'en est qu'un export empaqueté.

## Décision proposée

Options A et V. Elle remplace la recommandation initiale (option X) : les sources du canevas rendent Git LFS inutile. Le lien du canevas est consigné dans `CLAUDE.md`.

**Amorçage** (chaque action sur accord explicite)
1. Ajouter `.gitignore` et `.gitattributes`.
2. Copier les sources du canevas dans `design/canvas/` (option V) ; installer Git LFS seulement si l'option X ou Y est préférée.
3. Commit initial sur `main` : c'est la seule exception à « aucun commit direct sur `main` », car `develop` ne peut pas naître d'une branche vide.
4. Créer `develop` depuis ce commit.

**Flux**

| Travail | Branche | Depuis | Vers |
|---|---|---|---|
| Fonctionnalité, documentation, architecture | `feature/<nom>` | `develop` | `develop` |
| Correction ordinaire | `bugfix/<nom>` | `develop` | `develop` |
| Préparation de version | `release/<version>` | `develop` | `main` (étiquette `vX.Y.Z`) et `develop` |
| Correction urgente | `hotfix/<nom>` | `main` | `main` (étiquette) et `develop` |

Fusions sans avance rapide. Versions au format sémantique. Sans remote, la revue est la validation du Product Owner.

**`.gitignore` proposé**

```gitignore
# macOS
.DS_Store

# Flutter / Dart
.dart_tool/
.flutter-plugins-dependencies
.pub-cache/
.pub/
build/
coverage/

# IDE
.idea/
*.iml
.vscode/

# Android
android/.gradle/
android/local.properties
android/key.properties
*.jks
*.keystore

# iOS
ios/Pods/
ios/.symlinks/
ios/Flutter/Flutter.framework
ios/Flutter/Flutter.podspec
**/xcuserdata/

# Secrets et données locales
.env
*.pandigo

# Exports du canevas Design, régénérables, conservés hors dépôt
design/Pandigo.html
design/Pandigo.pdf
```

**`.gitattributes` proposé**

```gitattributes
* text=auto eol=lf

*.png binary
*.jpg binary
*.ttf binary
*.otf binary
*.pdf binary

# Sources du canevas Design : texte, une planche par fichier
design/canvas/** text eol=lf

# Code généré
*.g.dart linguist-generated=true
```

## Conséquences

- `CLAUDE.md` doit mentionner les branches `bugfix/*`, qu'il ne cite pas encore.
- Les SVG, les tokens, les fichiers de thème et les spécifications sont versionnés normalement.
- `Pandigo.html` et `Pandigo.pdf` restent sur le poste, hors dépôt ; ils se régénèrent depuis le canevas.
- `CLAUDE.md`, qui désigne aujourd'hui `Pandigo.html` comme source de vérité du comportement, doit désigner `design/canvas/Prototype.dc.html`.
- Si le canevas est modifié en ligne, ses sources doivent être recopiées dans le dépôt : la copie versionnée est la référence du développement.
- Le choix entre V, X, Y, Z et W revient au Product Owner (N-14) et doit précéder le premier commit.
