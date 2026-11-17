import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/icons/icon_extractor.dart';

void main() {
  test('assets/icons/ et pandigo_icons.dart sont à jour avec le canevas', () {
    final files = extractIcons(
      catIconHtml: File(catIconSource).readAsStringSync(),
      prototypeHtml: File(prototypeSource).readAsStringSync(),
    );

    final dir = Directory.systemTemp.createTempSync('pdg_icons');
    addTearDown(() => dir.deleteSync(recursive: true));
    final dart = File('${dir.path}/pandigo_icons.dart')
      ..writeAsStringSync(files.remove(iconsDartPath)!);
    expect(Process.runSync('dart', ['format', dart.path]).exitCode, 0);
    const hint = 'Lancer `dart run tool/extract_icons.dart`.';
    expect(
      File(iconsDartPath).readAsStringSync(),
      dart.readAsStringSync(),
      reason: hint,
    );

    for (final MapEntry(key: path, value: content) in files.entries) {
      expect(File(path).readAsStringSync(), content, reason: '$path. $hint');
    }
    final onDisk = {
      for (final d in [categoryDir, uiDir])
        ...Directory(d).listSync().whereType<File>().map(
          (f) => '$d/${f.uri.pathSegments.last}',
        ),
    };
    expect(onDisk, files.keys.toSet(), reason: hint);
  });

  test('23 icônes de catégorie et 35 icônes d\'interface', () {
    final files = extractIcons(
      catIconHtml: File(catIconSource).readAsStringSync(),
      prototypeHtml: File(prototypeSource).readAsStringSync(),
    );
    expect(files.keys.where((k) => k.startsWith(categoryDir)), hasLength(23));
    expect(files.keys.where((k) => k.startsWith(uiDir)), hasLength(35));
  });

  test('un dessin inconnu du prototype fait échouer l\'extraction', () {
    expect(
      () => extractIcons(
        catIconHtml: File(catIconSource).readAsStringSync(),
        prototypeHtml:
            '${File(prototypeSource).readAsStringSync()}'
            '<svg viewBox="0 0 24 24"><path d="M1 1h2"></path></svg>',
      ),
      throwsFormatException,
    );
  });
}
