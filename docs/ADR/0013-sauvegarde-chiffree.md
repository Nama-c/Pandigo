# ADR-0013 — Sauvegarde chiffrée et restauration par remplacement

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : sauvegarde complète chiffrée dans un fichier ; restauration ; pas de sauvegarde cloud ni de compte ; restaurable sur un nouvel appareil ; chiffrement indépendant du PIN ; phrase secrète choisie par l'utilisateur ; restauration par remplacement après confirmation explicite ; sauvegarde de sécurité proposée avant le remplacement ; aucune fusion ; format versionné ; pas de cryptographie propriétaire. Le contenu minimal est fixé : transactions, catégories, budgets, paramètres et préférences, métadonnées.

Restent à déterminer techniquement : dérivation de clé, chiffrement authentifié, sels et paramètres, intégrité, phrase oubliée, versions.

## Problème

Quel format de fichier et quels mécanismes cryptographiques éprouvés retenir ?

## Options étudiées

**Charge utile**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Export logique JSON, compressé | Indépendant du schéma interne ; validable ligne par ligne ; mise à niveau entre versions | Code d'export et d'import à écrire |
| B. Copie du fichier SQLite | Immédiat | Lié à la version du schéma ; remplacement d'un fichier ouvert risqué ; validation difficile |

**Dérivation de clé**

| Option | Avantages | Inconvénients |
|---|---|---|
| K1. Argon2id (RFC 9106) | Coûteux en mémoire : meilleure résistance aux attaques par matériel spécialisé | Exécuté en Dart ; durée à mesurer sur téléphone d'entrée de gamme |
| K2. PBKDF2-HMAC-SHA256, 600 000 itérations | Éprouvé ; exécuté par le système, rapide | Moins résistant aux attaques par cartes graphiques |
| K3. scrypt | Coûteux en mémoire | Moins recommandé aujourd'hui qu'Argon2id |

**Chiffrement authentifié**

| Option | Avantages | Inconvénients |
|---|---|---|
| C1. AES-256-GCM | Standard ; exécuté par le système ; confidentialité et intégrité | Nonce de 12 octets à ne jamais réutiliser avec la même clé |
| C2. XChaCha20-Poly1305 | Nonce long, sans risque de collision | Exécuté en Dart |

## Décision proposée

Option A, K1 sous réserve de mesure (K2 en repli), C1.

| Élément | Choix |
|---|---|
| Structure | Signature, en-tête JSON en clair, charge utile chiffrée |
| En-tête | Version de format, version de schéma, date, version de l'application, identifiant et paramètres de la dérivation, sel, algorithme, nonce |
| Sel et nonce | 16 et 12 octets, aléatoires, nouveaux à chaque sauvegarde : la clé change à chaque fichier, donc aucun nonce n'est réutilisé |
| Intégrité | Étiquette GCM ; l'en-tête est authentifié comme donnée associée |
| Phrase secrète | Jamais stockée ; saisie deux fois à la création |
| Phrase oubliée | Aucune récupération, par conception ; avertissement explicite avant la création |
| Contenu | Voir `DATA_MODEL.md` §8 ; ni PIN, ni réglages liés à l'appareil |

Restauration : lecture de l'en-tête et contrôle des versions ; déchiffrement ; mise à niveau et validation en mémoire ; confirmation, avec proposition d'une sauvegarde de sécurité ; remplacement dans une seule transaction SQL ; rechargement ; purge de la corbeille.

## Conséquences

- Un échec de déchiffrement ne distingue pas « phrase incorrecte » de « fichier altéré » : le message couvre les deux.
- Une erreur à n'importe quelle étape laisse les données locales intactes.
- Les paramètres étant dans l'en-tête, changer de fonction de dérivation ne rend pas illisibles les anciens fichiers.
- La cryptographie est derrière une interface du domaine : le paquet `cryptography` reste remplaçable.
- La sauvegarde de sécurité utilise le même format et demande donc elle aussi une phrase secrète.
- **À mesurer avant acceptation** : durée d'Argon2id sur un téléphone d'entrée de gamme. Au-delà de quelques secondes, K2 est retenu.
- Restent ouverts (N-10) : exigences minimales sur la phrase secrète, restauration dès la première utilisation.
