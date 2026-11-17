# ADR-0020 — Import de transactions depuis un fichier (CSV, Excel, PDF)

- **Statut** : accepté par le Product Owner le 17 novembre 2026 (choix D-31 à D-34)
- **Date** : 17 novembre 2026
- **Complète** : ADR-0004 (Drift), ADR-0005 (identifiants), ADR-0006 (corbeille), ADR-0014 (migrations), sans les remplacer

## Contexte

Le Product Owner a fourni le design d'un import de transactions (`design/canvas/ImportGallery.dc.html`, prototype mis à jour le 17 novembre 2026) : choix d'un fichier CSV, Excel ou PDF par le sélecteur du système, lecture sur l'appareil, correspondance des colonnes, vérification ligne par ligne (à cocher, à classer, doublon probable, erreur), import confirmé, annulable ensuite. Le détail d'une transaction importée affiche sa source (« Importée · fichier »).

Exigences qui s'appliquent : hors ligne et local **[V]** ; rien n'est enregistré sans confirmation explicite **[V]** ; montants entiers en unités mineures avec leur devise (ADR-0007) ; type de la transaction égal à celui de sa catégorie **[V]** ; suppression logique et corbeille de 30 jours (ADR-0006, D-28).

## Problème

Comment lire ces fichiers sur l'appareil, garder l'origine des transactions importées et permettre d'annuler un import entier, sans risque pour les données existantes ?

## Options étudiées

| Sujet | Options | Choix |
|---|---|---|
| Choix du fichier | `file_picker` (déjà prévu pour la restauration) ; `file_selector` | `file_picker` |
| CSV | `csv` (déjà prévu pour l'export) ; lecture maison | `csv` |
| Excel | `excel` 4.0.6 (impose `archive` 3.6, en conflit avec la sauvegarde qui prévoit `archive` 4.7) ; lecteur .xlsx maison sur `archive` 4 et `xml` | Lecteur maison : un .xlsx est une archive ZIP de fichiers XML ; seules les valeurs des cellules sont lues |
| Ancien format .xls | Aucun lecteur Dart fiable | Refusé avec un message invitant à l'enregistrer en .xlsx ou en CSV |
| PDF texte (lot 2) | `pdfrx` (PDFium, licence libre) ; Syncfusion (licence commerciale) | `pdfrx` (D-32) |
| Origine des transactions | Sans migration (saisie « manuelle », annulation limitée à l'écran de fin) ; schéma version 2 | Schéma version 2 (D-33) |

## Décision

**Lecture**
- Tout se passe sur l'appareil ; le fichier n'est ni copié ni conservé après la lecture.
- CSV : séparateur détecté (« ; », « , », tabulation), UTF-8 (avec ou sans BOM) ou, à défaut, Latin-1 ; première ligne d'en-tête.
- Excel : première feuille d'un .xlsx ; textes partagés, textes en ligne, nombres ; une date Excel (numéro de série) est reconnue dans la colonne choisie comme date.
- PDF (lot 2) : texte extrait avec `pdfrx`, lignes d'opérations reconstituées ; un PDF sans texte (scan) est refusé avec un message.

**Règles de l'import** (domaine, Dart pur)
- Correspondance automatique des colonnes d'après leurs en-têtes (date, montant, sens, description, catégorie), modifiable ; date et montant obligatoires.
- Dates JJ/MM/AAAA, JJ-MM-AAAA, JJ.MM.AAAA, AAAA-MM-JJ, sur deux chiffres d'année acceptées ; montants avec espaces, points ou virgules de milliers, virgule ou point décimal, signe moins ou parenthèses.
- Sens : la colonne choisie (débit, crédit, dépense, revenu…), sinon le signe du montant ; sans les deux, une dépense.
- Devise : la devise principale (D-15) ; les montants du fichier sont lus dans cette devise.
- Catégorie : nom d'une catégorie active du bon type lu dans le fichier, sinon déduite de la description par mots-clés (proposition), sinon « À classer » : l'import attend qu'elle soit choisie.
- Doublon probable : même jour, même montant, même sens et même devise qu'une transaction active (D-34) ; la ligne est décochée, mais reste importable.
- Une ligne illisible (date ou montant) est signalée et ignorée.
- L'import confirmé écrit toutes les lignes cochées dans une seule transaction SQL : toutes ou aucune.

**Données : schéma version 2**
- Table `import_batches` (identifiant, nom du fichier, format, date de l'import).
- `transactions.source` accepte `import` ; colonne `transactions.import_batch_id`, nullable, avec un index partiel.
- Migration 1 → 2 : création de la table, reconstruction de `transactions` (SQLite ne modifie pas une contrainte CHECK) avec ses index et déclencheurs, vérification des clés étrangères ; instantané `drift_schemas/` et test de migration avec données, corbeille comprise.
- Copie du fichier de base avant toute migration, rétablie en cas d'échec (ADR-0014), livrée avec cette première migration (`core/database/migration_guard.dart`).
- « Annuler cet import » met à la corbeille les transactions encore actives du lot : elles restent restaurables 30 jours (D-28).

## Conséquences

- Nouveaux paquets : `file_picker` (choix du fichier et enregistrement du modèle CSV par le dialogue du système), `csv`, `archive`, `xml` ; `pdfrx` au lot 2 ; `sqlite3` en développement pour les tests de fichiers de base.
- La sauvegarde chiffrée (étape 12) inclura `import_batches`, et le format de sauvegarde notera la version 2 du schéma.
- Le parseur de mots-clés des catégories pourra être partagé avec la saisie vocale (étape 13), qui reste un contrat distinct (ADR-0011).
- L'écran d'échec d'ouverture de la base au démarrage reste à dessiner : en cas d'échec de migration, la base d'origine est rétablie et l'échec est journalisé.
