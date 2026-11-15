# ADR-0015 — Gestion des erreurs et diagnostics locaux

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : aucun service distant de rapport de plantage en V1 ; journaux locaux ; export volontaire des rapports de diagnostic ; aucune transmission automatique de données financières ou personnelles. La spécification prévoit un état d'erreur sur le tableau de bord et des messages précis pour chaque erreur de saisie.

## Problème

Comment traiter les erreurs de façon uniforme et garder de quoi diagnostiquer un problème sans rien envoyer et sans exposer de données personnelles ?

## Options étudiées

**Erreurs**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Erreurs attendues en types `Failure` scellés dans un `Result` ; exceptions réservées aux anomalies | Le compilateur impose de traiter chaque cas ; messages maîtrisés | Un peu plus de code |
| B. Exceptions partout | Habituel | Cas oubliés ; messages techniques montrés à l'utilisateur |

**Diagnostics**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Journal local tournant + export volontaire | Conforme à la décision | Aucune vision des plantages sans action de l'utilisateur |
| Y. Service distant | Vision complète | Écarté par décision validée |

## Décision proposée

Options A et X.

- La présentation traduit chaque `Failure` en message de la spécification.
- Les erreurs inattendues sont capturées globalement, journalisées, et mènent à un écran d'erreur avec relance.
- Le journal est un fichier de taille bornée, avec rotation.
- **Règle de contenu** : événements techniques et identifiants uniquement. Jamais de montant, de description, de nom de catégorie, de transcription, de PIN ni de phrase secrète.
- « Exporter un rapport de diagnostic » produit un fichier (version de l'application, système, journal) remis à la feuille de partage.

## Conséquences

- Un test vérifie que le journal ne reçoit pas les champs interdits.
- Le rapport est lisible par l'utilisateur avant envoi : c'est un fichier texte.
- Ajouter un service distant plus tard reste une décision produit, avec consentement.
