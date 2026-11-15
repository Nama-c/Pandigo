# ADR-0007 — Montants en unités mineures, devise par ligne

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : chaque transaction conserve son montant et sa devise d'origine ; aucune conversion ; changer la devise principale ne modifie pas l'historique ; ne jamais additionner des montants de devises différentes ; ne pas inventer de taux de change. La spécification définit les montants comme des entiers sans décimales, ce qui vaut pour le franc CFA ; l'euro et le dollar, proposés à la configuration, ont des centimes.

## Problème

Comment stocker et manipuler les montants pour que le mélange de devises soit impossible par construction, sans figer une règle produit encore ouverte ?

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Entier en unités mineures + code devise sur chaque ligne ; type `Money` dans le domaine | Exact ; couvre XOF (0 décimale) et EUR/USD (2) ; mélange détecté par le type | Formatage dépendant du registre des devises |
| B. Entier en unités principales + devise | Colle à la règle « entier sans décimales » | Interdit définitivement les centimes ; migration lourde ensuite |
| C. Nombre à virgule flottante | Simple | Erreurs d'arrondi, inacceptables pour de l'argent |
| D. Une seule devise globale | Le plus simple | Contraire à la décision validée |

## Décision proposée

Option A. Le registre des devises (code, décimales, libellé) est en code. Toutes les requêtes d'agrégation sont groupées par devise. Les budgets et le solde initial portent leur devise.

## Conséquences

- Pour XOF, l'unité mineure est le franc : le comportement du prototype est inchangé.
- Aucune conversion n'existe dans le code ; aucun taux n'est stocké.
- La devise principale est un réglage : devise par défaut des saisies et devise des indicateurs.
- Restent ouverts : l'affichage en présence de plusieurs devises (N-01), la saisie des décimales (N-02), les budgets après changement de devise (N-03).
