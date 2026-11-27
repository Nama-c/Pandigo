# ADR-0016 — Design system maison et graphiques dessinés

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : identité visuelle identique sur iOS et Android, ni Material ni Cupertino par défaut ; thèmes sombre, clair et système ; accessibilité (cibles ≥ 44 dp, contraste ≥ 4,5:1, état jamais porté par la seule couleur) ; aucun texte en dur. Le dépôt contient `design-tokens.json`, déclaré source de vérité, et deux fichiers Dart en retard sur lui (voir `OPEN_PRODUCT_DECISIONS.md` §5).

Le canevas Claude Design a été lu en source le 15 novembre 2026 (17 planches). Il confirme que :

- les couleurs du prototype sont identiques à `design-tokens.json`, en sombre et en clair ;
- les 23 icônes de catégorie existent en tracés SVG dans `CatIcon.dc.html`, et une trentaine d'icônes d'interface en SVG en ligne dans `Prototype.dc.html` (grille de 24, trait de 2, extrémités arrondies) ;
- le prototype emploie 22 tailles de texte, alors que les tokens ne décrivent que 12 styles ;
- quelques valeurs des tokens (anneau à 78, montant à 38) viennent des planches statiques V1 et non du prototype (46 et 40).

Le handoff (`docs/HANDOFF.md`) fournit en plus la fiche de 31 composants `Pdg*` (§5) et de 11 composants vocaux (§15.4) : dimensions, rayons, états. Certaines de ses valeurs sont périmées (anneau de 78, 4 points de code, titre avec prénom).

## Problème

Comment construire l'interface pour qu'elle soit fidèle au design sur les deux plateformes, comment réaliser les cinq graphiques, et d'où tirer les icônes et les valeurs exactes ?

## Options étudiées

**Composants**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Composants `Pdg*` maison, lus depuis des extensions de thème ; `MaterialApp` comme simple conteneur | Fidélité totale ; rendu identique | 35 composants à écrire et à tester |
| B. Widgets Material fortement personnalisés | Moins de code | Comportements Material résiduels (ondulation, hauteurs, focus) ; écarts entre plateformes |

**Graphiques**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. `CustomPainter` | Hachures, repère du jour, anneau conique : tout est réalisable à l'identique | Code de dessin à écrire |
| Y. Bibliothèque de graphiques | Rapide pour les barres et la courbe | Ne couvre pas les éléments spécifiques ; style à contourner |

**Tokens**

| Option | Avantages | Inconvénients |
|---|---|---|
| 1. Fichiers Dart générés depuis `design-tokens.json` | Une seule source ; pas de dérive | Un script à maintenir |
| 2. Fichiers Dart tenus à la main | Aucun outil | La dérive existe déjà |

**Icônes**

| Option | Avantages | Inconvénients |
|---|---|---|
| I. Extraire les tracés du canevas en fichiers SVG, affichés avec `flutter_svg` et colorés par le thème | Identiques au design ; aucune ressource à demander ; une icône = un fichier | Une étape d'extraction et de nommage |
| II. Jeu d'icônes tiers (Lucide, Material) | Immédiat | Dessins différents de ceux du design |
| III. Redessiner chaque icône en `CustomPainter` | Aucune dépendance | Long, sans bénéfice |

## Décision proposée

Options A, X, 1 et I. Polices Inter et Space Grotesk embarquées. Un catalogue interne affiche chaque composant dans les deux thèmes.

**Ordre de référence pour une valeur visuelle** : le code du prototype (`Prototype.dc.html`), puis `design-tokens.json`, puis la spécification, puis le handoff ; les planches statiques V1 ne servent que pour l'identité (logo, principes). Quand le prototype et les tokens divergent, le JSON est corrigé pour suivre le prototype.

**Composants** : les noms et le découpage sont ceux du handoff (`PdgCard`, `PdgSegmented`, `PdgBudgetBar`, `PdgLiveTranscript`…). Sa fiche sert de point de départ pour les états que le prototype ne montre pas toujours (appuyé, désactivé, chargement). Le retour au toucher se fait par l'opacité (0,7 à l'appui), sans ondulation.

## Conséquences

- C'est le poste de coût principal du projet ; il est placé au début du plan.
- Avant tout écran, `design-tokens.json` est complété depuis le prototype : anneau à 46, montant du solde à 40, styles typographiques manquants, couleurs décoratives du splash, ombres. Les fichiers Dart sont ensuite générés.
- Les icônes sont extraites du canevas vers `assets/icons/` : 23 icônes de catégorie, nommées par leur clé (`food`, `car`, `home`…), et les icônes d'interface.
- Chaque composant a un test de widget dans les deux thèmes ; les plus complexes ont une image de référence.
- Les écrans des décisions v1.1 et v1.2 restent à dessiner (N-13) : les composants existants les couvrent en grande partie, mais leur mise en page n'est pas définie.
- Le contrôle visuel final se fait sur appareil, à côté du prototype : la lecture du code donne les valeurs, pas le rendu.
