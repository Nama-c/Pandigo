import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/file_sharing.dart';

/// Partage par la feuille du système (`share_plus`). Le fichier est écrit
/// dans le dossier temporaire de l'application, jamais dans un dossier
/// partagé ou sauvegardé.
final class SystemFileSharer implements FileSharer {
  const SystemFileSharer();

  @override
  Future<void> share({
    required String fileName,
    required List<int> bytes,
    required String mimeType,
  }) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/exports');
    // Un seul export à la fois : les précédents sont effacés.
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mimeType)]),
    );
  }
}
