# ADR-0017 — Versions minimales d'iOS, d'Android et de Flutter

- **Statut** : accepté par le Product Owner le 15 novembre 2026
- **Date** : 15 novembre 2026

## Contexte

Hypothèses de travail du Product Owner, non figées : iOS 15 et Android 8.0 (API 26). Il demande de vérifier leur compatibilité avec Flutter, le stockage, la sécurité et la reconnaissance vocale locale en français, et de présenter les incompatibilités avant de figer.

## Problème

Ces minimums sont-ils tenables, et qu'impliquent-ils ?

## Vérification effectuée

Le 15 novembre 2026, sur le SDK installé et les archives des paquets :

| Composant | Minimum requis | Verdict |
|---|---|---|
| Flutter 3.44.6 | iOS 13, API 24 | Compatible |
| `flutter_secure_storage` 11.2.0 | API 24 | Compatible |
| `local_auth_android` 2.3.0, `local_auth_darwin` 2.0.5 | API 24, iOS 13 | Compatible |
| `speech_to_text` 7.5.0 | API 21, iOS 13 | Compatible à la compilation |
| `share_plus` 13.3.1 | API 21, iOS 13 | Compatible |
| `cryptography_flutter` 2.3.4 | API 24, iOS 13 | Compatible |
| `sqlite3` 3.x | Non vérifié | À confirmer à la création du projet |

Limites fonctionnelles :

1. **Reconnaissance strictement locale sur Android** : à partir de l'API 31 seulement. De l'API 26 à 30, le système n'accepte qu'une préférence pour le hors ligne, sans garantie.
2. **Modèle français hors ligne** : sa présence dépend de l'appareil et des langues téléchargées, sur iOS comme sur Android. Non vérifiable sans appareils.
3. **Code de l'appareil pour la récupération du PIN** : comportement d'Android 8 à 10 à vérifier sur appareil.

## Options étudiées

| Option | Avantages | Inconvénients |
|---|---|---|
| A. iOS 15 et API 26 ; fonctions dégradées selon l'appareil | Parc le plus large, important sur le marché visé | Dictée absente ou non garantie sur Android 8 à 11 |
| B. Relever Android à l'API 31 | Dictée locale garantie par le système | Exclut les téléphones sous Android 8 à 11 |
| C. Descendre aux minimums de Flutter (iOS 13, API 24) | Parc encore plus large | Plus d'appareils à tester, bénéfice incertain |

## Décision proposée

Option A. Version de Flutter : 3.44.x ou plus récente, consignée dans le dépôt.

## Conséquences

- Aucune incompatibilité de compilation n'impose de relever les minimums.
- La dictée est une capacité détectée à l'exécution : absente, elle laisse la saisie manuelle.
- La décision sur la dictée sous Android 8 à 11 revient au Product Owner (N-09) ; la fixation définitive des minimums aussi (N-12).
- Les essais E-1, E-3 et E-4 du plan d'implémentation précèdent l'acceptation de cet ADR.
