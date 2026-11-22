import 'diagnostic_report.dart';

/// Remise d'un fichier produit par Pandigo à la feuille de partage du
/// système (export CSV, rapport de diagnostic). Rien ne part sans le choix
/// de l'utilisateur dans cette feuille (ADR-0015).
abstract interface class FileSharer {
  /// Écrit [bytes] dans un fichier temporaire nommé [fileName] et ouvre la
  /// feuille de partage. Lève une exception si le fichier ne peut être écrit
  /// ou partagé.
  Future<void> share({
    required String fileName,
    required List<int> bytes,
    required String mimeType,
  });
}

/// Lecture de la version de l'application et du système.
abstract interface class AppInfoReader {
  Future<AppInfo> read();
}
