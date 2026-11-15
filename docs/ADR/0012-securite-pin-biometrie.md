# ADR-0012 — PIN, biométrie et stockage des secrets

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Décisions validées **[V]** : le PIN et la biométrie sont facultatifs ; la biométrie exige un PIN ; le PIN verrouille l'application et n'est pas un chiffrement de la base ; en cas d'oubli, l'utilisateur s'authentifie avec le mécanisme de sécurité de l'appareil, puis définit un nouveau PIN. Le secours, quand l'appareil n'a pas de sécurité, reste à définir.

## Problème

Où et comment stocker le PIN, comment résister aux essais répétés, comment récupérer un PIN oublié, et faut-il chiffrer la base ?

## Options étudiées

**Stockage du PIN**

| Option | Avantages | Inconvénients |
|---|---|---|
| A. Hash salé (PBKDF2-HMAC-SHA256) dans le stockage sécurisé du système | Jamais en clair ; hors de la base et de la sauvegarde ; protégé par le matériel | Dépend du trousseau iOS et du Keystore Android |
| B. Hash dans SQLite | Simple | Lisible avec la base ; entrerait dans la sauvegarde |
| C. PIN en clair dans le stockage sécurisé | Trivial | Inacceptable si le stockage est compromis |

**Chiffrement de la base**

| Option | Avantages | Inconvénients |
|---|---|---|
| X. Aucun en V1 ; protection par le bac à sable et le chiffrement de l'appareil | Conforme à la décision : le PIN n'est pas un chiffrement | Aucune protection propre sur un appareil compromis |
| Y. SQLCipher avec une clé dans le stockage sécurisé | Protection au repos | Non demandé ; complexité et coût en performance |

## Décision proposée

Options A et X.

- Paramètres du hash, repris du handoff (§3) : PBKDF2-HMAC-SHA256, 150 000 itérations, sel aléatoire de 16 octets.
- Le compteur d'essais et la fin de blocage sont dans le stockage sécurisé, pour survivre au redémarrage de l'application. L'état du code (activé, longueur) y est aussi, et non dans la table `settings` comme le proposait le handoff.
- La biométrie et le code de l'appareil passent par une interface `BiometricAuth`, implémentée avec `local_auth`.
- Déverrouillage courant : biométrie seule, le PIN Pandigo restant le secours (handoff §9).
- PIN oublié : authentification de l'appareil, **code de l'appareil accepté**, puis nouveau PIN. C'est le seul cas où le code de l'appareil est admis.
- Les secrets sont liés à l'appareil et non synchronisés.
- Au premier lancement sur une base neuve, les secrets résiduels sont effacés (le trousseau iOS survit à la désinstallation).

## Conséquences

- Un PIN de 4 à 6 chiffres a peu d'entropie : le hash ne protège qu'à la marge ; la protection réelle vient du stockage sécurisé et de la limite d'essais.
- L'application ne dit jamais que le PIN chiffre les données.
- Restaurer une sauvegarde ne modifie pas le PIN de l'appareil.
- Le handoff propose de masquer le contenu dans le sélecteur d'applications quand un code est actif (`FLAG_SECURE` sur Android, écran flouté sur iOS) : la surcouche de verrouillage le permet, la décision est ouverte (Q-34).
- Restent ouverts : la durée du blocage (Q-19 ; 30 s fixes dans le prototype, escalade 30 s, 1, 5, 15 min dans le handoff), le délai de verrouillage par défaut (Q-18), le secours sans sécurité d'appareil (N-04), le masquage dans le sélecteur d'applications (Q-34).
- À vérifier sur appareil : le code de l'appareil sur Android 8 à 10.
