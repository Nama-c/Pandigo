import 'dart:io';
import 'dart:typed_data';

/// Copie de sécurité du fichier de base avant une migration (ADR-0014) : en
/// cas d'échec, la copie est rétablie et aucune donnée n'est perdue.
///
/// La version du schéma est lue dans l'en-tête SQLite (`user_version`, octets
/// 60 à 63, gros-boutiste), sans ouvrir la base. Les fichiers annexes
/// (journal, WAL) sont copiés avec elle.
final class MigrationGuard {
  MigrationGuard(this.database, {required this.targetVersion});

  /// Fichier de la base (`pandigo.sqlite`).
  final File database;

  /// Version du schéma de l'application.
  final int targetVersion;

  static const _suffixes = ['', '-journal', '-wal', '-shm'];

  String get _backupSuffix => '.pre-v$targetVersion';

  /// Version du schéma d'un fichier SQLite ; `null` s'il n'existe pas ou
  /// n'est pas une base SQLite.
  static int? readUserVersion(File file) {
    if (!file.existsSync()) return null;
    final raf = file.openSync();
    try {
      if (raf.lengthSync() < 100) return null;
      final header = raf.readSync(100);
      const magic = 'SQLite format 3';
      if (String.fromCharCodes(header.sublist(0, magic.length)) != magic) {
        return null;
      }
      return ByteData.sublistView(header).getUint32(60);
    } finally {
      raf.closeSync();
    }
  }

  /// Copie la base si elle existe dans une version plus ancienne ; renvoie
  /// `true` si une copie a été faite.
  Future<bool> backupIfNeeded() async {
    final version = readUserVersion(database);
    if (version == null || version >= targetVersion) return false;
    for (final suffix in _suffixes) {
      final file = File('${database.path}$suffix');
      if (file.existsSync()) {
        await file.copy('${file.path}$_backupSuffix');
      }
    }
    return true;
  }

  /// Rétablit la copie après une migration ratée.
  Future<void> restore() async {
    for (final suffix in _suffixes) {
      final target = File('${database.path}$suffix');
      final backup = File('${target.path}$_backupSuffix');
      if (backup.existsSync()) {
        await backup.copy(target.path);
      } else if (suffix.isNotEmpty && target.existsSync()) {
        // Fichier annexe créé pendant la migration : il n'appartient pas à
        // l'état d'origine.
        await target.delete();
      }
    }
    await discard();
  }

  /// Supprime la copie après une migration réussie : elle contiendrait des
  /// données que la purge de la corbeille ne toucherait plus.
  Future<void> discard() async {
    for (final suffix in _suffixes) {
      final backup = File('${database.path}$suffix$_backupSuffix');
      if (backup.existsSync()) await backup.delete();
    }
  }
}
