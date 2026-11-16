// Régénère assets/icons/ et lib/core/theme/pandigo_icons.dart depuis le canevas.
//
// Usage, depuis la racine du dépôt : dart run tool/extract_icons.dart
import 'dart:io';

import 'icons/icon_extractor.dart';

void main() {
  final files = extractIcons(
    catIconHtml: File(catIconSource).readAsStringSync(),
    prototypeHtml: File(prototypeSource).readAsStringSync(),
  );
  for (final dir in [categoryDir, uiDir]) {
    final d = Directory(dir);
    if (d.existsSync()) {
      for (final f in d.listSync().whereType<File>()) {
        if (f.path.endsWith('.svg')) f.deleteSync();
      }
    }
    d.createSync(recursive: true);
  }
  files.forEach((path, content) => File(path).writeAsStringSync(content));
  final format = Process.runSync('dart', ['format', iconsDartPath]);
  if (format.exitCode != 0) {
    stderr.write(format.stderr);
    exit(format.exitCode);
  }
  stdout.writeln('✓ ${files.length - 1} icônes et $iconsDartPath régénérés');
}
