# ADR-0011 — Saisie vocale : reconnaissance locale et parseur séparés

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : priorité à la reconnaissance locale ; aucun prestataire cloud en V1 ; point d'extension pour en ajouter un plus tard, sous information et consentement explicites ; audio non conservé au-delà du nécessaire ; l'utilisateur vérifie et corrige toujours ; aucune transaction vocale sans confirmation ; clarification plutôt qu'invention ; saisie manuelle disponible si la reconnaissance locale ne l'est pas ; séparation entre audio → texte et texte → transaction.

Constat vérifié dans `speech_to_text` 7.5.0 : sur iOS, le mode local échoue proprement si l'appareil ne le prend pas en charge ; sur Android, la reconnaissance strictement locale n'existe qu'à partir de l'API 31, et les versions antérieures n'acceptent qu'une préférence pour le hors ligne.

## Problème

Comment structurer la saisie vocale pour respecter le traitement local, permettre un prestataire futur et rendre l'analyse testable ?

## Options étudiées

**Reconnaissance**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Interface `SpeechRecognizer`, implémentée en V1 par le moteur du système en mode local | Aucun envoi réseau quand le mode local est disponible ; extension naturelle | Disponibilité inégale selon les appareils |
| B. Modèle embarqué dans l'application | Disponible partout | Plusieurs centaines de Mo, qualité incertaine en français |
| C. Prestataire cloud | Qualité homogène | Écarté pour la V1 par décision validée |

**Analyse**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Parseur à règles en Dart pur | Déterministe, testable, hors ligne, n'invente rien | Couverture limitée aux formulations prévues |
| Y. Modèle de langage | Souple | Réseau ou modèle embarqué ; non déterministe ; hors périmètre V1 |

## Décision proposée

Options A et X.

- `SpeechRecognizer` : disponibilité, démarrage, arrêt, flux de texte partiel et de niveau sonore. Il ignore tout des transactions.
- `TransactionParser` : reçoit le texte, les catégories actives, la devise principale et l'horloge ; rend un brouillon, une demande de précision ou un échec. Il ignore tout du micro.
- La machine d'états de l'écran est une classe Dart pure.
- « Dicter » n'apparaît que si la reconnaissance locale du français est disponible.
- L'application ne crée aucun fichier audio et n'enregistre pas la transcription.
- Le brouillon confirmé suit le même chemin d'enregistrement que la saisie manuelle.

Paramètres repris du handoff (§15.6), à titre de proposition : silence final de 0,9 s, écoute de 30 s au plus, analyse affichée au moins 600 ms ; en cas d'interruption (appel, arrière-plan), l'écoute s'arrête et la transcription obtenue est analysée.

## Conséquences

- Le corpus du §4.5 de la spécification devient une suite de tests, complété par la phrase supplémentaire du handoff (« J'ai pris un taxi », arrêt prématuré → précision).
- Les listes de mots-clés du handoff (§15.5) sont plus anciennes que celles du prototype (9 catégories contre 13, « loyer » classé en Factures) : celles du prototype servent de point de départ.
- Le bouton « Ouvrir les réglages » de l'écran de refus du micro demande un moyen d'ouvrir les réglages du système : `permission_handler`, proposé par le handoff, sera évalué à cette étape.
- Les mots-clés du parseur sont des données ; leur contenu est ouvert (Q-23), comme le traitement des phrases ambiguës (Q-25).
- Un prestataire cloud futur est une seconde implémentation de `SpeechRecognizer` avec un réglage de consentement ; rien n'est livré en V1.
- Sur Android 8 à 11, la dictée locale n'est pas garantie : décision attendue en N-09.
- Un essai sur appareils réels précède le développement de l'écran.
