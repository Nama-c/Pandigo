import 'package:meta/meta.dart';

import '../../../core/error/result.dart';
import '../../../core/time/civil_date.dart';

/// Longueur minimale de la phrase secrète (D-47).
const backupPassphraseMinLength = 12;

/// La phrase secrète respecte-t-elle la règle de D-47 ? Les espaces au début
/// et à la fin ne comptent pas.
bool backupPassphraseIsValid(String passphrase) =>
    passphrase.trim().length >= backupPassphraseMinLength;

/// Nom du fichier : `pandigo_sauvegarde_AAAA-MM-JJ.pandigo` (proposition).
String backupFileName(CivilDate today) =>
    'pandigo_sauvegarde_${today.toIso()}.pandigo';

/// Erreurs attendues d'une sauvegarde ou d'une restauration (ADR-0013).
sealed class BackupFailure extends Failure {
  const BackupFailure();
}

/// Le fichier n'est pas une sauvegarde de Pandigo, ou son en-tête est
/// illisible.
final class BackupNotPandigo extends BackupFailure {
  const BackupNotPandigo();
  @override
  String get code => 'backup.not_pandigo';
}

/// Fichier créé par une version plus récente de Pandigo (format ou schéma) :
/// il faut mettre l'application à jour.
final class BackupTooNew extends BackupFailure {
  const BackupTooNew();
  @override
  String get code => 'backup.too_new';
}

/// Phrase incorrecte ou fichier altéré : le déchiffrement authentifié ne
/// permet pas de distinguer les deux (ADR-0013).
final class BackupWrongPassphraseOrCorrupt extends BackupFailure {
  const BackupWrongPassphraseOrCorrupt();
  @override
  String get code => 'backup.wrong_passphrase_or_corrupt';
}

/// Contenu déchiffré mais incohérent (lignes manquantes, références,
/// valeurs refusées par le schéma) : rien n'est remplacé.
final class BackupInvalidContent extends BackupFailure {
  const BackupInvalidContent();
  @override
  String get code => 'backup.invalid_content';
}

/// Ce que contient une sauvegarde, pour la confirmation du remplacement.
@immutable
final class BackupSummary {
  const BackupSummary({
    required this.createdAt,
    required this.transactions,
    required this.customCategories,
    required this.budgets,
  });

  final DateTime createdAt;

  /// Transactions actives (hors corbeille).
  final int transactions;
  final int customCategories;

  /// Budgets non supprimés.
  final int budgets;
}

/// Sauvegarde déchiffrée et validée en mémoire, prête à remplacer les
/// données (ADR-0013, §13.3).
abstract interface class OpenedBackup {
  BackupSummary get summary;
}

/// Sauvegarde chiffrée complète et restauration par remplacement
/// (ADR-0013). Ni le PIN ni les réglages liés à l'appareil n'y entrent.
abstract interface class BackupRepository {
  /// Fichier chiffré de toutes les données, avec [passphrase] ; la phrase
  /// n'est jamais stockée.
  Future<({List<int> bytes, int transactions})> create(String passphrase);

  /// Lit l'en-tête de [bytes] sans rien déchiffrer : contrôle de la
  /// signature et des versions.
  Result<DateTime, BackupFailure> inspect(List<int> bytes);

  /// Déchiffre [bytes] avec [passphrase], met à niveau et valide tout en
  /// mémoire. Rien n'est modifié.
  Future<Result<OpenedBackup, BackupFailure>> open(
    List<int> bytes,
    String passphrase,
  );

  /// Remplace toutes les données par [backup] dans une seule transaction
  /// SQL ; un échec laisse les données intactes.
  Future<Result<void, BackupFailure>> restore(OpenedBackup backup);

  /// Y a-t-il des données à perdre (une transaction, un budget, une
  /// catégorie personnalisée, la corbeille comprise) ? Sinon la sauvegarde
  /// de sécurité n'est pas proposée (D-49).
  Future<bool> hasData();
}
