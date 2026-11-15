# ADR-0003 — Navigation avec go_router, verrouillage en surcouche

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

La navigation comporte quatre onglets, des pages poussées, des feuilles plein écran et des feuilles du bas (spécification §6.1). Les transitions sont identiques sur iOS et Android **[V]**. Le verrouillage peut survenir à tout moment, au retour dans l'application **[V]**.

## Problème

Quel outil de navigation, et comment afficher le verrouillage sans perdre l'écran en cours ?

## Options étudiées

**Navigation**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. `go_router` | Coquille à onglets avec piles indépendantes ; redirections ; maintenu par l'équipe Flutter | Feuilles du bas à écrire en routes maison |
| B. `auto_route` | Typage fort | Génération de code supplémentaire |
| C. Navigator manuel | Aucune dépendance | Onglets et redirections à réécrire |

**Verrouillage**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Surcouche au-dessus du routeur | La pile et les saisies en cours sont conservées ; le contenu est masqué | Composant à part |
| Y. Route `/lock` atteinte par redirection (proposition du handoff, §6) | Uniforme ; simple à écrire | Remplace l'écran en cours : une saisie non enregistrée est perdue au verrouillage automatique ; risque d'afficher le contenu pendant la transition |

## Décision proposée

Options A et X. Les transitions (280 ms pour un écran, 340 ms pour une feuille) sont définies une fois et appliquées aux deux plateformes.

## Conséquences

- La table des routes du handoff (§6) est reprise comme base, hors `/lock` : `/splash`, `/onboarding`, `/setup/*`, `/home`, `/transactions`, `/budgets`, `/stats`, `/add`, `/add/voice`, `/settings/*`.
- Les feuilles renvoient un résultat à l'écran d'origine, qui affiche le toast.
- La surcouche de verrouillage est aussi l'endroit naturel d'un masquage dans le sélecteur d'applications, si cette option (Q-34) est retenue.
