# Polices embarquées

Les deux familles sont sous licence SIL Open Font License 1.1 (`LICENSE.txt` dans chaque dossier). Elles sont embarquées dans l'application : aucune police n'est téléchargée à l'exécution (TECH_STACK.md §2.3).

| Famille Flutter | Fichier | Graisse | Provenance |
|---|---|---|---|
| `Inter` | `inter/Inter-Regular.ttf` | 400 | Inter 4.1, publication officielle `rsms/inter` (`Inter-4.1.zip`, dossier `extras/ttf/`), fichier inchangé |
| `Inter` | `inter/Inter-Medium.ttf` | 500 | idem |
| `Inter` | `inter/Inter-SemiBold.ttf` | 600 | idem |
| `SpaceGrotesk` | `space_grotesk/SpaceGrotesk-Medium.ttf` | 500 | Space Grotesk 2.0.0, `ttf/static/`, fichier inchangé (touches du pavé numérique et du code) |
| `SpaceGrotesk` | `space_grotesk/SpaceGrotesk-SemiBold.ttf` | 600 | Instance statique `wght=600` de `SpaceGrotesk[wght].ttf` (Space Grotesk 2.0.0, publication officielle `floriankarsten/space-grotesk`), produite avec `fontTools.varLib.instancer` ; table des noms ajustée (famille « Space Grotesk », style « SemiBold ») |
| `SpaceGrotesk` | `space_grotesk/SpaceGrotesk-Bold.ttf` | 700 | Space Grotesk 2.0.0, `ttf/static/`, fichier inchangé |

La publication 2.0.0 de Space Grotesk ne fournit pas de SemiBold statique, d'où l'instance générée. La licence de Space Grotesk ne déclare aucun nom de police réservé, ce qui autorise une version modifiée sous ce nom.

Graisses retenues : celles du prototype, listées dans `design/design-tokens.json` (`typography.weights`). Un test vérifie que `pubspec.yaml` déclare exactement ces graisses ; toute nouvelle graisse doit être ajoutée au JSON, ici et dans `pubspec.yaml`.
