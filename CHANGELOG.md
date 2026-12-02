# Journal des versions

Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et la numérotation [SemVer](https://semver.org/lang/fr/). Les références D-xx renvoient à `docs/DECISIONS_LOG.md`.

## [1.0.3] — 2 décembre 2026

### Ajouté
- Option « Vérifier les mises à jour » (Android, désactivée par défaut) : une fois par jour au plus, Pandigo regarde si une nouvelle version est publiée et l'annonce sur le tableau de bord. Elle est proposée à la première ouverture (D-70).

### Modifié
- Après deux ouvertures, « Dicter » lance l'écoute aussitôt, sans l'écran d'exemples (D-69).
- La notification « Paiement détecté » disparaît dès qu'on ouvre Pandigo, même sans la toucher.
- Icône des notifications plus grande dans la barre d'état.

### Corrigé
- Le contenu qui défile ne passe plus sous l'heure et les icônes du téléphone.
- Le bouton « Toutes » de la vérification vocale ouvre bien la liste des catégories.
- Dictée : « j'ai acheté 12 voitures à 5000 » donne 5 000 et non 12 ; les mots-clés sont reconnus au pluriel (« pains ») et la description reprend ce qui a été acheté (D-71).

## [1.0.2] — 27 novembre 2026

### Ajouté
- Deux APK Android, signés avec la même clé : `pandigo-1.0.2.apk` pour le site, installable depuis un navigateur, et `pandigo-1.0.2-complete.apk` avec la détection des paiements, destiné au Play Store (D-68).

### Modifié
- La version du site n'inclut pas la détection des paiements : Google Play Protect bloque l'installation hors Play Store des applis qui lisent les notifications. Tout le reste est identique.

## [1.0.1] — 27 novembre 2026

### Modifié
- La version Android est signée avec la clé de publication de Pandigo (et non plus la clé de débogage) : les prochaines mises à jour pourront s'installer par-dessus celle-ci. L'application elle-même ne change pas.

### Connu
- Une installation de la 1.0.0 signée en débogage ne peut pas être mise à jour par la 1.0.1 : désinstallez-la d'abord, après une sauvegarde chiffrée si vous voulez garder vos données.

## [1.0.0] — 27 novembre 2026

Première version publiée, pour Android 8.0 et plus et iOS 15 et plus.

### Saisie
- Nouvelle dépense ou nouveau revenu au pavé numérique : catégorie, date passée ou future, description ; virgule pour l'euro et le dollar (D-26).
- Dictée en français, reconnue sur le téléphone ; dates dites (« le 19 de ce mois »), montants en chiffres ou en lettres ; rien n'est enregistré sans confirmation (D-52 à D-57).
- Import de relevés CSV, Excel et PDF, avec vérification ligne par ligne (D-31 à D-34).
- Détection des paiements sur Android (Wave, Orange Money, Djamo) : suggestions à confirmer, doublons signalés, mouvements vers un coffre ignorés (D-58 à D-61).

### Suivi
- Tableau de bord : solde, revenus et dépenses de la semaine ou du mois, budgets, répartition, dernières transactions.
- Historique avec recherche, filtres et totaux ; opérations à venir (D-65) ; corbeille de 30 jours pour les transactions et les budgets (D-27, D-64).
- Budgets hebdomadaires et mensuels : alertes à 80 % et au dépassement, modification, suspension, suppression (D-35 à D-38, D-62, D-63).
- Statistiques : flux de la période, répartition par catégorie, tendance du mois, comparaison des semaines.
- Catégories prédéfinies et personnalisées, archivage sans perte d'historique.

### Confidentialité et données
- Tout reste sur le téléphone, sans compte ni serveur ; données exclues des sauvegardes du système (D-04).
- Code d'accès et biométrie facultatifs, verrouillage automatique (D-43 à D-46).
- Sauvegarde chiffrée (Argon2id, AES-256-GCM) et restauration par remplacement (D-47 à D-51).
- Export CSV et rapport de diagnostic sans donnée personnelle (D-41, D-42) ; « Effacer toutes les données » (D-39).

### Confort
- Thème sombre par défaut, thème clair et thème du système.
- Notifications locales facultatives : budget, paiement détecté, opération du jour, rappel du soir (D-67).
- Écran bloqué en portrait (D-66).

### Connu
- Les identifiants Android de MTN MoMo, Moov Money et Free Money ne sont pas encore vérifiés : leurs notifications ne sont pas lues.
- La version Android est encore signée avec la clé de débogage (corrigé en 1.0.1).
